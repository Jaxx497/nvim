return {
    { -- Markdown Preview --
        "iamcco/markdown-preview.nvim",
        lazy = false,
        build = function() vim.fn["mkdp#util#install"]() end,
        config = function()
            vim.g.mkdp_auto_close = true
            vim.g.mkdp_open_to_the_world = false
            vim.g.mkdp_open_ip = "127.0.0.1"
            vim.g.mkdp_port = "8888"
            vim.g.mkdp_browser = [[C:\Program Files\Mozilla Firefox\firefox.exe]]
            vim.g.mkdp_echo_preview_url = true
            vim.g.mkdp_page_title = "${name}"
            vim.g.mkdp_markdown_css = vim.fn.stdpath("config") .. "/xtra/globals.css"
            vim.keymap.set("n", "<leader>md", "<cmd>MarkdownPreviewToggle<cr>", { desc = "[M]ark[d]own toggle" })
        end,
    },

    { -- Markdown Render --
        'MeanderingProgrammer/render-markdown.nvim',
        ft = "markdown",
        dependencies = {
            'nvim-treesitter/nvim-treesitter',
            'echasnovski/mini.icons'
        },
        opts = {
            code = {
                language = false,
                left_pad = 2,
                right_pad = 2,
                -- border = "none",
                -- below = '*',
            }
        },
    }
}
