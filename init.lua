-- Setup lazy
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.loop.fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
end ---@diagnostic disable-next-line: undefined-field
vim.opt.rtp:prepend(lazypath)

vim.g.mapleader=" "

vim.env.Path = vim.fn.stdpath "data" .. "/mason/bin" .. (is_windows and "; " or ":") .. vim.env.PATH

vim.cmd [[let $RUST_LOG="error"]]

require("lazy").setup({
    defaults = { lazy = false },
    spec = {
        { import = "plugins" },
    },
    checker = {
        enabled = true,
        notify = false,
        frequency = 3600,
    },
})

local lspconfig = require("lspconfig")
lspconfig.clangd.setup {
    on_attach = on_attach,
    capabilities = capabilities,
    cmd = {
        "clangd",
        "--enable-config",
        -- "--query-driver=/usr/bin/clang++,/Library/Developer/CommandLineTools/usr/bin/clang++,/Library/Developer/CommandLineTools/usr/bin/g++",
    },
}

lspconfig.gopls.setup({
    cmd = { "/Users/wonbinjin/go/bin/gopls" },
    on_attach = on_attach,
    capabilities = capabilities,
    filetypes = { "go", "gomod", "gowork", "gotmpl" },
    settings = {
        gopls = {
            completeUnimported = true,
            usePlaceholders = true,
            analyses = {
            unusedparams = true,
            },
        },
    },
})

lspconfig.ruff.setup({
    on_attach = on_attach,
    capabilities = capabilities,
})

lspconfig.ts_ls.setup({
  init_options = {
    plugins = {
      {
        name = "@vue/typescript-plugin",
        location = "/usr/local/lib/node_modules/@vue/typescript-plugin",
        languages = {"javascript", "typescript", "vue"},
      },
    },
  },
  filetypes = {
    "javascript",
    "typescript",
    "vue",
  },
})

-- lspconfig.rust_analyzer.setup {
--     settings = {
--         ['rust-analyzer'] = {
--           procMacro = { enable = false },
--           cargo = { allFeatures = false },
--           checkOnSave = { command = 'check' },
--           diagnostics = { experimental = { enable = false } },
--         },
--     },
-- }
-- lspconfig.

local float = require("float")
vim.keymap.set({ "n", "t" }, "<leader>tt", function()
    float.toggle()
end, { desc = "Toggle floating terminal" })

require("oil").setup({
    view_options = {
        show_hidden = true
    }
})

require("config.mappings")
require("config.init")
