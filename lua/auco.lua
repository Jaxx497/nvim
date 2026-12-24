-- Mark 0 goes back to last open buffer
vim.api.nvim_create_autocmd("BufReadPost", {
    callback = function()
        local mark =
            vim.api.nvim_buf_get_mark(0, '"')
        if mark[1] >
            1 and
            mark[1] <=
            vim.api.nvim_buf_line_count(0)
        then
            vim.api.nvim_win_set_cursor(0, mark)
        end
    end,
})

-- Change dimming color
vim.api.nvim_create_autocmd({ "VimEnter", "ColorScheme" }, {
    callback = function()
        vim.api.nvim_set_hl(0, "SnacksDim", { fg = '#242424', italic = true })
    end
})

vim.api.nvim_create_autocmd('LspAttach', {
    callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client:supports_method('textDocument/foldingRange') then
            local win = vim.api.nvim_get_current_win()
            vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
        end
    end,
})
vim.api.nvim_create_autocmd('LspDetach', { command = 'setl foldexpr < ' })

-- Grep straight to qflist
vim.api.nvim_create_user_command('Rg', function(opts)
    vim.cmd('silent grep! ' .. opts.args)
    vim.cmd('copen')
end, { nargs = 1, complete = 'file' })

-- Fix capital letters on commands
vim.cmd [[command! W write]]
vim.cmd [[command! Wq wq]]
vim.cmd [[command! Q q]]

toggle_term = function()
    -- Check if we're in terminal mode
    local in_terminal = vim.bo.buftype == "terminal"
    if in_terminal then
        -- Hide the terminal if we're in terminal mode
        vim.cmd("hide")
    else
        Snacks.terminal.toggle("zsh")
    end
end

-- Custom table format, logic lives in ftplugin/fxl.lua
vim.filetype.add({ extension = { fxl = "fxl" } })

-- SQL formatting
do
    -- sql-formatter instead of sqruff: sqruff fixes lint errors but doesn't lay queries out
    local config = vim.json.encode({
        language = "sqlite",
        keywordCase = "upper",
        functionCase = "upper",
        dataTypeCase = "upper",
        tabWidth = 4,
        paramTypes = { named = { ":" } }, -- dadbod-ui bind parameters
    })

    -- LT02 (indentation) only: the other fixers can rewrite the query itself
    local fix_config = vim.fn.stdpath("config") .. "/sqruff-fix.cfg"

    local function format()
        if vim.fn.executable("sql-formatter") == 0 then
            return vim.notify("Missing formatter, run :MasonInstall sql-formatter", vim.log.levels.WARN)
        end
        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        if table.concat(lines):match("^%s*$") then return end

        local out = vim.system({ "sql-formatter", "-c", config }, { stdin = lines, text = true }):wait(5000)
        -- leave the buffer alone on a parse error
        if out.code ~= 0 then return vim.notify(out.stderr, vim.log.levels.WARN) end

        -- then let sqruff unindent the joins, which its linter would flag.
        -- it exits non-zero on unfixable lints but still prints the query
        local sql = out.stdout
        if vim.fn.executable("sqruff") == 1 then
            local fixed = vim.system({ "sqruff", "fix", "--dialect", "sqlite", "--config", fix_config, "-" }, { stdin = sql, text = true }):wait(5000)
            if fixed.stdout:match("%S") then sql = fixed.stdout end
        end

        local new = vim.split(sql, "\n", { trimempty = true })
        if vim.deep_equal(lines, new) then return end
        local view = vim.fn.winsaveview()
        vim.api.nvim_buf_set_lines(0, 0, -1, false, new)
        vim.fn.winrestview(view)
    end

    vim.api.nvim_create_autocmd("FileType", {
        pattern = "sql",
        group = vim.api.nvim_create_augroup("sql_format", {}),
        callback = function(ev)
            vim.keymap.set("n", "<F3>", format, { buffer = ev.buf, silent = true })
            -- FileType can fire again on the same buffer, don't stack save hooks
            vim.api.nvim_clear_autocmds({ group = "sql_format", event = "BufWritePre", buffer = ev.buf })
            vim.api.nvim_create_autocmd("BufWritePre", { group = "sql_format", buffer = ev.buf, callback = format })
        end,
    })
end
