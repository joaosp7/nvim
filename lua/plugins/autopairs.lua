return {
  "windwp/nvim-autopairs",
  event = "InsertEnter",
  dependencies = { "hrsh7th/nvim-cmp" },
  config = function()
    require("nvim-autopairs").setup({
      check_ts = true, -- usa o treesitter para não fechar pares dentro de strings/comentários
    })

    -- Ao confirmar uma função no autocomplete (cmp), adiciona o "(" automaticamente
    local cmp_autopairs = require("nvim-autopairs.completion.cmp")
    require("cmp").event:on("confirm_done", cmp_autopairs.on_confirm_done())
  end,
}
