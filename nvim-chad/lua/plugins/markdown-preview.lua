-- Live markdown preview in the browser, synced to the cursor.
--
-- NOTE on `build`: upstream's usual install step (`mkdp#util#install()`) pulls
-- a prebuilt Node binary that SEGFAULTS on this machine's glibc (2.44). The
-- plugin falls back to running the app with `node` whenever that binary is
-- absent, which works fine, so we build the Node app instead and never fetch
-- the binary.
return {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreview", "MarkdownPreviewStop", "MarkdownPreviewToggle" },
    build = function()
        local dir = require("lazy.core.config").plugins["markdown-preview.nvim"].dir
        vim.fn.system({ "npm", "--prefix", dir .. "/app", "install", "--no-save", "--no-audit", "--no-fund" })
        -- npm installs the versions upstream's yarn.lock pins, but rewrites the
        -- file as it goes, even with --no-save -- and Lazy will not update a
        -- plugin with local changes. Put it back. (--no-package-lock would
        -- leave it alone, but by ignoring it, pins and all.)
        vim.fn.system({ "git", "-C", dir, "checkout", "--", "app/yarn.lock" })
        -- Make sure a previously downloaded (crashing) binary can't win.
        for _, bin in ipairs(vim.fn.glob(dir .. "/app/bin/markdown-preview-*", false, true)) do
            if not bin:match("%.bak$") then
                vim.fn.delete(bin)
            end
        end
    end,
    init = function()
        vim.g.mkdp_filetypes = { "markdown" }
        -- Leave the preview tab open when switching away from the buffer.
        vim.g.mkdp_auto_close = 0
        -- No HTML from the file: the page's server hands out any file you can
        -- read, so a script in somebody's README could fetch and send them.
        -- Not the whole answer: the plugin puts dot, flowchart and
        -- sequence-diagrams blocks in the page unescaped whatever this says,
        -- so do not preview a file from someone you do not trust.
        vim.g.mkdp_preview_options = { mkit = { html = false } }
    end,
    config = function()
        -- mkdp defines its commands as BUFFER-LOCAL from its own FileType
        -- autocmd. When lazy loads the plugin on demand that event has already
        -- passed for the open buffer, so re-fire it or the commands silently
        -- do nothing.
        vim.cmd([[do FileType]])
    end,
    keys = {
        {
            "<leader>mp",
            "<cmd>MarkdownPreviewToggle<CR>",
            ft = "markdown",
            desc = "Toggle markdown preview (browser)",
        },
    },
}
