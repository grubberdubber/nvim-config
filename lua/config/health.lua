-- :checkhealth config
-- Reports the external tools this configuration calls out to, so a fresh
-- machine shows what bootstrap.sh still has to install.
local M = {}
local h = vim.health

-- { command, why the config needs it, pacman package }
local REQUIRED = {
    { "git", "clone, blame, LazyGit and the dashboard git state", "git" },
    { "rg", "Telescope live grep and the project grep", "ripgrep" },
    { "fd", "Telescope file finder", "fd" },
    { "node", "markdownlint, stylelint and every npm-based server", "nodejs" },
    { "python3", "Python servers, formatters and DAP", "python" },
    { "go", "gopls and the Go formatter", "go" },
    { "ruby", "Ruby LSP and RuboCop", "ruby" },
    { "cargo", "rust-analyzer, codelldb and avante.nvim builds", "rustup" },
    { "gcc", "clangd fallback and tree-sitter parser builds", "gcc" },
    { "make", "tree-sitter parser builds", "make" },
    { "tree-sitter", "installing treesitter parsers by hand", "tree-sitter-cli" },
    { "arduino-cli", "Arduino builds and the serial monitor", "arduino-cli" },
}

-- Tools a few features use; their absence disables one feature, not the editor.
local OPTIONAL = {
    { "lazygit", "<leader>gg and the dashboard git panel", "lazygit" },
    { "hurl", ".hurl requests in lua/plugins/api.lua", "hurl" },
    { "jq", "formatting .hurl responses", "jq" },
    { "stylua", "formatting Lua and the pre-commit hook", "stylua" },
    { "dotnet", "C# via roslyn", "dotnet-sdk" },
    { "java", "Java and Kotlin servers", "jdk-openjdk" },
    { "zig", "zig fmt and zls", "zig" },
    { "elixir", "ElixirLS", "elixir" },
    { "ghc", "Haskell tooling", "ghc" },
    { "dart", "Dart and Flutter", "dart" },
    { "wl-copy", "clipboard on Wayland", "wl-clipboard" },
    { "xclip", "clipboard on X11", "xclip" },
}

local function report(entries, level)
    for _, entry in ipairs(entries) do
        local command, why, package = entry[1], entry[2], entry[3]
        if vim.fn.executable(command) == 1 then
            h.ok(command .. " found")
        else
            h[level](command .. " not found: " .. why, { "sudo pacman -S --needed " .. package })
        end
    end
end

function M.check()
    h.start "Neovim"

    local version = vim.version()
    if version.major > 0 or version.minor >= 11 then
        h.ok(("Neovim %d.%d.%d, the APIs this config uses exist"):format(version.major, version.minor, version.patch))
    else
        h.error(
            ("Neovim %d.%d.%d is too old, 0.11 or newer is required"):format(
                version.major,
                version.minor,
                version.patch
            )
        )
    end

    h.start "External tools (bootstrap.sh core)"
    report(REQUIRED, "error")

    h.start "External tools (optional features)"
    report(OPTIONAL, "warn")

    h.start "Mason"
    local mason_bin = vim.fn.stdpath "data" .. "/mason/bin"
    if vim.fn.isdirectory(mason_bin) == 1 then
        h.ok(mason_bin .. " exists")
        if vim.env.PATH:find(mason_bin, 1, true) then
            h.ok "Mason bin is on PATH"
        else
            h.warn "Mason bin is not on PATH in this session: LSP servers may not start"
        end
    else
        h.info(mason_bin .. " does not exist yet: open Neovim once with a network connection")
    end
end

return M
