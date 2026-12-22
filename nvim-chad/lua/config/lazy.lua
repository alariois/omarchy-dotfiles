-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
    local lazyrepo = "https://github.com/folke/lazy.nvim.git"
    local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
            { out, "WarningMsg" },
            { "\nPress any key to exit..." },
        }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
    -- The commit lazy-lock.json has, as for every other plugin, and not what
    -- the branch is at today. None of it has run yet.
    local lock = vim.fn.stdpath("config") .. "/lazy-lock.json"
    local commit = vim.json.decode(table.concat(vim.fn.readfile(lock), "\n"))["lazy.nvim"].commit
    out = vim.fn.system({ "git", "-C", lazypath, "checkout", "--quiet", "--detach", commit })
    if vim.v.shell_error ~= 0 then
        vim.fn.delete(lazypath, "rf")
        vim.api.nvim_echo({ { "lazy.nvim has no commit " .. commit .. ":\n" .. out, "ErrorMsg" } }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
end
vim.opt.rtp:prepend(lazypath)

-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.g.loaded_perl_provider = 0

    
require("config.options")
require("config.c_formatting")

-- Setup lazy.nvim
require("lazy").setup({
    spec = {
        -- import your plugins
        { import = "plugins" },
    },
    -- Configure any other settings here. See the documentation for more details.
    -- colorscheme that will be used when installing plugins.
    install = { colorscheme = { "kanagawa" } },
    -- automatically check for plugin updates
    checker = { enabled = true },
})

require("config.keymaps")

-- For video recording purposes
-- vim.cmd("ShowkeysToggle")
