return {
    "lervag/vimtex",
    tag = "v2.15",
    lazy = false,
    init = function()
        vim.g.vimtex_view_method = "skim"
        vim.g.vimtex_compiler_method = "latexmk"
        -- Keep keyboard focus in Neovim when opening the PDF.
        vim.g.vimtex_view_skim_activate = 0
    end,
}
