-- Statusline global (uma só barra para todas as janelas).
--
-- Esquerda: modo | branch e alterações do git | arquivo
-- Direita:  erros/avisos do LSP | servidores LSP | tipo do arquivo | posição

local M = {}

-- Ícones da Nerd Font, gerados pelo código Unicode.
local icons = {
  branch = vim.fn.nr2char(0xe725), -- nf-dev-git_branch
  lsp = vim.fn.nr2char(0xf013), -- nf-fa-gear
  error = vim.fn.nr2char(0xf057), -- nf-fa-times_circle
  warn = vim.fn.nr2char(0xf071), -- nf-fa-warning
  info = vim.fn.nr2char(0xf05a), -- nf-fa-info_circle
  hint = vim.fn.nr2char(0xf0335), -- nf-md-lightbulb
  lock = vim.fn.nr2char(0xf023), -- nf-fa-lock
}

---------------------------------------------------------------------------
-- LSP: servidores ativos e falhas
---------------------------------------------------------------------------

local servers = {} -- nomes dos servidores habilitados em plugins/lsp.lua
local failures = {} -- nome -> motivo da última queda
local cfg_cache = {}
local exiting = false

-- Chamado por plugins/lsp.lua para cada servidor habilitado.
function M.register(name)
  table.insert(servers, name)
end

-- Retorna um on_exit para o config do servidor: registra quando ele cai.
function M.on_exit(name)
  return function(code, signal)
    if exiting or (code == 0 and signal == 0) then
      return
    end
    vim.schedule(function()
      -- O próprio Neovim já notifica a queda; aqui só marcamos na statusline.
      failures[name] = signal ~= 0 and ("sinal " .. signal) or ("código " .. code)
      vim.cmd.redrawstatus()
    end)
  end
end

local function server_cfg(name)
  if cfg_cache[name] == nil then
    cfg_cache[name] = vim.lsp.config[name] or false
  end
  return cfg_cache[name]
end

local function is_missing(cfg)
  return type(cfg.cmd) == "table" and vim.fn.executable(cfg.cmd[1]) == 0
end

local function lsp(buf)
  local ft = vim.bo[buf].filetype
  local ok, warn, err = {}, {}, {}
  local attached = {}

  for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
    attached[client.name] = true
    table.insert(ok, client.name)
  end

  for _, name in ipairs(servers) do
    local cfg = server_cfg(name)
    if not attached[name] and cfg and cfg.filetypes and vim.tbl_contains(cfg.filetypes, ft) then
      if failures[name] then
        table.insert(err, ("%s caiu (%s)"):format(name, failures[name]))
      elseif is_missing(cfg) then
        table.insert(err, name .. " não instalado")
      else
        local starting = #vim.lsp.get_clients({ name = name }) > 0
        table.insert(warn, name .. (starting and " iniciando…" or " inativo"))
      end
    end
  end

  local out = {}
  if #ok > 0 then
    table.insert(out, "%#StlLspOk#" .. icons.lsp .. " " .. table.concat(ok, ", "))
  end
  if #warn > 0 then
    table.insert(out, "%#StlWarn#⚠ " .. table.concat(warn, ", "))
  end
  if #err > 0 then
    table.insert(out, "%#StlError#✗ " .. table.concat(err, ", "))
  end
  return table.concat(out, " ")
end

---------------------------------------------------------------------------
-- Modo
---------------------------------------------------------------------------

local modes = {
  n = { "NORMAL", "StlModeNormal" },
  i = { "INSERT", "StlModeInsert" },
  v = { "VISUAL", "StlModeVisual" },
  V = { "V-LINE", "StlModeVisual" },
  ["\22"] = { "V-BLOCK", "StlModeVisual" },
  s = { "SELECT", "StlModeVisual" },
  S = { "S-LINE", "StlModeVisual" },
  ["\19"] = { "S-BLOCK", "StlModeVisual" },
  R = { "REPLACE", "StlModeReplace" },
  c = { "COMMAND", "StlModeCommand" },
  r = { "PROMPT", "StlModeCommand" },
  ["!"] = { "SHELL", "StlModeCommand" },
  t = { "TERMINAL", "StlModeTerminal" },
}

local function mode()
  local m = vim.api.nvim_get_mode().mode
  local info = modes[m:sub(1, 1)] or { m, "StlModeNormal" }
  -- "niI" etc.: Ctrl+o no modo de inserção continua mostrando INSERT
  if m:sub(1, 2) == "no" then
    info = modes.n
  end
  return ("%%#%s# %s %%*"):format(info[2], info[1])
end

---------------------------------------------------------------------------
-- Git (dados do gitsigns)
---------------------------------------------------------------------------

local function git(buf)
  local status = vim.b[buf].gitsigns_status_dict
  local head = status and status.head or vim.b[buf].gitsigns_head
  if not head or head == "" then
    return ""
  end
  local out = { "%#StlGitBranch#" .. icons.branch .. " " .. head }
  if status then
    if (status.added or 0) > 0 then
      table.insert(out, "%#StlGitAdd#+" .. status.added)
    end
    if (status.changed or 0) > 0 then
      table.insert(out, "%#StlGitChange#~" .. status.changed)
    end
    if (status.removed or 0) > 0 then
      table.insert(out, "%#StlGitDelete#-" .. status.removed)
    end
  end
  return table.concat(out, " ") .. "%*"
end

---------------------------------------------------------------------------
-- Diagnósticos
---------------------------------------------------------------------------

local diag_kinds = {
  { vim.diagnostic.severity.ERROR, icons.error, "StlError" },
  { vim.diagnostic.severity.WARN, icons.warn, "StlWarn" },
  { vim.diagnostic.severity.INFO, icons.info, "StlInfo" },
  { vim.diagnostic.severity.HINT, icons.hint, "StlHint" },
}

