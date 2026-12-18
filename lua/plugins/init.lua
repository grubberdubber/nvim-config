local plugins = {
    -- ── DISABLE nvim-cmp (shipped by NvChad) ────────────────────────
    { "hrsh7th/nvim-cmp", enabled = false },

    -- ── BLINK.CMP — completion engine ────────────────────────────────
    {
        "saghen/blink.cmp",
        version = "1.*",
        dependencies = {
            "rafamadriz/friendly-snippets",
            "moyiz/blink-emoji.nvim",
            {
                "saghen/blink.compat",
                version = "*",
                lazy = true,
                opts = {},
            },
        },
        -- CmdlineEnter is required for command completion in a buffer where
        -- insert mode was never entered (the dashboard, an empty file), e.g.
        -- typing `:Lazy` right after startup.
        event = { "InsertEnter", "CmdlineEnter" },
        opts = require "configs.blink",
        opts_extend = { "sources.default" },
    },

    -- ── AUTOPAIRS (integrated with blink.cmp) ────────────────────────
    {
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        config = function()
            require("nvim-autopairs").setup {
                check_ts = true,
                ts_config = {
                    lua = { "string" },
                    python = { "string" },
                },
                fast_wrap = { map = "<M-e>" },
            }
        end,
    },
    {
        "windwp/nvim-ts-autotag",
        ft = { "html", "xml", "javascript", "typescript", "javascriptreact", "typescriptreact", "php", "vue", "svelte" },
        opts = {},
    },
    -- ── 1. HERRAMIENTAS GIT ────────────────────────────────────────
    {
        "sindrets/diffview.nvim",
        cmd = { "DiffviewOpen", "DiffviewFileHistory" },
        opts = {},
    },

    {
        "mfussenegger/nvim-lint",
        event = { "BufWritePost", "BufReadPost", "InsertLeave" },
        config = function()
            require "configs.lint"
        end,
    },

    {
        "HiPhish/rainbow-delimiters.nvim",
        event = "User FilePost", -- Lazy-load only when a code file is opened
        config = function()
            require("configs.rainbow").setup {
                blacklist = { "html", "xml", "svg", "xhtml", "htmldjango", "blade", "twig" },
            }
        end,
    },

    -- ── TELESCOPE: keyboard navigation and clean previews ────────────
    -- Merged onto NvChad's Telescope config: previews drop listchars, sticky
    -- context, folds and the statuscol gap; Ctrl-h/j/k/l move between the
    -- prompt and the preview; undo stops piping diffs through delta.
    {
        "nvim-telescope/telescope.nvim",
        cmd = "Telescope",
        opts = function(_, opts)
            return require("configs.telescope").extend(opts)
        end,
    },

    -- ── 2. COLOR PICKER PARA CSS ───────────────────────────────────
    {
        "uga-rosa/ccc.nvim",
        cmd = { "CccPick", "CccConvert" },
        keys = {
            { "<leader>cp", "<cmd>CccPick<cr>", desc = "Color: pick a color" },
        },
        config = function()
            require("ccc").setup {
                highlighter = { auto_enable = true, lsp = true },
            }
        end,
    },

    -- ── 3. INDENT BLANKLINE (always-visible │ guides)
    {
        "lukas-reineke/indent-blankline.nvim",
        event = { "BufReadPre", "BufNewFile" },
        main = "ibl",
        config = function()
            -- IblIndentOpaque comes from the theme foreground; IblScopeOpaque
            -- is the fixed opaque scope mark defined in options.lua.
            require("ibl").setup {
                indent = {
                    char = "│",
                    tab_char = "│",
                    highlight = "IblIndentOpaque",
                },
                -- The dashboard is a landing screen: no indent guides there.
                -- Every code buffer keeps the guides enabled.
                exclude = { filetypes = { "dashboard" } },
                scope = {
                    enabled = true,
                    char = "│",
                    show_start = false,
                    show_end = false,
                    highlight = "IblScopeOpaque",
                    include = {
                        node_type = {
                            ["*"] = {
                                -- Python
                                "if_statement",
                                "elif_clause",
                                "else_clause",
                                "for_statement",
                                "while_statement",
                                "with_statement",
                                "try_statement",
                                "except_clause",
                                "match_statement",
                                "function_definition",
                                "class_definition",
                                -- Lua
                                "for_in_statement",
                                "repeat_statement",
                                "function_declaration",
                                "local_function",
                                -- JS/TS
                                "do_statement",
                                "switch_statement",
                                "function_expression",
                                "arrow_function",
                                "class_declaration",
                                "method_definition",
                                "interface_declaration",
                                -- PHP
                                "foreach_statement",
                                "method_declaration",
                                -- C/C++
                                "struct_specifier",
                                "class_specifier",
                                "namespace_definition",
                                "for_range_loop",
                                -- Rust
                                "if_expression",
                                "for_expression",
                                "while_expression",
                                "loop_expression",
                                "match_expression",
                                "function_item",
                                "impl_item",
                                "trait_item",
                                "mod_item",
                                "struct_item",
                                "enum_item",
                                -- Go
                                "expression_switch_statement",
                                "type_switch_statement",
                                "select_statement",
                                "struct_type",
                                -- Kotlin
                                "when_expression",
                                -- Java
                                "enhanced_for_statement",
                                "switch_expression",
                                -- Bash
                                "case_statement",
                                -- Ruby
                                "unless",
                                "until",
                                "case",
                                "method",
                                "class",
                                "module",
                                "do_block",
                                "block",
                                -- Dart
                                "function_signature",
                                "method_signature",
                                -- Swift
                                "guard_statement",
                                "protocol_declaration",
                                -- PowerShell
                                "function_statement",
                                -- Perl
                                "unless_statement",
                                "sub_definition",
                                "package_statement",
                            },
                        },
                    },
                },
            }
        end,
    },

    -- ── 5. MASON Y LSPs ────────────────────────────────────────────
    {
        "williamboman/mason.nvim",
        cmd = { "Mason", "MasonInstall", "MasonUninstall", "MasonUpdate" },
        opts = {},
        config = function(_, opts)
            require("mason").setup(opts)
            local tools = {
                "stylua",
                "black",
                "prettier",
                "shfmt",
                "clang-format",
                "google-java-format",
                "php-cs-fixer",
                "rubyfmt",
                "yamlfmt",
                "swiftformat",
                "fourmolu",
                "csharpier",
                "ktlint",
                "scalafmt",
                "sql-formatter",
                "sqlfluff",
                "js-debug-adapter",
                "java-debug-adapter",
                "java-test",
                "stylelint",
                "markdownlint-cli2",
                "marksman",
                "tailwindcss-language-server",
                "eslint-lsp",
                "svelte-language-server",
                "harper-ls",
                "zls",
                "elixir-ls",
                "vue-language-server",
                "yaml-language-server",
                "json-lsp",
                "ruff",
                "rubocop",
                "hlint",
                "shellcheck",
                "hadolint",
                "yamllint",
                "luau-lsp",
                "selene",
            }
            local ok, mr = pcall(require, "mason-registry")
            if not ok then
                return
            end
            mr.refresh(function()
                for _, tool in ipairs(tools) do
                    local ok_pkg, pkg = pcall(mr.get_package, tool)
                    if ok_pkg and not pkg:is_installed() then
                        pkg:install()
                    end
                end
            end)
        end,
    },

    {
        "williamboman/mason-lspconfig.nvim",
        dependencies = { "williamboman/mason.nvim" },
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            ensure_installed = {
                "lua_ls",
                "html",
                "cssls",
                "ts_ls",
                "pyright",
                "rust_analyzer",
                "bashls",
                "clangd",
                "gopls",
                "intelephense",
                "omnisharp",
                "sqls",
                "kotlin_language_server",
                "solargraph",
                "powershell_es",
                "asm_lsp",
                "nim_langserver",
                "jdtls",
                "texlab",
                "zls",
                "elixirls",
                "vue_ls",
                "yamlls",
                "jsonls",
                "taplo",
                "lemminx",
                "dockerls",
                "graphql",
                "hls",
                "harper_ls",
                "emmet_language_server",
                "arduino_language_server",
                "luau_lsp",
            },
            automatic_installation = false,
            automatic_enable = {
                -- rustaceanvim and flutter-tools own these two clients; Arduino
                -- is enabled in lspconfig only when its CLI is present. The old
                -- emmet_ls package may still exist in Mason after the switch.
                exclude = { "jdtls", "rust_analyzer", "dartls", "arduino_language_server", "emmet_ls" },
            },
        },
    },

    -- ── VISTA PREVIA WEB EN VIVO (LIVE SERVER) ───────────────────────
    {
        "barrett-ruth/live-server.nvim",
        build = "npm install -g live-server",
        cmd = { "LiveServerStart", "LiveServerStop" },
    },

    {
        "neovim/nvim-lspconfig",
        dependencies = {
            "williamboman/mason.nvim",
            "williamboman/mason-lspconfig.nvim",
        },
        event = { "BufReadPre", "BufNewFile" },
        config = function()
            require "configs.lspconfig"
        end,
    },

    {
        "b0o/schemastore.nvim",
        lazy = true,
    },

    -- ── UNIFIED SYNTAX TREE (TREESITTER + TEXTOBJECTS) ─────
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "master",
        build = ":TSUpdate",
        -- Load on the first real buffer; FileType covers unnamed buffers and
        -- dashboard/UI buffers are skipped (they have a non-empty buftype).
        event = { "BufReadPre", "BufNewFile", "FileType" },
        cond = function()
            return vim.bo.buftype == "" and vim.bo.filetype ~= "dashboard"
        end,
        dependencies = {
            "nvim-treesitter/nvim-treesitter-textobjects",
        },
        config = function()
            require("nvim-treesitter.configs").setup {
                ensure_installed = {
                    "vim",
                    "lua",
                    "luau",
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
                },
                highlight = { enable = true },
                indent = { enable = true },
                textobjects = {
                    select = {
                        enable = true,
                        lookahead = true,
                        keymaps = {
                            ["af"] = "@function.outer",
                            ["if"] = "@function.inner",
                            ["ac"] = "@class.outer",
                            ["ic"] = "@class.inner",
                            ["aq"] = "@statement.outer",
                        },
                    },
                },
            }
        end,
    },

    -- ── STICKY CONTEXT (APAGADO POR DEFECTO) ──────────────────────
    -- Pins the current function/class to the top of the window. Loaded only
    -- when `:TSContext` or `<leader>uc` is used, and starts disabled.
    {
        "nvim-treesitter/nvim-treesitter-context",
        cmd = "TSContext",
        opts = {
            enable = false,
            max_lines = 3,
            line_numbers = false,
            separator = "─",
            -- Previews never get sticky context: it eats lines in a small
            -- window and can hide the exact line a picker just matched.
            on_attach = function(bufnr)
                return not vim.b[bufnr].telescope_preview
            end,
        },
        config = function(_, opts)
            require("treesitter-context").setup(opts)

            -- Neutral separator: midpoint between the theme's text and
            -- background colors (a grey that works on light and dark themes).
            local function tint_separator()
                local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
                if not normal.fg or not normal.bg then
                    vim.api.nvim_set_hl(0, "TreesitterContextSeparator", { fg = "#808080" })
                    return
                end
                local function ch(c, s)
                    return math.floor(c / s) % 256
                end
                local r = math.floor((ch(normal.fg, 65536) + ch(normal.bg, 65536)) / 2)
                local g = math.floor((ch(normal.fg, 256) + ch(normal.bg, 256)) / 2)
                local b = math.floor((ch(normal.fg, 1) + ch(normal.bg, 1)) / 2)
                vim.api.nvim_set_hl(0, "TreesitterContextSeparator", { fg = r * 65536 + g * 256 + b })
            end
            tint_separator()
            vim.api.nvim_create_autocmd("ColorScheme", { callback = tint_separator })
        end,
    },

    {
        "stevearc/conform.nvim",
        event = "BufWritePre",
        opts = require "configs.conform",
    },

    {
        "NvChad/nvim-colorizer.lua",
        event = "User FilePost",
        config = function()
            require("colorizer").setup()
        end,
    },

    {
        "ThePrimeagen/harpoon",
        branch = "harpoon2",
        dependencies = { "nvim-lua/plenary.nvim" },
        config = function()
            require("harpoon"):setup()
        end,
    },

    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        -- Fixed delay. which-key 3.17 accepts `delay` and does not inherit
        -- 'timeoutlen', so changing jk's timeout cannot hide the popup.
        opts = {
            preset = "modern",
            delay = 300,
            -- One label per <leader> prefix, so the popup names the theme of
            -- the group instead of listing loose keys.
            spec = {
                { "<leader>a", group = "AI" },
                { "<leader>c", group = "Code" },
                { "<leader>d", group = "Debug" },
                { "<leader>D", group = "Database" },
                { "<leader>f", group = "Find" },
                { "<leader>g", group = "Git" },
                { "<leader>h", group = "Harpoon" },
                { "<leader>H", group = "Hurl" },
                { "<leader>l", group = "LaTeX" },
                { "<leader>m", group = "Multi-cursor" },
                { "<leader>n", group = "Notes" },
                { "<leader>P", group = "Sessions" },
                { "<leader>r", group = "REPL and refactor" },
                { "<leader>s", group = "Search and symbols" },
                { "<leader>t", group = "Trouble" },
                { "<leader>u", group = "UI" },
                { "<leader>w", group = "Windows and terminals" },
                { "<leader>x", group = "Diagnostics" },
            },
        },
    },

    {
        "lewis6991/gitsigns.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            current_line_blame = true,
            current_line_blame_opts = { delay = 500 },
            signs = {
                add = { text = "▎" },
                change = { text = "▎" },
                delete = { text = "▁" },
                topdelete = { text = "▔" },
                changedelete = { text = "▎" },
                untracked = { text = "▎" },
            },
            on_attach = function(bufnr)
                local gs = package.loaded.gitsigns
                local function bmap(mode, l, r, desc)
                    vim.keymap.set(mode, l, r, { buffer = bufnr, desc = desc })
                end

                bmap("n", "]c", function()
                    if vim.wo.diff then
                        return "]c"
                    end
                    vim.schedule(function()
                        gs.next_hunk()
                    end)
                    return "<Ignore>"
                end, "Git: next hunk")

                bmap("n", "[c", function()
                    if vim.wo.diff then
                        return "[c"
                    end
                    vim.schedule(function()
                        gs.prev_hunk()
                    end)
                    return "<Ignore>"
                end, "Git: previous hunk")

                bmap("n", "<leader>ph", gs.preview_hunk, "Git: Preview hunk")
                bmap("n", "<leader>gs", gs.stage_hunk, "Git: Stage hunk")
                bmap("n", "<leader>gr", gs.reset_hunk, "Git: Reset hunk")
            end,
        },
    },

    {
        "numToStr/Comment.nvim",
        event = { "BufReadPre", "BufNewFile" },
        dependencies = {
            { "JoosepAlviste/nvim-ts-context-commentstring", opts = { enable_autocmd = false } },
        },
        opts = function()
            -- The context-aware commentstring is computed per cursor position,
            -- so JSX/TSX inside HTML and similar nested languages comment well.
            return {
                pre_hook = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook(),
            }
        end,
    },

    {
        "michaelb/sniprun",
        branch = "master",
        build = "sh ./install.sh",
        cmd = { "SnipRun", "SnipReset" },
        config = function()
            require("sniprun").setup { display = { "VirtualTextOk", "Terminal" }, live_display = { "VirtualTextOk" } }
        end,
    },

    {
        "hkupty/iron.nvim",
        cmd = { "IronRepl", "IronFocus", "IronSend" },
        config = function()
            require("iron.core").setup {
                config = {
                    scratch_repl = true,
                    repl_definition = {
                        sh = { command = { "bash" } },
                        python = { command = { "python3" } },
                        lua = { command = { "lua" } },
                        node = { command = { "node" } },
                    },
                    repl_open_cmd = "vsplit",
                },
            }
        end,
    },

    {
        "tpope/vim-dadbod",
        dependencies = { "kristijanhusak/vim-dadbod-ui", "kristijanhusak/vim-dadbod-completion" },
        cmd = { "DBUI", "DBUIToggle", "DBUIAddConnection" },
        init = function()
            vim.g.db_ui_save_location = vim.fn.stdpath "config" .. "/db_ui"
        end,
    },

    {
        "folke/trouble.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        cmd = "Trouble",
        opts = {
            focus = true,
            auto_preview = true,
            auto_refresh = true,
            auto_close = false,
            win = { position = "bottom", size = 16 },
            modes = {
                diagnostics = { win = { position = "bottom", size = 16 } },
                symbols = { win = { position = "right", size = 40 } },
                lsp = { win = { position = "right", size = 44 } },
            },
        },
    },

    -- ── SURROUND (add/change/delete quotes, tags, parentheses) ──
    {
        "kylechui/nvim-surround",
        event = { "BufReadPost", "BufNewFile" },
        opts = {},
    },

    -- ── ILLUMINATE (highlight other occurrences of the symbol) ──
    {
        "RRethy/vim-illuminate",
        event = { "BufReadPost", "BufNewFile" },
        config = function()
            require("illuminate").configure {
                delay = 150,
                filetypes_denylist = { "NvimTree", "TelescopePrompt", "alpha" },
            }
        end,
    },

    -- ── UFO (real folding through Treesitter/LSP) ──────────────────
    {
        "kevinhwang91/nvim-ufo",
        dependencies = { "kevinhwang91/promise-async" },
        event = { "BufReadPost", "BufNewFile" },
        opts = {
            provider_selector = function()
                return { "treesitter", "indent" }
            end,
        },
        init = function()
            vim.o.foldcolumn = "1"
            vim.o.foldlevel = 99
            vim.o.foldlevelstart = 99
            vim.o.foldenable = true
        end,
    },

    -- ── REFACTORING (extract variable/function with real scope) ──────
    -- The keys live here, next to the plugin, so lazy.nvim loads it on the
    -- first press and which-key shows a label before that.
    {
        "ThePrimeagen/refactoring.nvim",
        dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
        cmd = { "Refactor" },
        keys = {
            {
                "<leader>rv",
                mode = "v",
                function()
                    require("refactoring").refactor "Extract Variable"
                end,
                desc = "Refactor: extract variable",
            },
            {
                "<leader>rF",
                mode = "v",
                function()
                    require("refactoring").refactor "Extract Function"
                end,
                desc = "Refactor: extract function",
            },
            {
                "<leader>ri",
                mode = "v",
                function()
                    require("refactoring").refactor "Inline Variable"
                end,
                desc = "Refactor: inline variable",
            },
        },
        opts = {},
    },

    -- ── MULTI-CURSOR ────────────────────────────────────────────────
    {
        "jake-stewart/multicursor.nvim",
        branch = "1.0",
        event = { "BufReadPost", "BufNewFile" },
    },

    -- ── MODO ZEN (foco, oculta UI) ──────────────────────────────────
    {
        "folke/zen-mode.nvim",
        cmd = "ZenMode",
        opts = {
            window = { width = 0.85 },
            on_open = function(win)
                -- ZenMode opens a brand-new floating window that inherits the
                -- default local 'fillchars' (+ / - and the fold line) instead
                -- of the statuscol triangles. Copy the GLOBAL value, because
                -- vim.o would read the float's own local value.
                local fillchars = vim.api.nvim_get_option_value("fillchars", { scope = "global" })
                vim.api.nvim_set_option_value("fillchars", fillchars, { win = win })
            end,
        },
    },
    {
        "folke/twilight.nvim",
        cmd = "Twilight",
        opts = {},
    },

    -- ── LATEX (VimTeX + continuous compilation + Zathura) ────────────
    {
        "lervag/vimtex",
        ft = "tex",
        init = function()
            vim.g.vimtex_view_method = "zathura"
            vim.g.vimtex_compiler_method = "latexmk"
            vim.g.vimtex_compiler_latexmk = {
                continuous = 1,
                options = {
                    "-shell-escape",
                    "-verbose",
                    "-file-line-error",
                    "-synctex=1",
                    "-interaction=nonstopmode",
                },
            }
            vim.g.vimtex_quickfix_mode = 0 -- Do not open quickfix for every minor warning
            vim.g.vimtex_syntax_conceal = {
                accents = true,
                ligatures = true,
                cites = true,
                fancy = true,
                spacing = true,
                greek = true,
                math_bounds = true,
                math_delimiters = true,
                math_fracs = true,
                math_super_sub = true,
                math_symbols = true,
                sections = false,
                styles = true,
            }
        end,
    },

    {
        "kdheepak/lazygit.nvim",
        cmd = { "LazyGit", "LazyGitConfig", "LazyGitCurrentFile", "LazyGitFilter", "LazyGitFilterCurrentFile" },
        dependencies = { "nvim-lua/plenary.nvim" },
    },

    -- ── BUFFER-LIKE NAVIGATION (OIL) ───────────────────────────────
    {
        "stevearc/oil.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        cmd = "Oil",
        config = function()
            require("oil").setup {
                columns = { "icon" },
                view_options = {
                    show_hidden = true,
                },
            }
        end,
    },

    -- ── 9. PRODUCTIVIDAD Y UI (NUEVOS) ─────────────────────────────
    {
        "folke/persistence.nvim",
        event = "BufReadPre",
        opts = {},
    },

    {
        "nvim-telescope/telescope-fzf-native.nvim",
        build = "make",
        event = "VeryLazy",
        config = function()
            require("telescope").load_extension "fzf"
        end,
    },

    {
        "debugloop/telescope-undo.nvim",
        dependencies = { "nvim-telescope/telescope.nvim" },
        keys = {
            {
                "<leader>su",
                function()
                    require("telescope").load_extension "undo"
                    vim.cmd "Telescope undo"
                end,
                desc = "Undo: browse history",
            },
        },
    },
    -- ── JAVA DEBUG (custom setup, unlike the rest) ──────────────────
    {
        "mfussenegger/nvim-jdtls",
        ft = "java",
    },

    -- ── IMPROVED PYTHON DEBUG (venv-aware, pytest debugging) ────────
    {
        "mfussenegger/nvim-dap-python",
        ft = "python",
        dependencies = { "mfussenegger/nvim-dap" },
    },

    -- ── INLINE VARIABLE VALUES WHILE DEBUGGING (all languages) ──────
    {
        "theHamsta/nvim-dap-virtual-text",
        dependencies = { "mfussenegger/nvim-dap", "nvim-treesitter/nvim-treesitter" },
        opts = {
            commented = true, -- Show values as end-of-line comments
        },
    },
    -- ── 6. DAP DEBUGGER ────────────────────────────────────────────
    {
        "mfussenegger/nvim-dap",
        dependencies = {
            "williamboman/mason.nvim",
            "rcarriga/nvim-dap-ui",
            "nvim-neotest/nvim-nio",
            "jay-babu/mason-nvim-dap.nvim",
        },
        config = function()
            require("mason-nvim-dap").setup {
                ensure_installed = { "debugpy", "delve", "codelldb", "netcoredbg", "bash-debug-adapter" },
                automatic_installation = true,
            }
            require "configs.dap"
        end,
    },
    {
        "nanotee/sqls.nvim",
        ft = { "sql", "mysql", "plsql" },
    },
    -- ── TODO/FIXME/BUG COMMENTS (integrated with Trouble) ────────────
    {
        "folke/todo-comments.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        event = { "BufReadPost", "BufNewFile" },
        opts = {
            signs = true,
            keywords = {
                FIX = { icon = " ", color = "error", alt = { "FIXME", "BUG", "FIXIT", "ISSUE" } },
                TODO = { icon = " ", color = "info" },
                HACK = { icon = " ", color = "warning" },
                WARN = { icon = " ", color = "warning", alt = { "WARNING", "XXX" } },
                PERF = { icon = " ", color = "default", alt = { "OPTIM", "PERFORMANCE", "OPTIMIZE" } },
                NOTE = { icon = " ", color = "hint", alt = { "INFO" } },
            },
        },
    },

    -- ── QUICK PROJECT NOTE (floating window) ──────────────────
    {
        "backdround/global-note.nvim",
        cmd = { "GlobalNote", "ProjectNote" },
        opts = {
            filename = "global.md",
            directory = vim.fn.stdpath "data" .. "/global-note/",
            title = "Global notes",
            window_config = function()
                local h = vim.api.nvim_list_uis()[1].height
                local w = vim.api.nvim_list_uis()[1].width
                return {
                    relative = "editor",
                    border = "rounded",
                    title = "Notes",
                    title_pos = "center",
                    width = math.floor(0.7 * w),
                    height = math.floor(0.75 * h),
                    row = math.floor(0.1 * h),
                    col = math.floor(0.15 * w),
                }
            end,
            autosave = true,
            additional_presets = {
                project = {
                    filename = function()
                        local git_root = vim.fs.root(vim.fn.expand "%:p:h", { ".git" })
                        local name = git_root and vim.fn.fnamemodify(git_root, ":t") or "sin-proyecto"
                        return name .. ".md"
                    end,
                    directory = vim.fn.stdpath "data" .. "/global-note/projects/",
                    title = "Project notes",
                    command_name = "ProjectNote",
                },
            },
        },
    },

    -- ── CUSTOM LEFT COLUMN: breakpoints > git > line number > fold ──
    {
        "luukvbaal/statuscol.nvim",
        event = { "BufReadPost", "BufNewFile" },
        config = function()
            local builtin = require "statuscol.builtin"

            -- statuscol's lnumfunc returns plain text, so Neovim does not know
            -- which row is the cursor line. Prefix only that row with
            -- CursorLineNr: the number stays white in normal, insert, visual
            -- and every other mode.
            local function lnum(args)
                local text = builtin.lnumfunc(args)
                -- relnum is 0 for every line when relativenumber is off
                -- (insert mode), so compare against the window's real cursor.
                local is_current = args.rnu and args.relnum == 0
                    or not args.rnu and args.lnum == vim.api.nvim_win_get_cursor(args.win)[1]
                if is_current then
                    return "%#CursorLineNr#" .. text
                end
                return text
            end

            -- Closed folds are the only lines with a glyph: the open fold
            -- line and the normal lines keep the fold column blank, so the
            -- gutter does not repeat a triangle on every foldable line.
            vim.opt.fillchars:append {
                foldopen = " ",
                foldclose = "▶", -- closed fold (collapsed): solid triangle
                foldsep = " ",
            }
            -- Draw the fold column only where a closed fold exists. Returning
            -- an empty string everywhere else removes the blank cells that
            -- used to sit between the line number and the code.
            local function fold(args)
                if vim.fn.foldclosed(args.lnum) == -1 then
                    return ""
                end
                return builtin.foldfunc(args) .. " "
            end
            require("statuscol").setup {
                relculright = true,
                segments = {
                    -- 1. Breakpoints (DAP) — extremo izquierdo
                    {
                        sign = { name = { "Dap" }, maxwidth = 1, colwidth = 1, auto = true },
                        click = "v:lua.ScSa",
                    },
                    -- 2. Git signs — filter by NAMESPACE, not by name
                    -- (modern gitsigns uses extmarks, not the classic :sign define)
                    {
                        sign = {
                            namespace = { "gitsigns" },
                            name = { "gitsigns" },
                            maxwidth = 2,
                            colwidth = 2,
                            auto = true,
                        },
                        click = "v:lua.ScSa",
                    },
                    -- 3. Hybrid numbering (absolute at the cursor, relative elsewhere)
                    { text = { lnum, " " }, click = "v:lua.ScLa" },
                    -- 4. Fold column: closed-fold triangle only, with one
                    -- blank cell before the code so the glyph is not glued
                    -- to the text.
                    { text = { fold }, click = "v:lua.ScFa" },
                },
            }
        end,
    },
    -- ── 10. SQL STAFF & NAVEGADOR DE ESTRUCTURAS ───────────────────
    {
        "stevearc/aerial.nvim",
        -- The outline is opt-in: load on :Aerial* or on the lazy require from
        -- <leader>o, instead of paying for it on every startup.
        cmd = {
            "AerialToggle",
            "AerialOpen",
            "AerialClose",
            "AerialPrev",
            "AerialNext",
            "AerialNavToggle",
            "AerialInfo",
        },
        dependencies = {
            "nvim-treesitter/nvim-treesitter",
            "nvim-tree/nvim-web-devicons",
        },
        config = function()
            require("aerial").setup {
                backends = { "treesitter", "lsp", "markdown", "man" },
                layout = { default_direction = "prefer_right", min_width = 28 },
                show_guides = false,
                filter_kind = false,
            }
        end,
    },
}

return plugins
