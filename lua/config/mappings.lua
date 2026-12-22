local M = {}
local map = vim.keymap.set
local opts = {noremap = true, silent = true}


-- Movement --
-- map("n", "<C-h>", "<C-w>h")
-- map("n", "<C-l>", "<C-w>l")
-- map("n", "<C-j>", "<C-w>j")
-- map("n", "<C-k>", "<C-w>k")
map("n", "df", "<C-t><C-t>")
map("v", "<", "<gv")
map("v", ">", ">gv")
map("v", "<leader>y", "*y")
map("v", "K", ":m .-2<CR>==gv")
map("v", "J", ":m '>+1<CR>==gv")
map("n", "<leader>a", "ggVG")
map("n", "<C-k>", "20k")
map("n", "<C-j>", "20j")
map("n", "<C-g>", function()
    local path = vim.fn.expand("%:p")
    vim.fn.setreg("+", path)
    vim.notify(path)
end, opts)

-- NvimTree --
-- map("n", "<C-n>", "<cmd> NvimTreeToggle <CR>")
-- map("n", "<leader>e", "<cmd> NvimTreeToggle <CR>")
-- map("n", "<leader>p", "+p")
-- map("n", "<C-j>", "20j")
-- map("n", "<C-k>", "20k")
-- map("v", "p", "_dP")

-- Bufferline
map("n", "<C-l>", function()
    vim.cmd.checktime(tostring(vim.api.nvim_get_current_buf()))
end, { desc = "Refresh current file from disk" })
map("n", "<C-w>", ":BufDel<CR>")
map("n", "<Tab>", "<cmd>bnext<CR>", { desc = "Next buffer" })
map("n", "<S-Tab>", "<cmd>bprevious<CR>", { desc = "Previous buffer" })

-- Telescope -- 
local builtin = require 'telescope.builtin'
vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[S]earch [H]elp' })
vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
vim.keymap.set('n', '<leader>ff', builtin.find_files, { desc = '[S]earch [F]iles' })
vim.keymap.set('n', '<leader>ss', builtin.builtin, { desc = '[S]earch [S]elect Telescope' })
vim.keymap.set('n', '<leader>fs', builtin.grep_string, { desc = '[S]earch current [W]ord' })
vim.keymap.set('n', '<leader>fw', builtin.live_grep, { desc = '[S]earch by [G]rep' })
vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
vim.keymap.set('n', '<leader>fr', builtin.resume, { desc = '[S]earch [R]esume' })
vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
vim.keymap.set('n', '<leader><leader>', builtin.buffers, { desc = '[ ] Find existing buffers' })
vim.keymap.set('n', '<leader>fb', ':Telescope current_buffer_fuzzy_find<CR>')
vim.keymap.set('n', '<leader>fy', 
    function()
        vim.cmd('normal! b')
        vim.cmd('normal! yw')
        local word = vim.fn.getreg('"'):gsub("%s+$", "")
        builtin.grep_string({search = word})
    end
)

-- Comments --
map("n", "<leader>/", 
    function()
        require("Comment.api").toggle.linewise.current()
    end)
map("v", "<leader>/", "<ESC><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<CR>")

-- Hop --
map("n", "f", ":HopWord<CR>")
vim.cmd("hi HopNextKey guifg=#ff9900")
vim.cmd("hi HopNextKey1 guifg=#ff9900")
vim.cmd("hi HopNextKey2 guifg=#ff9900")

-- LSP --

-- terminal mode --
map("t", "<Esc><Esc>", '<Cv-><C-n>')
vim.api.nvim_set_keymap("t", "<Esc><Esc>", [[<C-\><C-N>]], {noremap=true, silent=true})

-- oil --
map("n", "<C-n>", "<cmd>Oil<CR>")