local function diagnostics(buf)
  local counts = vim.diagnostic.count(buf)
  local out = {}
  for _, kind in ipairs(diag_kinds) do
    local n = counts[kind[1]]
    if n and n > 0 then
      table.insert(out, ("%%#%s#%s %d"):format(kind[3], kind[2], n))
    end
  end
  return table.concat(out, " ")
end

---------------------------------------------------------------------------
-- Arquivo e tipo de arquivo
---------------------------------------------------------------------------

local function escape(s)
  return (s:gsub("%%", "%%%%"))
end

local function filename(buf)
  -- Buffers especiais (neo-tree, terminal, ajuda...) não mostram nome.
  if vim.bo[buf].buftype ~= "" then
    return ""
  end
  local name = vim.api.nvim_buf_get_name(buf)
  name = name == "" and "[Sem nome]" or vim.fn.fnamemodify(name, ":~:.")
  local flags = ""
  if vim.bo[buf].modified then
    flags = flags .. " %#StlModified#●%*"
  end
  if vim.bo[buf].readonly or not vim.bo[buf].modifiable then
    flags = flags .. " %#StlWarn#" .. icons.lock .. "%*"
  end
  return escape(name) .. flags
end

local function filetype(buf)
  local ft = vim.bo[buf].filetype
  if ft == "" then
    return ""
  end
  local ok, devicons = pcall(require, "nvim-web-devicons")
  if not ok then
    return ft
  end
  local icon, color = devicons.get_icon_color_by_filetype(ft, { default = false })
  if not icon then
    return ft
  end
  local group = "StlFt_" .. ft:gsub("[^%w]", "_")
  if color and vim.fn.hlexists(group) == 0 then
    local bg = vim.api.nvim_get_hl(0, { name = "StatusLine", link = false }).bg
    vim.api.nvim_set_hl(0, group, { fg = color, bg = bg })
  end
  return ("%%#%s#%s%%* %s"):format(group, icon, ft)
end

---------------------------------------------------------------------------
-- Montagem
---------------------------------------------------------------------------

local function join(parts, sep)
  local out = {}
  for _, p in ipairs(parts) do
    if p ~= "" then
      table.insert(out, p)
    end
  end
  return table.concat(out, sep)
end

function M.render()
  local win = vim.g.statusline_winid or 0
  local buf = vim.api.nvim_win_get_buf(win)
  local sep = "%#StlSep# │ %*"

  local left = join({ git(buf), filename(buf) }, sep)
  local right = join({
    diagnostics(buf),
    lsp(buf),
    filetype(buf),
    "%l:%c %P",
  }, sep)

  return mode() .. " " .. left .. "%<%=" .. right .. " "
end

---------------------------------------------------------------------------
-- Cores
---------------------------------------------------------------------------

local function hl(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end

local function first_fg(...)
  for _, name in ipairs({ ... }) do
    local fg = hl(name).fg
    if fg then
      return fg
    end
  end
end

local function set_highlights()
  local bar = hl("StatusLine")
  local dark = hl("Normal").bg or bar.bg

  -- Texto colorido sobre o fundo da barra
  for group, sources in pairs({
    StlLspOk = { "DiagnosticOk" },
    StlError = { "DiagnosticError" },
    StlWarn = { "DiagnosticWarn" },
    StlInfo = { "DiagnosticInfo" },
    StlHint = { "DiagnosticHint" },
    StlGitBranch = { "Function", "Directory" },
    StlGitAdd = { "GitSignsAdd", "Added", "DiffAdd" },
    StlGitChange = { "GitSignsChange", "Changed", "DiffChange" },
    StlGitDelete = { "GitSignsDelete", "Removed", "DiffDelete" },
    StlModified = { "DiagnosticWarn" },
    StlSep = { "Comment", "NonText" },
  }) do
    vim.api.nvim_set_hl(0, group, { fg = first_fg(unpack(sources)), bg = bar.bg, bold = group == "StlLspOk" })
  end

  -- Bloco do modo: fundo colorido, texto escuro
  for group, sources in pairs({
    StlModeNormal = { "DiagnosticInfo", "Function" },
    StlModeInsert = { "DiagnosticOk", "String" },
    StlModeVisual = { "Keyword", "Statement" },
    StlModeReplace = { "DiagnosticError" },
    StlModeCommand = { "DiagnosticWarn" },
    StlModeTerminal = { "Constant", "Type" },
  }) do
    vim.api.nvim_set_hl(0, group, { fg = dark, bg = first_fg(unpack(sources)), bold = true })
  end

  -- Cores dos ícones de tipo de arquivo são recriadas sob demanda
  for _, name in ipairs(vim.fn.getcompletion("StlFt_", "highlight")) do
    vim.api.nvim_set_hl(0, name, {})
  end
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------

function M.setup()
  vim.opt.laststatus = 3 -- uma barra global
  vim.opt.showmode = false -- o modo já aparece na barra
  vim.opt.statusline = "%{%v:lua.require'core.statusline'.render()%}"

  local group = vim.api.nvim_create_augroup("StatusLine", { clear = true })

  set_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })

  local function redraw()
    vim.cmd.redrawstatus()
  end

  vim.api.nvim_create_autocmd({ "ModeChanged", "DiagnosticChanged", "LspDetach" }, {
    group = group,
    callback = function()
      vim.schedule(redraw)
    end,
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "GitSignsUpdate",
    callback = function()
      vim.schedule(redraw)
    end,
  })

  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(event)
      local client = vim.lsp.get_client_by_id(event.data.client_id)
      if client then
        failures[client.name] = nil
      end
      redraw()
    end,
  })

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      exiting = true
    end,
  })
end

return M
