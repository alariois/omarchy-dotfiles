-- Prettier runs the project's own copy, plugins and JavaScript config, so only
-- in a project you trust (config/trust.lua). In any other, <leader>cf formats
-- with the language server.
local function prettier(bufnr)
    if not require("config.trust").allowed(bufnr, true) then
        return {}
    end
    return { "prettierd", "prettier", stop_after_first = true }
end

return {
    "stevearc/conform.nvim",
    opts = {
        formatters_by_ft = {
            lua = { "stylua" },
            -- Conform will run multiple formatters sequentially
            python = { "isort", "black" },
            -- You can customize some of the format options for the filetype (:help conform.format)
            rust = { "rustfmt" },
            javascript = prettier,
            typescript = prettier,
            cpp = { "clang-format" },
            c = { "clang-format" },
        },
        formatters = {
            -- rustup would run the rustfmt of a toolchain the project names,
            -- which can be a file in it. One not trusted gets stable's.
            rustfmt = {
                env = function(_, ctx)
                    if require("config.trust").allowed(ctx.buf, true) then
                        return {}
                    end
                    return { RUSTUP_TOOLCHAIN = "stable" }
                end,
            },
        },
        format_on_save = false,
        -- format_on_save = {
        --     -- These options will be passed to conform.format()
        --     timeout_ms = 500,
        --     lsp_format = "fallback",
        -- },
    },
}
