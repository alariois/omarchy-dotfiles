-- Some keyboard mappings as I don't want to break my fingers, while typing on a "german" keyboard ;)
vim.opt.langmap = "+]ü["
-- Plain langmap remapping does not seem to do the trick :(
vim.keymap.set("n", "ü", "[", { remap = true })

vim.opt.expandtab = true -- Convert tabs to spaces
vim.opt.shiftwidth = 4 -- Amount to indent with << and >>
vim.opt.tabstop = 4 -- How many spaces are shown per Tab
vim.opt.softtabstop = 4 -- How many spaces are applied when pressing Tab

vim.opt.smarttab = true
vim.opt.smartindent = true
vim.opt.autoindent = true -- Keep identation from previous line

-- Enable break indent
vim.opt.breakindent = true

-- Always show relative line numbers
vim.opt.number = true
vim.opt.relativenumber = true

-- Show line under cursor
vim.opt.cursorline = false

-- Store undos between sessions
vim.opt.undofile = true

-- Enable mouse mode, can be useful for resizing splits for example!
vim.opt.mouse = "a"

-- Don't show the mode, since it's already in the status line
vim.opt.showmode = false

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Keep signcolumn on by default
vim.opt.signcolumn = "yes"

-- Configure how new splits should be opened
vim.opt.splitright = true
vim.opt.splitbelow = true

-- Sets how neovim will display certain whitespace characters in the editor.
--  See `:help 'list'`
--  and `:help 'listchars'`
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Minimal number of screen lines to keep above and below the cursor.
vim.opt.scrolloff = 5

-- disable 'unnamedplus' opiton for clipboard
vim.opt.clipboard = ""

vim.opt.wrap = false

-- Allow project-local .nvim.lua files (e.g. for containerized clangd)
vim.o.exrc = true

-- Suppress rust-analyzer internal panics from interrupting editing
local original_notify = vim.notify
vim.notify = function(msg, level, opts)
    if type(msg) == "string" and msg:match("request handler panicked") then
        vim.log.levels.DEBUG = vim.log.levels.DEBUG -- silently discard
        return
    end
    return original_notify(msg, level, opts)
end

-- env-secrets edit: the file is decrypted here, and nothing of it is to stay
-- on disk. An undo file would keep every version of it.
if vim.env.OMARCHY_SECRET_EDIT then
    vim.opt.undofile = false
    vim.opt.swapfile = false
    vim.opt.backup = false
    vim.opt.writebackup = false
    vim.opt.shadafile = "NONE"
end
