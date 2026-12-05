vim.keymap.set("n", "<leader>w", "<cmd>w<cr>", { desc = "Salvar arquivo" })
vim.keymap.set("n", "<leader>q", "<cmd>q<cr>", { desc = "Fechar janela" })
vim.keymap.set("n", "<leader>Q", "<cmd>qa<cr>", { desc = "Sair do Neovim (fecha tudo)" })

-- ":qq" vira ":qa" (só quando é o comando inteiro, para não afetar outros textos)
vim.keymap.set("ca", "qq", function()
  return (vim.fn.getcmdtype() == ":" and vim.fn.getcmdline() == "qq") and "qa" or "qq"
end, { expr = true, desc = "Sair do Neovim (fecha tudo)" })

vim.keymap.set("n", "<leader>pv", "<cmd>Explore<cr>", { desc = "Explorar arquivos" })

vim.keymap.set("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "Buscar arquivos" })
vim.keymap.set("n", "<leader>fg", "<cmd>Telescope live_grep<cr>", { desc = "Buscar texto" })
vim.keymap.set("n", "<leader>fb", "<cmd>Telescope buffers<cr>", { desc = "Listar buffers" })
vim.keymap.set("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", { desc = "Buscar ajuda" })

-- Navegação entre janelas: Ctrl + h/j/k/l ou Ctrl + setas
local window_nav = {
  { "h", "Left", "esquerda" },
  { "j", "Down", "baixo" },
  { "k", "Up", "cima" },
  { "l", "Right", "direita" },
}

for _, nav in ipairs(window_nav) do
  local opts = { desc = "Ir para a janela da " .. nav[3] }
  if nav[3] == "baixo" or nav[3] == "cima" then
    opts.desc = "Ir para a janela de " .. nav[3]
  end
  vim.keymap.set("n", "<C-" .. nav[1] .. ">", "<C-w>" .. nav[1], opts)
  vim.keymap.set("n", "<C-" .. nav[2] .. ">", "<C-w>" .. nav[1], opts)
end

-- Criar janelas (o visual em bloco, antes no Ctrl+v, continua no Ctrl+q)
vim.keymap.set("n", "<C-v>", "<cmd>vsplit<cr>", { desc = "Split vertical" })
vim.keymap.set("n", "<C-s>", "<cmd>split<cr>", { desc = "Split horizontal" })
