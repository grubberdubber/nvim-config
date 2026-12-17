local nvchad_lsp = require "nvchad.configs.lspconfig"

local on_attach = nvchad_lsp.on_attach
local on_init = nvchad_lsp.on_init
local capabilities = require("blink.cmp").get_lsp_capabilities(nvchad_lsp.capabilities)

-- Neovim draws a code lens on a virtual line above its row, padded to the
-- column of the lens range. Servers point that range at the symbol name, so
-- the lens floats far to the right of the line. Move the range to the
-- indentation of that line so the lens lines up with the code it belongs to.
local function align_codelens()
    pcall(require, "vim.lsp.codelens")
    local provider = require("vim.lsp._capability").all.codelens
    if not provider or provider._align_indent then
        return
    end
    provider._align_indent = true
    local handler = provider.handler
    function provider:handler(err, result, ctx)
        if not err and type(result) == "table" and ctx.bufnr then
            for _, lens in ipairs(result) do
                local row = lens.range.start.line
                local line = vim.api.nvim_buf_get_lines(ctx.bufnr, row, row + 1, false)[1]
                if line then
                    lens.range.start.character = #(line:match "^%s*" or "")
                end
            end
        end
        return handler(self, err, result, ctx)
    end
end
align_codelens()

-- Code lens is on for every client that advertises it. Inlay hints stay
-- off by default to keep the lines readable; <leader>ui turns them on per
-- buffer when needed.
local function attach_extras(client, bufnr)
    if client:supports_method("textDocument/codeLens", bufnr) then
        -- enable() also refreshes in Neovim 0.12; refresh() is deprecated.
        vim.lsp.codelens.enable(true, { bufnr = bufnr })
    end
end

local function on_attach_extended(client, bufnr)
    on_attach(client, bufnr)
    attach_extras(client, bufnr)
end

-- ╔══════════════════════════════════════════════════════════════╗
-- ║  BASE CONFIG FOR EVERY SERVER                                ║
-- ╚══════════════════════════════════════════════════════════════╝
vim.lsp.config("*", {
    on_attach = on_attach_extended,
    on_init = on_init,
    capabilities = capabilities,
})

-- ╔══════════════════════════════════════════════════════════════╗
-- ║  MASTER LIST — LSP servers                                   ║
-- ╚══════════════════════════════════════════════════════════════╝
local servers = {
    "html",
    "cssls",
    "ts_ls",
    "intelephense",
    "emmet_language_server",
    "clangd",
    "gopls",
    "omnisharp",
    "asm_lsp",
    "kotlin_language_server",
    "pyright",
    "bashls",
    "powershell_es",
    "solargraph",
    "perlnavigator",
    "julials",
    "sqls",
    "taplo",
    "lemminx",
    "dockerls",
    "graphql",
    "metals",
    "lua_ls",
    "luau_lsp",
    "nim_langserver",
    "texlab",
    "marksman",
    "tailwindcss",
    "eslint",
    "svelte",
    -- Newly enabled language servers (installed through Mason).
    "zls",
    "hls",
    "elixirls",
    "sourcekit",
    "vue_ls",
    "yamlls",
    "jsonls",
    "harper_ls",
}

-- ── ts_ls: also attach to Vue SFCs ────────────────────────────
-- vue_ls runs in hybrid mode and forwards TypeScript requests to
-- ts_ls/vtsls. Without this, opening a .vue file logs that no TS client
-- was found and Vue completions/diagnostics stay empty.
vim.lsp.config("ts_ls", {
    filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
})

-- ── Pyright: advanced analysis ────────────────────────────────
vim.lsp.config("pyright", {
    settings = {
        python = {
            analysis = {
                diagnosticMode = "openFilesOnly",
                typeCheckingMode = "basic",
                reportUnknownMemberType = "none",
                reportUnknownArgumentType = "none",
                reportUnknownVariableType = "none",
            },
        },
    },
})

-- ── omnisharp: support standalone .cs files (no .sln/.csproj) ──
vim.lsp.config("omnisharp", {
    root_dir = function(bufnr, on_dir)
        local fname = vim.api.nvim_buf_get_name(bufnr)
        local root = vim.fs.root(fname, { "*.sln", "*.csproj", ".git" })
        on_dir(root or vim.fn.fnamemodify(fname, ":h"))
    end,
    single_file_support = true,
})

-- ── emmet_language_server: extend coverage beyond the default ──
vim.lsp.config("emmet_language_server", {
    filetypes = {
        -- Already provided by nvim-lspconfig defaults:
        "html",
        "css",
        "scss",
        "sass",
        "less",
        "javascriptreact",
        "typescriptreact",
        "vue",
        "svelte",
        "astro",
        "pug",
        "eruby",
        "htmldjango",
        "htmlangular",
        "templ",
        -- Added manually:
        "xml",
        "xsl",
        "stylus",
        "haml",
        "slim",
    },
})

-- ── arduino_language_server: .ino sketches ─────────────────────
-- arduino-cli and clangd must be in PATH. Set vim.g.arduino_fqbn
-- (for example "arduino:avr:uno") before this module loads to pin a board;
-- without it the server keeps its own board selection.
local arduino_cmd = { "arduino-language-server", "-clangd", "clangd" }
if type(vim.g.arduino_fqbn) == "string" and vim.g.arduino_fqbn ~= "" then
    vim.list_extend(arduino_cmd, { "-fqbn", vim.g.arduino_fqbn })
