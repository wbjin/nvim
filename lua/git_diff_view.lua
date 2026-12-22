local M = {}
local namespace = vim.api.nvim_create_namespace("git_diff_view")

local function as_text(lines)
    return #lines > 0 and table.concat(lines, "\n") .. "\n" or ""
end

local function wrap(text, width, tabstop)
    if not text:find("\t", 1, true) and vim.fn.strdisplaywidth(text) <= width then
        return { text }
    end
    local parts, part, column = {}, "", 0
    for _, char in ipairs(vim.fn.split(text, "\\zs")) do
        local value = char
        if char == "\t" then
            value = string.rep(" ", tabstop - column % tabstop)
        end
        column = column + vim.fn.strdisplaywidth(value)
        if vim.fn.strdisplaywidth(part .. value) > width then
            table.insert(parts, part)
            part = ""
        end
        part = part .. value
    end
    table.insert(parts, part)
    return parts
end

local function pad(text, width)
    return text .. string.rep(" ", math.max(0, width - vim.fn.strdisplaywidth(text)))
end

function M.open(name, old_label, new_label, old_lines, new_lines, mode, stage)
    local previous = vim.api.nvim_get_current_buf()
    local tabstop = vim.bo.tabstop
    local hunks = vim.diff(as_text(old_lines), as_text(new_lines), {
        result_type = "indices",
        algorithm = "histogram",
    })
    local buf = vim.api.nvim_create_buf(true, true)
    vim.api.nvim_buf_set_name(buf, "git-diff://" .. buf .. "/" .. name .. " (" .. mode .. ").diff")
    vim.bo[buf].bufhidden = "hide"
    vim.api.nvim_set_current_buf(buf)

    local changes, rendered_width = {}, nil
    local number_width = #tostring(math.max(#old_lines, #new_lines, 1))
    local function render()
        local win = vim.api.nvim_get_current_win()
        local textoff = vim.fn.getwininfo(win)[1].textoff
        local width = math.max(number_width + 12, math.floor((vim.api.nvim_win_get_width(win) - textoff - 5) / 2))
        if width == rendered_width then
            return
        end
        rendered_width = width
        changes = {}
        local content_width = width - number_width - 1
        local lines, highlights = {}, {}
        local separator = " │ "

        local function add_row(left, right, removed, added)
            local row = #lines
            left = pad(left, width)
            table.insert(lines, left .. separator .. pad(right, width))
            if removed then
                table.insert(highlights, { row, 0, #left, "DiffDelete" })
            end
            if added then
                table.insert(highlights, { row, #left + #separator, #lines[#lines], "DiffAdd" })
            end
        end

        local function cell(number, text)
            return string.format("%" .. number_width .. "s ", number or "") .. text
        end

        local function add_lines(old_number, new_number, changed)
            local left = wrap(old_number and old_lines[old_number] or "", content_width, tabstop)
            local right = wrap(new_number and new_lines[new_number] or "", content_width, tabstop)
            for i = 1, math.max(#left, #right) do
                add_row(cell(i == 1 and old_number or nil, left[i] or ""),
                    cell(i == 1 and new_number or nil, right[i] or ""),
                    changed and old_number ~= nil, changed and new_number ~= nil)
            end
        end

        add_row(wrap(old_label .. " | " .. name, width, tabstop)[1],
            wrap(new_label .. " | " .. name, width, tabstop)[1])
        if stage then
            add_row("s: stage file", "q: close diff")
        end
        add_row(string.rep("─", width), string.rep("─", width))

        local old_index, new_index = 1, 1
        for _, hunk in ipairs(hunks) do
            local old_start, old_count, new_start, new_count = unpack(hunk)
            if old_count == 0 then old_start = old_start + 1 end
            if new_count == 0 then new_start = new_start + 1 end
            while old_index < old_start and new_index < new_start do
                add_lines(old_index, new_index, false)
                old_index, new_index = old_index + 1, new_index + 1
            end
            table.insert(changes, #lines + 1)
            for i = 0, math.max(old_count, new_count) - 1 do
                add_lines(i < old_count and old_start + i or nil,
                    i < new_count and new_start + i or nil, true)
            end
            old_index, new_index = old_start + old_count, new_start + new_count
        end
        while old_index <= #old_lines or new_index <= #new_lines do
            add_lines(old_index <= #old_lines and old_index or nil,
                new_index <= #new_lines and new_index or nil, false)
            old_index, new_index = old_index + 1, new_index + 1
        end

        vim.bo[buf].modifiable = true
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
        for _, highlight in ipairs(highlights) do
            local row, start_col, end_col, group = unpack(highlight)
            vim.api.nvim_buf_set_extmark(buf, namespace, row, start_col, {
                end_col = end_col,
                hl_group = group,
            })
        end
        vim.bo[buf].modifiable = false
        vim.bo[buf].modified = false
    end

    local function jump(direction)
        local row = vim.api.nvim_win_get_cursor(0)[1]
        for i = 1, #changes do
            local target = direction == 1 and changes[i] or changes[#changes - i + 1]
            if (target - row) * direction > 0 then
                vim.api.nvim_win_set_cursor(0, { target, 0 })
                return
            end
        end
    end

    vim.keymap.set("n", "]c", function() jump(1) end, { buffer = buf, desc = "Next change" })
    vim.keymap.set("n", "[c", function() jump(-1) end, { buffer = buf, desc = "Previous change" })
    local function close()
        if vim.api.nvim_buf_is_valid(previous) then
            vim.api.nvim_set_current_buf(previous)
        end
        vim.api.nvim_buf_delete(buf, {})
    end
    vim.keymap.set("n", "q", close, { buffer = buf, desc = "Close Git diff" })
    if stage then
        vim.keymap.set("n", "s", function() stage(close) end, { buffer = buf, desc = "Stage reviewed file" })
    end

    vim.api.nvim_create_autocmd("BufWinEnter", { buffer = buf, callback = render })
    local resize = vim.api.nvim_create_autocmd("WinResized", {
        callback = function()
            if vim.api.nvim_get_current_buf() == buf then render() end
        end,
    })
    vim.api.nvim_create_autocmd("BufWipeout", {
        buffer = buf,
        once = true,
        callback = function() vim.api.nvim_del_autocmd(resize) end,
    })
    render()
end

return M
