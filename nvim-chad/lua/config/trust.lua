-- May this project run its own code? Rust's tools and Prettier do that by
-- design: rust-toolchain.toml names the binaries to use, build.rs runs when
-- rust-analyzer looks at a crate, and a Prettier config can be JavaScript. So
-- they ask first, with Neovim's own prompt, the one .nvim.lua files get:
-- (a)llow and (d)eny are remembered for that directory in stdpath("state")
-- .. "/trust", and :trust ++remove <directory> forgets.
--
-- Trust is for a repository, by name: what a pull brings later is trusted too,
-- and so is an archive without a .git unpacked inside it. A repository inside
-- another is asked about on its own.
local M = {}

local MARKERS = { "Cargo.toml", "rust-project.json", "rust-toolchain.toml", "rust-toolchain", "package.json" }

-- The repository a file is in; without one, the nearest directory that looks
-- like a project, or the file's own.
local function root_of(file)
    local dir = vim.fs.root(file, ".git") or vim.fs.root(file, MARKERS) or vim.fs.dirname(file)
    return dir and vim.uv.fs_realpath(dir)
end

-- Roots ignored so far, and when, so that opening ten files asks once. One
-- press of a key can check more than once too: hence the second below.
local ignored = {}

local function root_allowed(root, again)
    -- A line break would write a line of its own to the trust list. Home and /
    -- would be trust in everything below them that is not a repository.
    if not root or root:find("%c") or root == "/" or root == vim.uv.fs_realpath(vim.env.HOME) then
        return false
    end
    if ignored[root] and (not again or vim.uv.now() - ignored[root] < 1000) then
        return false
    end
    local ok = vim.secure.read(root) == true
    vim.uv.update_time()
    ignored[root] = not ok and vim.uv.now() or nil
    return ok
end

-- Asks when there is no answer yet. `again` also asks about a project ignored
-- earlier: for a key you pressed, not for opening a file.
function M.allowed(bufnr, again)
    local file = vim.api.nvim_buf_get_name(bufnr or 0)
    if file == "" or file:find("^%a[%w+.-]*://") then
        return false
    end
    file = vim.fs.normalize(vim.fn.fnamemodify(file, ":p"))
    local root = root_of(file)
    -- The tools look for their settings from the name the file was opened by,
    -- so a link to a file in a trusted project is not enough, nor one from it.
    local real = vim.uv.fs_realpath(file)
    local real_root = real and root_of(real) or root
    return root_allowed(root, again) and (real_root == root or root_allowed(real_root, again))
end

return M
