-- PORTING: copy this file to ftplugin/, then put these lines in init.lua
--   vim.g.mapleader = " "
--   vim.g.maplocalleader = " "   -- the fxl keys use this one
--   vim.opt.tabstop = 4
--   vim.opt.expandtab = true
--   vim.opt.termguicolors = true -- for the custom tag colour
--   vim.filetype.add({ extension = { fxl = "fxl" } })

local MULT = 1.077 -- tune here
local GAP = 2      -- spaces after the longest text
local SEP = "\t\t" -- separator before the numbers
local ONP = "ONP"  -- label of the on-prem row, left out of the staffing total
local TEMPLATE = "===== STAFFING =========================\n" .. ("%-28s%3d\n"):format(ONP, 150) .. [[
OB1  patrick        		  0
OB2  cisco          		  0
OB3  conova         		  0
OB4  derek          		  0
OB5  tteo           		  0
OB6  mason          		  0
OB7  jesse          		  0
OLD  luis / ritesh  		  0
NEW  david / chris  		  0
CEN  jake           		  0
VAN  chip           		  0
FCR                 		  0
SWI                 		  0
TRN                 		  0]]
-- Rows bracketed together with their combined share, by row label
local GROUPS = {
    { labels = { "OB1", "OB2", "OB3", "OB4", "OB5", "OB6", "OB7" } },
    { labels = { "NEW", "OLD" } },
    { labels = { "CEN", "VAN", "FCR", "SWI", "TRN" } },
}
local TAG_WIDTH = 15            -- log messages start this many columns after the "["
local TIME = "^%d%d:%d%d:%d%d " -- log lines are never table rows
local ns = vim.api.nvim_create_namespace("fxl_sum")
local show_shares = true        -- per-row percentages, toggled with <leader>fp

