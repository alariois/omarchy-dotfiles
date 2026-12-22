-- rust-analyzer runs a project's build scripts and macros, and rustup runs the
-- toolchain a project names, `cargo metadata` included. So nothing starts in a
-- project that is not trusted (config/trust.lua). After allowing one that was
-- ignored: :e
local function is_library(file)
    local home = vim.env.HOME
    for _, dir in ipairs({
        (vim.env.CARGO_HOME or home .. "/.cargo") .. "/registry/src/",
        (vim.env.CARGO_HOME or home .. "/.cargo") .. "/git/checkouts/",
        (vim.env.RUSTUP_HOME or home .. "/.rustup") .. "/toolchains/",
    }) do
        if vim.startswith(file, dir) then
            return true
        end
    end
    return false
end

return {
  'mrcjkb/rustaceanvim',
  appendversion = '^5', -- Recommended
  lazy = false, -- This plugin is already lazy
  init = function()
    vim.g.rustaceanvim = {
      server = {
        auto_attach = function(bufnr)
          local file = vim.api.nvim_buf_get_name(bufnr)
          if vim.bo[bufnr].buftype ~= "" or file == "" or vim.fn.executable("rust-analyzer") == 0 then
            return false
          end
          -- "Go to definition" into a dependency joins the server that is
          -- running, which has built it already; it never starts one.
          if is_library(vim.fs.normalize(file)) then
            return #require("rustaceanvim.rust_analyzer").get_active_rustaceanvim_clients() > 0
          end
          return require("config.trust").allowed(bufnr)
        end,
        -- Wait 500ms after last keystroke before sending buffer to rust-analyzer
        -- Prevents analysis of half-typed code
        flags = {
          debounce_text_changes = 500,
        },
      },
    }
  end,
}