end
vim.lsp.config("arduino_language_server", {
    cmd = arduino_cmd,
    filetypes = { "arduino" },
    root_dir = function(bufnr, on_dir)
        local fname = vim.api.nvim_buf_get_name(bufnr)
        local root = vim.fs.root(fname, { "sketch.yaml", "arduino-cli.yaml", ".git" })
        on_dir(root or vim.fn.fnamemodify(fname, ":h"))
    end,
})
-- Same rule as the other SDK-dependent clients: skip the client instead of
-- reporting a broken one when its toolchain is absent.
if
    vim.fn.executable "arduino-language-server" == 1
    and vim.fn.executable "arduino-cli" == 1
    and vim.fn.executable "clangd" == 1
then
    table.insert(servers, "arduino_language_server")
end

-- ── sqls: multi-engine LSP (MySQL, PostgreSQL, SQLite3, MSSQL, H2, Vertica) ──
vim.lsp.config("sqls", {
    cmd = { "sqls" },
    filetypes = { "sql", "mysql", "plsql" },
    on_attach = function(client, bufnr)
        -- Server-specific on_attach replaces the wildcard one, so compose it
        -- explicitly or SQL buffers lose the shared LSP mappings.
        on_attach_extended(client, bufnr)
        require("sqls").on_attach(client, bufnr) -- enables sqls commands (run query, switch connection)
    end,
    settings = {
        sqls = {
            connections = {
                -- Replace these with real credentials, or keep them as examples
                -- and use sqls.nvim's "Switch Connection" command.
                { driver = "mysql", dataSourceName = "root:root@tcp(127.0.0.1:3306)/dbname" },
                {
                    driver = "postgresql",
                    dataSourceName = "host=127.0.0.1 port=5432 user=postgres password=postgres dbname=dbname sslmode=disable",
                },
                { driver = "sqlite3", dataSourceName = "/path/to/your/file.sqlite3" },
                { driver = "mssql", dataSourceName = "sqlserver://user:password@127.0.0.1:1433?database=dbname" },
            },
        },
    },
})

-- ── Lua: Neovim development ─────────────────────────────────────
vim.lsp.config("lua_ls", {
    settings = {
        Lua = {
            diagnostics = { globals = { "vim" } },
            workspace = { checkThirdParty = false },
            telemetry = { enable = false },
        },
    },
})

-- ── Luau: Roblox scripts with offline API definitions ───────────
-- luau-lsp does not embed Roblox types: definitions and docs are passed on
-- the command line. None security level matches regular game scripts.
local luau_cmd = { "luau-lsp", "lsp" }
local luau_definitions = vim.fn.expand "~/.local/share/luau-lsp/globalTypes.None.d.luau"
local luau_docs = vim.fn.expand "~/.local/share/luau-lsp/en-us.json"
if vim.uv.fs_stat(luau_definitions) then
    table.insert(luau_cmd, "--definitions:@roblox=" .. luau_definitions)
end
if vim.uv.fs_stat(luau_docs) then
    table.insert(luau_cmd, "--docs=" .. luau_docs)
end

vim.lsp.config("luau_lsp", {
    cmd = luau_cmd,
    filetypes = { "luau" },
    root_markers = { "default.project.json", ".luaurc", ".git" },
    settings = {
        ["luau-lsp"] = {
            -- Workspaces without a Rojo sourcemap would otherwise raise a
            -- window error popup on every attach.
            sourcemap = { enabled = false },
        },
    },
})

-- ── texlab: LaTeX LSP (command completion, references, build) ──
vim.lsp.config("texlab", {
    settings = {
        texlab = {
            build = {
                onSave = true,
                forwardSearchAfter = true,
            },
            forwardSearch = {
                executable = "zathura",
                args = { "--synctex-forward", "%l:1:%f", "%p" },
            },
        },
    },
})
-- ── yamlls: schema validation (Kubernetes, Docker Compose, GitHub Actions) ──
vim.lsp.config("yamlls", {
    settings = {
        yaml = {
            schemaStore = { enable = true, url = "https://www.schemastore.org/api/json/catalog.json" },
            schemas = {
                ["https://raw.githubusercontent.com/instrumenta/kubernetes-json-schema/master/v1.29.0-standalone-strict/all.json"] = "/*.k8s.yaml",
                kubernetes = "*.k8s.yaml",
            },
            validate = true,
            format = { enable = true },
        },
    },
})

-- ── jsonls: schema validation through SchemaStore ───────────────
vim.lsp.config("jsonls", {
    settings = {
        json = {
            schemas = require("schemastore").json.schemas(),
            validate = { enable = true },
        },
    },
})

-- ── sourcekit: Swift only (C/C++ stay with clangd) ─────────────
vim.lsp.config("sourcekit", {
    filetypes = { "swift", "objc", "objcpp" },
})

-- ── harper_ls: grammar and spelling for prose only ──────────────
-- Hints, not squiggles in code. The toggle is <leader>uh.
vim.lsp.config("harper_ls", {
    filetypes = { "markdown", "text", "gitcommit" },
    on_attach = function(client, bufnr)
        on_attach_extended(client, bufnr)
        local ns = vim.lsp.diagnostic.get_namespace(client.id)
        vim.diagnostic.config({ virtual_text = false, signs = false }, ns)
    end,
    settings = {
        ["harper-ls"] = {
            diagnosticSeverity = "hint",
            dialect = "American",
            isolateEnglish = true,
            linters = {
                SentenceCapitalization = false,
                LongSentences = false,
            },
            markdown = { IgnoreLinkTitle = true },
            excludePatterns = { "**/node_modules/**", "**/CHANGELOG.md", "**/LICENSE" },
            maxFileLength = 120000,
        },
    },
})

vim.lsp.config("cssls", {
    settings = {
        css = { lint = { unknownAtRules = "ignore" } },
        scss = { lint = { unknownAtRules = "ignore" } },
        less = { lint = { unknownAtRules = "ignore" } },
    },
})

vim.lsp.enable(servers)