-- A table is a run of non-blank lines with a "=====" header; a row is "{text} {number}"
local function blocks(lines)
    local result, cur = {}, nil
    for i, line in ipairs(lines or vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
        if not line:find("%S") then
            cur = nil
        else
            if not cur then
                cur = { rows = {} }
                result[#result + 1] = cur
            end
            cur.last = i - 1
            if line:find("^=====") then cur.header = true end
            local text, num = line:match("^(.-)%s+(%S+)%s*$")
            if tonumber(num) and not line:find(TIME) then
                table.insert(cur.rows, { idx = i - 1, text = vim.trim(text), num = num })
            end
        end
    end
    return vim.tbl_filter(function(b) return b.header and #b.rows > 0 end, result)
end

local function is_onp(row)
    return row.text:upper() == ONP:upper()
end

-- Staffing total (ONP left out) and the ONP value, if the table has one
local function totals(b)
    local total, onp, onp_row = 0, nil, nil
    for _, r in ipairs(b.rows) do
        if is_onp(r) then
            onp, onp_row = tonumber(r.num), r.idx
        else
            total = total + tonumber(r.num)
        end
    end
    return total, onp, onp_row
end

local function get_line(i)
    return vim.api.nvim_buf_get_lines(0, i, i + 1, false)[1]
end

-- Bracket the rows of one group, right of the row percentages
local function bracket(rows, col, part, width, share)
    local n = #rows
    -- a bracket around rows that aren't together would take in the wrong ones
    if rows[n] - rows[1] ~= n - 1 then return end
    local mid = n == 2 and 2 or math.floor((n + 1) / 2) -- a pair labels its lower row
    for k, row in ipairs(rows) do
        local edge = n == 1 and "──" or k == 1 and "─╮" or k == n and "─╯" or " │"
        local chunks = { { edge, "Comment" } }
        if k == mid then
            chunks[2] = { (" %" .. width .. "s"):format(("%g"):format(part)), "Normal" }
            chunks[3] = { (" · %.1f%%"):format(share), "Comment" }
        end
        vim.api.nvim_buf_set_extmark(0, ns, row, 0, { virt_text = chunks, virt_text_win_col = col })
    end
end

local function update()
    vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
    for _, b in ipairs(blocks()) do
        local total, onp, onp_row = totals(b)
        local right = 0
        for _, r in ipairs(b.rows) do
            local body = get_line(r.idx):gsub("%s+$", "")
            right = math.max(right, vim.fn.strdisplaywidth(body))
            -- colour the number here so only real table rows get it (ONP stays dim)
            if not is_onp(r) then
                vim.api.nvim_buf_set_extmark(0, ns, r.idx, #body - #r.num, { end_col = #body, hl_group = "Statement" })
            end
        end

        -- dim text after a row, right aligned in the column "(100.0%)" wide
        local function annotate(row, text)
            local pad = right - vim.fn.strdisplaywidth(get_line(row))
            vim.api.nvim_buf_set_extmark(0, ns, row, 0,
                { virt_text = { { (" "):rep(pad) .. ("%8s"):format(text), "Comment" } } })
        end

        if onp then -- total minus ONP, shown dim beside the ONP value
            annotate(onp_row, ("(%+g)"):format(total - onp))
        end

        for _, r in ipairs(b.rows) do -- each row's share of the total, dim
            if show_shares and total ~= 0 and not is_onp(r) then
                annotate(r.idx, ("(%.1f%%)"):format(tonumber(r.num) / total * 100))
            end
        end

        local groups, width = {}, 0 -- width of the widest sum, so they line up
        for _, g in ipairs(GROUPS) do
            local part, rows = 0, {}
            for _, r in ipairs(b.rows) do
                if vim.tbl_contains(g.labels, (r.text:match("^%S+") or ""):upper()) then
                    part = part + tonumber(r.num)
                    rows[#rows + 1] = r.idx
                end
            end
            if #rows > 0 then
                groups[#groups + 1] = { rows = rows, part = part }
                width = math.max(width, #("%g"):format(part))
            end
        end
        for _, g in ipairs(groups) do
            local share = total ~= 0 and g.part / total * 100 or 0
            bracket(g.rows, right + (show_shares and total ~= 0 and 11 or 2), g.part, width, share) -- 11 clears " (100.0%) "
        end

        -- the autosum line: both derived values use the higher of total and ONP
        local base = math.max(total, onp or total)
        local shown = math.floor(base * MULT + 0.5)
        local result = math.floor(base * MULT * 20 / 50 + 0.5) * 50 -- nearest 50
        local sum = "= " .. total
        vim.api.nvim_buf_set_extmark(0, ns, b.last, 0, {
            virt_lines = { {
                { (" "):rep(right - #sum) .. sum, "Title" },
                { " -> ",                         "Comment" },
                { tostring(shown),                "Function" },
                { (" (%d)"):format(result),       "Constant" },
            } }
        })
    end
end

local function align()
    local width = vim.fn.strdisplaywidth
    for _, b in ipairs(blocks()) do
        local tw, nw = 0, 0
        for _, r in ipairs(b.rows) do
            tw, nw = math.max(tw, width(r.text)), math.max(nw, #r.num)
        end
        for _, r in ipairs(b.rows) do
            local line = r.text .. (" "):rep(tw - width(r.text) + GAP) .. SEP .. (" "):rep(nw - #r.num) .. r.num
            vim.api.nvim_buf_set_lines(0, r.idx, r.idx + 1, false, { line })
        end
    end
end

-- Insert at the cursor (reusing an empty line); returns the first new row
local function put(lines, is_neighbor)
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local start = vim.api.nvim_get_current_line():find("%S") and row or row - 1
    local prev = vim.api.nvim_buf_get_lines(0, math.max(start - 1, 0), start, false)[1]
    local after = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1]
    local first = start + 1
    -- keep a blank line between this and unrelated text, so tables don't merge
    if start > 0 and prev:find("%S") and not is_neighbor(prev) then
        table.insert(lines, 1, "")
        first = first + 1
    end
    if after and after:find("%S") and not is_neighbor(after) then
        table.insert(lines, "")
    end
    vim.api.nvim_buf_set_lines(0, start, row, false, lines)
    vim.api.nvim_win_set_cursor(0, { first, 0 })
    return first
end

local function template()
    local first = put(vim.split(TEMPLATE, "\n"), function() return false end)
    vim.api.nvim_win_set_cursor(0, { first + 1, 0 }) -- first staffing row
end

local function pad(tag)
    return tag .. (" "):rep(math.max(TAG_WIDTH - #tag, 1))
end

-- msg is optional text to log as is, with no insert mode afterwards
local function log(tag, msg)
    -- logging from inside a table would split it, so go to the end instead
    local at = vim.api.nvim_win_get_cursor(0)[1] - 1
    for _, b in ipairs(blocks()) do
        if at >= b.rows[1].idx and at <= b.last then
            vim.api.nvim_win_set_cursor(0, { vim.api.nvim_buf_line_count(0), 0 })
        end
    end

    local head = os.date("%H:%M:%S ")
    local line = head .. (tag == "" and "[]" or pad("[" .. tag .. "]") .. (msg or ""))
    local row = put({ line }, function(l) return l:find(TIME) end)

    if tag == "BREAK" or tag == "START PRIME" or msg then return end
    if tag ~= "" then return vim.cmd("startinsert!") end

    vim.api.nvim_win_set_cursor(0, { row, #head + 1 }) -- inside the brackets
    vim.cmd("startinsert")
    -- the tag is typed by hand, so line the message up once we leave insert
    vim.api.nvim_create_autocmd("InsertLeave", {
        buffer = 0,
        once = true,
        callback = function()
            local cur = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ""
            local time, typed, msg = cur:match("^(%S+ )(%b[])%s*(.*)$")
            if time then
                vim.api.nvim_buf_set_lines(0, row - 1, row, false, { time .. pad(typed) .. msg })
            end
        end,
    })
end


-- Staffing total and ONP from the bottom-most table with an ONP row
local function staffing(lines)
    local found = blocks(lines)
    for i = #found, 1, -1 do
        local total, onp = totals(found[i])
        if onp then return total, onp end
    end
end

-- staffing.fxl beside this file: as open in nvim (unsaved edits too), else from disk
local function staffing_file()
    local path = vim.fn.expand("%:p:h") .. "/staffing.fxl"
    if vim.fn.bufloaded(path) == 1 then
        return vim.api.nvim_buf_get_lines(vim.fn.bufnr(path), 0, -1, false)
    end
    return vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
end

local function log_staffing()
    local total, onp = staffing() -- this file's own table wins
    if not total then total, onp = staffing(staffing_file()) end
    if not total then
        return vim.notify(("No table with an %s row here or in staffing.fxl"):format(ONP), vim.log.levels.WARN)
    end
    log("staffing", ("%d called up / %d on prem (%+d)"):format(total, onp, total - onp))
end

local function highlight()
    vim.cmd([==[
" Table labels (keep in step with TEMPLATE above)
syn match fxlLabel /\c^\(OB\d\|OLD\|NEW\|CEN\|FCR\|SWI\|VAN\|TRN\)\>/

" Logs: timestamp, then the tag. Later rules win, so the generic tag goes first
syn match fxlTime /^\d\d:\d\d:\d\d\ze / nextgroup=fxlTag,fxlDowntime,fxlBreak skipwhite
syn match fxlTag /\[[^]]*\]/ contained
syn match fxlDowntime /\[downtime\]/ contained
syn match fxlBreak /\[BREAK\]/ contained

hi def link fxlLabel Constant
hi def link fxlOnp Comment
hi def link fxlTime Comment
hi fxlTag guifg=#a6e22e gui=NONE cterm=NONE
hi def link fxlDowntime DiagnosticError
hi def link fxlBreak DiagnosticWarn
]==])
    vim.cmd(([[syn match fxlOnp /\c^%s\>.*/]]):format(ONP))
end

local keymap = vim.keymap.set
local group = vim.api.nvim_create_augroup("fxl" .. vim.api.nvim_get_current_buf(), {})
vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = group,
    buffer = 0,
    callback = update,
})
-- nvim clears syntax when it loads one, which can happen after this file runs
vim.api.nvim_create_autocmd("Syntax", { group = group, buffer = 0, callback = function() highlight() end })
highlight()

keymap("n", "<localleader>fa", function()
    align()
    update()
end)

keymap("n", "<localleader>fp", function()
    show_shares = not show_shares
    update()
end)
keymap("n", "<localleader>n", template)
keymap("n", "<localleader>ls", log_staffing)
for key, tag in pairs({ d = "downtime", l = "general", b = "BREAK", p = "START PRIME" }) do
    vim.keymap.set("n", "<localleader>l" .. key, function() log(tag) end)
end
update()
