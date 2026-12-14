-- ── FLASH: label a visible match and jump to it ──────────────────
-- Loaded only from its keys: nothing of flash runs at startup.
--
-- Key ownership (checked with `:verbose`):
--   * `s` is a native motion (substitute a character). flash takes it in
--     normal, visual and operator-pending mode, as the author recommends.
--   * `S` on a visual selection belongs to nvim-surround (`<Plug>(nvim-surround-visual)`),
--     so flash's Treesitter selection gets `S` only in normal and operator-pending mode.
--   * `r` and `R` have no other owner in operator-pending mode.
--   * `f`/`F`/`t`/`T` stay native: flash's char mode also takes `;` and `,`,
--     and `;` is already mapped to `:`.
return {
    {
        "folke/flash.nvim",
        keys = {
            {
                "<leader>j",
                mode = { "n", "x", "o" },
                function()
                    require("flash").jump()
                end,
                desc = "Flash: jump to a visible match",
            },
            {
                "s",
                mode = { "n", "x", "o" },
                function()
                    require("flash").jump()
                end,
                desc = "Flash: jump to a visible match",
            },
            {
                "S",
                mode = { "n", "o" },
                function()
                    require("flash").treesitter()
                end,
                desc = "Flash: select a Treesitter node",
            },
            {
                "r",
                mode = "o",
                function()
                    require("flash").remote()
                end,
                desc = "Flash: remote operator",
            },
            {
                "R",
                mode = { "o", "x" },
                function()
                    require("flash").treesitter_search()
                end,
                desc = "Flash: Treesitter search",
            },
            {
                "<C-s>",
                mode = "c",
                function()
                    require("flash").toggle()
                end,
                desc = "Flash: toggle labels on the command line",
            },
        },
        opts = {
            modes = {
                -- `/` and `?` stay native. <C-s> turns the labels on for one
                -- search, so the matches are not covered on every search.
                search = { enabled = false },
                -- The character motions stay native. With char mode on, flash
                -- would take `;` and `,` as well, and `;` is mapped to `:`.
                char = { enabled = false },
            },
            -- Keep the search highlight after the jump: the landing place
            -- stays marked until the next search.
            jump = { nohlsearch = true },
        },
    },
}
