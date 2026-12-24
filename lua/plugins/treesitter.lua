local parsers = {
    "bash", "c", "cpp", "css", "csv", "dockerfile", "gitignore", "graphql", "html",
    "hyprlang", "java", "javascript", "json", "lua", "markdown", "markdown_inline",
    "python", "query", "rust", "sql", "tsx", "typescript", "vim", "vimdoc", "yaml",
}

return {
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        lazy = false, -- the main branch does not support lazy-loading
        build = ":TSUpdate",

        config = function()
            vim.filetype.add({ pattern = { [".*/hypr/.*%.conf"] = "hyprlang" } })
            require("nvim-treesitter").install(parsers) -- no-op if already installed

            vim.api.nvim_create_autocmd("FileType", {
                callback = function(args)
                    -- fails harmlessly for filetypes without a parser
                    if not pcall(vim.treesitter.start, args.buf) then return end
                    local lang = vim.treesitter.language.get_lang(args.match)
                    if lang and vim.treesitter.query.get(lang, "indents") then
                        vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                    end
                end,
            })
        end,
    },

    {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        event = { "BufReadPre", "BufNewFile" },
        config = function()
            require("nvim-treesitter-textobjects").setup({
                select = {
                    lookahead = true,
                    include_surrounding_whitespace = function(opts) return opts.query_string:match("outer") ~= nil end,
                    selection_modes = {
                        ["@function.outer"] = "v",
                        ["@class.outer"] = "V",
                    },
                },
            })

            for lhs, query in pairs({
                af = "@function.outer",
                ["if"] = "@function.inner",
                ac = "@class.outer",
                ic = "@class.inner",
                as = "@local.scope",
            }) do
                vim.keymap.set({ "x", "o" }, lhs, function()
                    local group = query == "@local.scope" and "locals" or "textobjects"
                    require("nvim-treesitter-textobjects.select").select_textobject(query, group)
                end, { desc = "Select " .. query })
            end
        end,
    },
}
