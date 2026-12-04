-- nvim-treesitter (branch main, compatível com Neovim 0.12+).
-- Os parsers são compilados pelo tree-sitter CLI, instalado via Mason
-- (:MasonInstall tree-sitter-cli).
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install({
        "lua",
        "vim",
        "vimdoc",
        "javascript",
        "typescript",
        "json",
        "bash",
        "markdown",
        "markdown_inline",
        "go",
        "python",
        "rust",
        "tsx",
        "c",
        "cpp",
      })

      -- Liga o highlight do Treesitter em qualquer arquivo com parser disponível.
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("TreesitterHighlight", { clear = true }),
        callback = function(args)
          pcall(vim.treesitter.start, args.buf)
        end,
      })
    end,
  },
}
