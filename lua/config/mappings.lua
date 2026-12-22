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
map("n", "<Tab>", ":BufferLineCycleNext<CR>")
map("n", "<S-Tab>", ":BufferLineCyclePrev<CR>")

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
local function git_diff(mode, args)
    local file = vim.api.nvim_buf_get_name(0)
    if vim.bo.buftype ~= "" or file == "" then
        vim.notify("Open a file to inspect its Git diff", vim.log.levels.WARN)
        return
    end

    local dir = vim.fn.fnamemodify(file, ":h")
    local name = vim.fn.fnamemodify(file, ":t")
    local command = { "git", "-C", dir, "--literal-pathspecs", "diff", "--no-color" }
    vim.list_extend(command, args)
    vim.list_extend(command, { "--", name })
    local result = vim.system(command, { text = true }):wait()
    if result.code ~= 0 then
        vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
        return
    end

    if mode ~= "staged" and result.stdout == "" and vim.fn.filereadable(file) == 1 then
        local untracked = vim.system({ "git", "-C", dir, "--literal-pathspecs", "ls-files", "--others", "--exclude-standard", "--", name }, { text = true }):wait()
        if untracked.code == 0 and untracked.stdout ~= "" then
            result = vim.system({ "git", "-C", dir, "diff", "--no-color", "--no-index", "--", "/dev/null", name }, { text = true }):wait()
            if result.code > 1 then
                vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
                return
            end
        end
    end

    local output = result.stdout
    if output == "" then
        output = "No " .. mode .. " Git changes in " .. name
    end
    local buf = vim.api.nvim_create_buf(true, true)
    vim.api.nvim_buf_set_name(buf, "git-diff://" .. buf .. "/" .. name .. " (" .. mode .. ").diff")
    vim.bo[buf].bufhidden = "hide"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(output, "\n", { plain = true, trimempty = true }))
    vim.bo[buf].filetype = "diff"
    vim.bo[buf].modifiable = false
    vim.api.nvim_set_current_buf(buf)
end

map("n", "<leader>gg", function()
    git_diff("all", { "HEAD" })
end, { desc = "Git diff for current file" })
map("n", "<leader>gu", function()
    git_diff("unstaged", {})
end, { desc = "Unstaged diff for current file" })
map("n", "<leader>gs", function()
    git_diff("staged", { "--cached" })
end, { desc = "Staged diff for current file" })
