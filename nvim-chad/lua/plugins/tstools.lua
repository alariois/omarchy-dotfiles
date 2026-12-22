-- The TypeScript server is never the project's own: left to itself the plugin
-- runs node_modules/typescript of whatever repository the file is in, so
-- opening a .ts file in a cloned one would run its code. This is the one Mason
-- installs with prettierd (lsp.lua). Without it nothing is started, since the
-- plugin would then fall back to the project's.
return {
  "pmizio/typescript-tools.nvim",
  dependencies = { "nvim-lua/plenary.nvim", "neovim/nvim-lspconfig" },
  config = function()
    local tsserver = vim.fn.stdpath("data")
      .. "/mason/packages/prettierd/node_modules/@fsouza/prettierd/node_modules/typescript/lib/tsserver.js"
    if vim.fn.filereadable(tsserver) == 0 then
      vim.notify("typescript-tools is off: no TypeScript with Mason's prettierd (:MasonInstall prettierd)", vim.log.levels.WARN)
      return
    end
    require("typescript-tools").setup({ settings = { tsserver_path = tsserver } })
  end,
}
