local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end

vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  { import = "plugins.theme" },
  { import = "plugins.telescope" },
  { import = "plugins.treesitter" },
  { import = "plugins.lsp" },
  { import = "plugins.cmp" },
  { import = "plugins.neo-tree" },
  { import = "plugins.terminal" },
  { import = "plugins.auto-save" },
  { import = "plugins.git" },
  { import = "plugins.autopairs" },
  { import = "plugins.markdown" },
}, {
  checker = { enabled = true, notify = false },
  change_detection = { notify = false },
})