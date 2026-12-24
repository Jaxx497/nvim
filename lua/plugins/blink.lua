return {
    'saghen/blink.cmp',
    event = "VeryLazy",
    version = "1.*",
    dependencies = {
        'nvim-mini/mini.nvim',
        'rafamadriz/friendly-snippets',
        {
            'xzbdmw/colorful-menu.nvim',
            -- keeps the return type inline with its "->" instead of right-aligned
            opts = { ls = { ['rust-analyzer'] = { align_type_to_right = false } } },
        },
    },

    ---@module 'blink.cmp'
    opts = {
        cmdline = {
            keymap = {
                ['<Tab>'] = { 'show', 'accept' },
            },
            completion = {
                menu = {
                    auto_show = false,

                    draw = {
                        columns = {
                            { 'kind_icon' },
                            { 'label' },
                        },
                    }
                }
            }
        },

        keymap = {
            preset = 'enter',
        },

        appearance = {
            kind_icons = {
                Text = "󰉿",
                Method = "󰆧",
                Function = "󰊕",
                Constructor = "",
                Field = "󰜢",
                Variable = "󰀫",
                Class = "󰠱",
                Struct = "",
                Interface = "",
                Module = "󰮄",
                Property = "󰜢",
                Unit = "",
                Value = "󰎠",
                Enum = "",
                EnumMember = "",
                Keyword = "󰌋",
                Snippet = "󱄽",
                Color = "󰏘",
                File = "󰈙",
                Reference = "",
                Folder = "󰉋",
                Constant = "",
                Event = "",
                Operator = "󰆕",
                TypeParameter = '  ',
            }
        },

        completion = {
            menu = {
                draw = {
                    columns = {
                        { 'kind_icon' },
                        { 'label' },
                        { 'source_name' },
                        { 'kind' },
                    },
                    components = {
                        label = {
                            width = { max = 60 },
                            text = function(ctx)
                                return require("colorful-menu").blink_components_text(ctx)
                            end,
                            highlight = function(ctx)
                                return require("colorful-menu").blink_components_highlight(ctx)
                            end,
                        },
                        kind_icon = {
                            text = function(ctx)
                                return ctx.kind_icon .. ctx.icon_gap
                            end,
                            highlight = function(ctx)
                                local _, hl, _ = require('mini.icons').get('lsp', ctx.kind)
                                return hl
                            end,
                        },

                        kind = {
                            text = function(ctx)
                                return '<' .. ctx.kind .. '>'
                            end,

                            highlight = function(ctx)
                                local _, hl, _ = require('mini.icons').get('lsp', ctx.kind)
                                return hl
                            end,
                        },
                    },
                },
                max_height = 12,
            },
            documentation = {
                auto_show = true,
            },
            ghost_text = {
                enabled = true
            },
            list = {
                selection = {
                    preselect = false,
                    auto_insert = false
                }
            },
        },

        sources = {
            default = {
                'snippets',
                'lsp',
                'path',
                'buffer'
            },
            per_filetype = { sql = { inherit_defaults = true, 'dadbod' } },
            providers = {
                lsp = { name = "󰘧" },
                snippets = { name = "⋗" },
                buffer = { name = "󰏉" },
                path = { name = "" },
                dadbod = {
                    name = "",
                    module = "vim_dadbod_completion.blink",
                },
            }
        },

        signature = { enabled = true },
    },
}