-- Git diff --
local function git_diff(mode, file, root)
    if not file and vim.bo.buftype ~= "" then
        vim.notify("Open a file to inspect its Git diff", vim.log.levels.WARN)
        return
    end
    file = file or vim.api.nvim_buf_get_name(0)
    if file == "" then
        vim.notify("Open a file to inspect its Git diff", vim.log.levels.WARN)
        return
    end

    local dir = root or vim.fn.fnamemodify(file, ":h")
    local name = vim.fn.fnamemodify(file, ":t")
    local prefix = vim.system({ "git", "-C", dir, "rev-parse", "--show-prefix" }, { text = true }):wait()
    if prefix.code ~= 0 then
        vim.notify(vim.trim(prefix.stderr), vim.log.levels.ERROR)
        return
    end
    local path = root and file:sub(#root + 2) or prefix.stdout:gsub("\n$", "") .. name

    local function git_version(revision)
        local object = revision .. ":" .. path
        local exists = vim.system({ "git", "-C", dir, "cat-file", "-e", object }):wait()
        if exists.code ~= 0 then
            return {}
        end
        local result = vim.system({ "git", "-C", dir, "show", object }, { text = true }):wait()
        if result.code ~= 0 then
            vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
            return nil
        end
        return result.stdout == "" and {} or vim.split(result.stdout:gsub("\n$", ""), "\n", { plain = true })
    end

    local old_label = mode == "unstaged" and "Index" or "HEAD"
    local new_label = mode == "staged" and "Index" or "Working tree"
    local old_lines = git_version(mode == "unstaged" and "" or "HEAD")
    local new_lines
    local file_exists = vim.fn.filereadable(file) == 1
    if mode == "staged" then
        new_lines = git_version("")
    elseif file_exists then
        new_lines = vim.fn.readfile(file)
    else
        new_lines = {}
    end
    if not old_lines or not new_lines then
        return
    end

    local stage
    if mode ~= "staged" then
        stage = function(close)
            local exists_now = vim.fn.filereadable(file) == 1
            if exists_now ~= file_exists or (exists_now and not vim.deep_equal(vim.fn.readfile(file), new_lines)) then
                vim.notify("File changed since this diff was opened. Reopen the diff before staging.", vim.log.levels.WARN)
                return
            end
            local result = vim.system({ "git", "-C", dir, "--literal-pathspecs", "add", "--", file }, { text = true }):wait()
            if result.code ~= 0 then
                vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
                return
            end
            vim.notify("Staged " .. name)
            close()
            git_diff("staged", file, root)
        end
    end

    require("git_diff_view").open(name, old_label, new_label, old_lines, new_lines, mode, stage)
end

map("n", "<leader>gg", function()
    git_diff("all")
end, { desc = "Git diff for current file" })
map("n", "<leader>gu", function()
    git_diff("unstaged")
end, { desc = "Unstaged diff for current file" })
map("n", "<leader>gs", function()
    git_diff("staged")
end, { desc = "Staged diff for current file" })

-- Git status --
map("n", "<leader>gt", function()
    local previous = vim.api.nvim_get_current_buf()
    local file = vim.api.nvim_buf_get_name(0)
    local dir = vim.bo.buftype == "" and file ~= "" and vim.fn.fnamemodify(file, ":h") or vim.fn.getcwd()
    local result = vim.system({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { text = true }):wait()
    if result.code ~= 0 then
        vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
        return
    end
    local root = result.stdout:gsub("\n$", "")
    local function get_status()
        local status = vim.system({ "git", "-C", root, "status", "--porcelain=v1", "-z", "--untracked-files=all", "--no-renames" }):wait()
        if status.code ~= 0 then
            vim.notify(vim.trim(status.stderr), vim.log.levels.ERROR)
            return
        end

        local lines = { "Git status — " .. root, "Enter: open diff | q: close", "" }
        local files = {}
        for _, entry in ipairs(vim.split(status.stdout, "\0", { plain = true, trimempty = true })) do
            local path = entry:sub(4)
            table.insert(lines, entry:sub(1, 3) .. vim.fn.strtrans(path))
            files[#lines] = root .. "/" .. path
        end
        if next(files) == nil then
            table.insert(lines, "No Git changes")
        end
        return lines, files
    end

    local lines, files = get_status()
    if not lines then return end

    local buf = vim.api.nvim_create_buf(true, true)
    vim.api.nvim_buf_set_name(buf, "git-status://" .. buf .. "/Git status")
    vim.bo[buf].bufhidden = "hide"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    map("n", "<CR>", function()
        local selected = files[vim.api.nvim_win_get_cursor(0)[1]]
        if selected then
            git_diff("all", selected, root)
        end
    end, { buffer = buf, desc = "Open selected file's Git diff" })
    map("n", "q", function()
        if vim.api.nvim_buf_is_valid(previous) then
            vim.api.nvim_set_current_buf(previous)
        end
        vim.api.nvim_buf_delete(buf, {})
    end, { buffer = buf, desc = "Close Git status" })
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_win_set_cursor(0, { 4, 0 })
    vim.api.nvim_create_autocmd("BufWinEnter", {
        buffer = buf,
        callback = function()
            local updated_lines, updated_files = get_status()
            if not updated_lines then return end
            files = updated_files
            vim.bo[buf].modifiable = true
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, updated_lines)
            vim.bo[buf].modifiable = false
            vim.bo[buf].modified = false
        end,
    })
end, { desc = "Git status" })
