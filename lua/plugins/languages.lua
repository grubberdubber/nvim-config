return {
    -- ── RUST: rust-analyzer with the rustaceanvim UI ─────────────────
    -- rustaceanvim owns the rust-analyzer client, so rust_analyzer is
    -- deliberately not in configs/lspconfig.lua (that would start twice).
    {
        "mrcjkb/rustaceanvim",
        ft = "rust",
    },

    -- Cargo.toml completion, version updates and crate documentation.
    {
        "saecki/crates.nvim",
        ft = "toml",
        dependencies = { "nvim-lua/plenary.nvim" },
        opts = {},
    },

    -- Flutter/Dart. Requires the Flutter SDK in PATH; without it the plugin
    -- stays disabled instead of failing on every .dart file.
    {
        "nvim-flutter/flutter-tools.nvim",
        ft = "dart",
        dependencies = { "nvim-lua/plenary.nvim" },
        opts = {},
        config = function(_, opts)
            if vim.fn.executable "flutter" == 1 then
                require("flutter-tools").setup(opts)
            end
        end,
    },

    -- ── EMBEDDED / ELECTRONICS: PlatformIO (Arduino, ESP32, STM32) ──
    -- Builds, uploads and the serial monitor for PlatformIO projects. The
    -- official arduino-language-server handles plain .ino sketches through
    -- configs/lspconfig.lua; this plugin adds the project workflow.
    {
        "anurag3301/nvim-platformio.lua",
        -- PlatformIO is a separate CLI; without it the commands would only
        -- fail with "Platformio not found". bootstrap.sh installs it via pipx.
        enabled = function()
            return vim.fn.executable "pio" == 1
        end,
        cmd = {
            "Pioinit",
            "PioLSP",
            "Piorun",
            "Piocmdh",
            "Piocmdf",
            "Piolib",
            "Piomon",
            "Piolsserial",
            "Piodebug",
            "PioTermList",
        },
        dependencies = {
            { "akinsho/toggleterm.nvim", opts = {} },
            "nvim-lua/plenary.nvim",
            "nvim-telescope/telescope.nvim",
        },
        config = function()
            vim.g.pioConfig = {
                lsp = "clangd",
                clangd_source = "compiledb",
                picker_backend = "telescope",
            }
            require("platformio").setup(vim.g.pioConfig)
        end,
    },
}
