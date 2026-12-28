return {
    'neovim/nvim-lspconfig',
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
        "mason-org/mason.nvim",
        'mason-org/mason-lspconfig.nvim',
        "saghen/blink.cmp",
    },

    config = function()
        vim.api.nvim_create_autocmd('LspAttach', {
            desc = 'LSP actions',
            callback = function(event)
                local opts = { buffer = event.buf, silent = true }

                vim.keymap.set('n', 'gd', '<cmd>lua vim.lsp.buf.definition()<cr>', opts)
                vim.keymap.set('n', 'gD', '<cmd>lua vim.lsp.buf.declaration()<cr>', opts)

                vim.keymap.set('n', 'gr', '<cmd>lua vim.lsp.buf.references()<cr>', opts)
                vim.keymap.set('n', '<F2>', '<cmd>lua vim.lsp.buf.rename()<cr>', opts)
                -- sql has its own formatter, see lua/auco.lua
                if vim.bo[event.buf].filetype ~= 'sql' then
                    vim.keymap.set({ 'n', 'x' }, '<F3>', '<cmd>lua vim.lsp.buf.format({async = true})<cr>', opts)
                end
                vim.keymap.set('n', '<leader>ca', '<cmd>lua vim.lsp.buf.code_action()<cr>', opts)
                vim.keymap.set('n', "<leader>vd", '<cmd>lua vim.diagnostic.open_float()<cr>', opts)
                vim.keymap.set("n", "<leader>ht",
                    "<cmd>lua vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())<CR>", { silent = true })
            end
        })

        vim.diagnostic.config({
            signs = {
                text = {
                    [vim.diagnostic.severity.ERROR] = " ",
                    [vim.diagnostic.severity.WARN] = " ",
                    [vim.diagnostic.severity.HINT] = "󰠠 ",
                    [vim.diagnostic.severity.INFO] = " "
                }
            },
            severity_sort = true,
            virtual_text = {
                prefix = ''
            },
        })

        -- Format on save! Clients are checked at save time because some (ruff)
        -- only register formatting after they attach
        vim.api.nvim_create_autocmd('BufWritePre', {
            group = vim.api.nvim_create_augroup('lsp_autoformat', {}),
            callback = function(ev)
                -- sql has its own formatter, see lua/auco.lua
                local function formats(c)
                    return c.name ~= 'sqruff' and c:supports_method('textDocument/formatting', ev.buf)
                end
                if vim.iter(vim.lsp.get_clients({ bufnr = ev.buf })):any(formats) then
                    -- note: do not enable async formatting
                    vim.lsp.buf.format({ bufnr = ev.buf, timeout_ms = 10000, filter = formats })
                end
            end,
        })

        -------------------------
        -- MASON CONFIGURATION --
        -------------------------

        require('mason').setup({
            ui = {
                border = "rounded",
                width = 0.5,
                height = 0.6,
                icons = {
                    package_installed = "✓",
                    package_pending = "➜",
                    package_uninstalled = "✗",
                },
            },
        })

        vim.lsp.config('rust_analyzer', {
            settings = { ['rust-analyzer'] = { check = { command = 'clippy' } } },
        })

        -- deferred because it's slow. Must run after VimEnter, or vim.lsp.enable
        -- skips the buffers that are already open
        local setup_servers = vim.schedule_wrap(function()
            require('mason-lspconfig').setup({
                ensure_installed = {
                    "clangd",
                    "cssls",
                    "emmet_ls",
                    "lua_ls",
                    "html",
                    "jsonls",
                    "rust_analyzer",
                    "ruff",
                    "sqruff",
                    "tinymist",
                    "ty"
                }
            })
        end)
        if vim.v.vim_did_enter == 1 then
            setup_servers()
        else
            vim.api.nvim_create_autocmd('VimEnter', { once = true, callback = setup_servers })
        end
    end
}
