return {
    "folke/flash.nvim",
    event = "VeryLazy",

    opts = {
        search = {
            multi_window = false,
            forward = true,
            wrap = true,
            mode = "exact"
        },
        jump = {
            nohlsearch = true,
            autojump = true,
            register = false,
        },
        label = {
            min_pattern_length = 1,
            after = true,
            rainbow = {
                enabled = true,
                shade = 5,
            },
        },
        modes = {
            search = {
                enabled = true,
            }
        },
    },

    config = function(_, opts)
        require("flash").setup(opts)
        -- Realign search labels after flash updates them (fork-only fix, still needed on 0.13)
        vim.api.nvim_create_autocmd("CmdlineChanged", {
            group = vim.api.nvim_create_augroup("flash-search-redraw", { clear = true }),
            callback = function()
                local t = vim.fn.getcmdtype()
                if t == "/" or t == "?" then
                    if vim.api.nvim__redraw then
                        vim.api.nvim__redraw({ flush = true })
                    else
                        vim.cmd("redraw")
                    end
                end
            end,
        })
    end,

    keys = {
        {
            "<C-s>",
            mode = { "n", "x", "o" },
            function()
                require("flash").jump()
            end,
            desc = "Flash",
        },
        {
            "S",
            mode = { "n", "x", "o" },
            function()
                require("flash").treesitter()
            end,
            desc = "Flash Treesitter",
        },
        {
            "r",
            mode = "o",
            function()
                require("flash").remote()
            end,
            desc = "Remote Flash",
        },
        {
            "R",
            mode = { "o", "x" },
            function()
                require("flash").treesitter_search()
            end,
            desc = "Treesitter Search",
        },
    },
}
