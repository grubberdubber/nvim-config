local M = {}

local parsers = {
    "vim",
    "lua",
    "vimdoc",
    "html",
    "css",
    "javascript",
    "typescript",
    "php",
    "c",
    "cpp",
    "arduino",
    "rust",
    "go",
    "c_sharp",
    "kotlin",
    "java",
    "objc",
    "asm",
    "python",
    "bash",
    "powershell",
    "ruby",
    "perl",
    "r",
    "julia",
    "matlab",
    "nim",
    "sql",
    "scala",
    "dart",
    "terraform",
    "gotmpl",
    "json",
    "yaml",
    "toml",
    "markdown",
    "markdown_inline",
    "dockerfile",
    "graphql",
    "ini",
    "hcl",
    "gitignore",
    "git_config",
    "tsx",
    "vue",
    "svelte",
    "zig",
    "haskell",
    "elixir",
    "heex",
    "swift",
    "xml",
    "diff",
    "regex",
    "csv",
    "hurl",
}

local enabled = {}
for _, lang in ipairs(parsers) do
    enabled[lang] = true
end

local function start(buf)
    if not vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].buftype ~= "" then
        return
    end

    local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
    if not enabled[lang] or vim.treesitter.highlighter.active[buf] then
        return
    end

    -- The parser may still be installing during the first FileType event.
    if not vim.treesitter.get_parser(buf, lang, { error = false }) then
        return
    end
    vim.treesitter.start(buf, lang)
    -- HTML and XML use the smart indentation hooks in autocmds.lua.
    local ft = vim.bo[buf].filetype
    if ft ~= "html" and ft ~= "xml" then
        vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
end

function M.install()
    return require("nvim-treesitter").install(parsers)
end

function M.setup()
    local ts = require "nvim-treesitter"
    local auto_install = vim.env.NVIM_SKIP_TS_INSTALL ~= "1"
    if type(ts.install) ~= "function" then
        if auto_install then
            vim.notify("Tree-sitter is still on master; run :Lazy restore and restart Neovim", vim.log.levels.WARN)
        end
        return
    end

    local site = vim.fn.stdpath "data" .. "/site"
    -- Neovim caches runtime directories; make the parser location exist on first use.
    vim.fn.mkdir(site, "p")
    ts.setup { install_dir = site }

    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("ConfiguredTreesitter", { clear = true }),
        callback = function(event)
            start(event.buf)
        end,
    })

    if auto_install then
        M.install():await(function(err)
            vim.schedule(function()
                if err then
                    vim.notify(tostring(err), vim.log.levels.WARN)
                end
                for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                    start(buf)
                end
            end)
        end)
    end
end

return M
