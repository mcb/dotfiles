vim.pack.add({
  "https://github.com/rose-pine/neovim",
  "https://github.com/rafamadriz/friendly-snippets",
  "https://github.com/nvim-mini/mini.pick",
  -- revisit treesitter at some point
  "https://github.com/saghen/blink.lib",
  "https://github.com/saghen/blink.cmp", 
})

require("rose-pine").setup({
  highlight_groups = {
    Cursor = { fg = "highlight_high", bg = "highlight_high" }
  }
})

require('mini.pick').setup({})

local cmp = require("blink.cmp")
cmp.build():pwait()
cmp.setup({
  keymap = {
    preset = "enter",
    ["<Tab>"]   = { "select_next", "snippet_forward", "fallback" },
    ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
  },
  completion = {
    -- menu = { draw = { treesitter = { "lsp" } } },
    documentation = { auto_show = true },
  },
  signature = { enabled = true },
})
