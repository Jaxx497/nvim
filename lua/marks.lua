local keymap = vim.keymap.set

-- Letter marks: one per line, drawn by the snacks statuscolumn
local function buf_marks()
    local buf, marks = vim.api.nvim_get_current_buf(), {}
    for _, m in ipairs(vim.list_extend(vim.fn.getmarklist(buf), vim.fn.getmarklist())) do
        local name = m.mark:match("^'(%a)$")
        if name and m.pos[1] == buf then
            table.insert(marks, { name = name, pos = { m.pos[2], m.pos[3] - 1 } })
        end
    end
    return marks
end

-- marks don't trigger a redraw, and snacks caches the statuscolumn for 50ms
local function redraw_marks()
    vim.defer_fn(function() vim.api.nvim__redraw({ valid = false }) end, 60)
end

-- without a line, deletes every mark in the buffer
local function delete_marks(line)
    for _, m in ipairs(buf_marks()) do
        if not line or m.pos[1] == line then vim.api.nvim_buf_del_mark(0, m.name) end
    end
    redraw_marks()
end

keymap("n", "m", function()
    local mark = vim.fn.getcharstr()
    if mark == vim.keycode("<Esc>") then return end
    if mark:match("^%a$") then delete_marks(vim.fn.line(".")) end
    pcall(vim.cmd.normal, { "m" .. mark, bang = true }) -- the builtin m
end, { desc = "Set mark" })

-- dm{mark} deletes that mark, dm! all of them
keymap("n", "dm", function()
    local mark = vim.fn.getcharstr()
    if mark == "!" then return delete_marks() end
    if not mark:match("^%a$") then return end
    vim.cmd.delmarks(mark)
    redraw_marks()
end, { desc = "Delete mark" })

-- ]` and [` that wrap around the buffer
local function jump_mark(dir)
    local marks = vim.tbl_map(function(m) return m.pos end, buf_marks())
    if #marks == 0 then return end
    -- sorted in the direction of travel, so the first one past the cursor wins
    local function past(a, b) return (a[1] - b[1]) * dir > 0 or (a[1] == b[1] and (a[2] - b[2]) * dir > 0) end
    table.sort(marks, function(a, b) return past(b, a) end)
    local cursor = vim.api.nvim_win_get_cursor(0)
    local target = vim.iter(marks):find(function(m) return past(m, cursor) end) or marks[1]
    vim.api.nvim_win_set_cursor(0, target)
end

keymap("n", "]`", function() jump_mark(1) end, { desc = "Next mark (wraps)" })
keymap("n", "[`", function() jump_mark(-1) end, { desc = "Previous mark (wraps)" })
