-- ── TELESCOPE: KEYBOARD NAVIGATION AND READ-ONLY PREVIEWS ────────
-- Previews are temporary read-only views. They must not inherit the editor
-- noise (listchars, sticky context, folds, statuscol gap) or steal the cursor
-- shape. This module also wires the panel navigation keys (Ctrl-h/j/k/l) and
-- the undo extension without loading Telescope at startup.
local M = {}

local diff_code_ns = vim.api.nvim_create_namespace "TelescopeDiffCode"

local function find_window_for_buf(buf)
    local floating, fallback
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
            if vim.api.nvim_win_get_config(win).relative ~= "" then
                floating = win
            else
                fallback = win
            end
        end
    end
    return floating or fallback
end

local function current_picker_title()
    local ok, state = pcall(require, "telescope.state")
    if not ok then
        return ""
    end
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].filetype == "TelescopePrompt" then
            local status = state.get_status(buf)
            return (status.picker and status.picker.prompt_title) or ""
        end
    end
    return ""
end

local function is_diff_preview(buf, title)
    local ft = vim.bo[buf].filetype
    if ft == "diff" or ft == "git" or ft == "gitcommit" then
        return true
    end
    local lower = title:lower()
    if lower:find("git", 1, true) or lower:find("commit", 1, true) or lower:find("undo", 1, true) then
        return true
    end
    local first = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""
    return first:match "^diff %-%-" ~= nil or first:match "^@@ " ~= nil or first:match "^commit " ~= nil
end

local function filetype_from_path(path)
    if not path or path == "" or path == "/dev/null" then
        return nil
    end
    path = path:gsub("^[ab]/", "")
    return vim.filetype.match { filename = path }
end

--- Highlight the code lines of a unified diff with the real filetype's
--- Treesitter query. Telescope's diff previewer only colors the +/- markers
--- and hunk headers; the code itself stays white without this pass.
---@param buf integer
local function highlight_diff_code(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    if #lines == 0 or #lines > 8000 then
        return
    end

    local function path_from_header(line)
        return line:match "^%+%+%+ [ab]/(.+)$"
            or line:match "^%+%+%+ (.+)$"
            or line:match "^%-%-%- [ab]/(.+)$"
            or line:match "^%-%-%- (.+)$"
            or line:match "^diff %-%-%git a/%S+ b/(.+)$"
    end

    local default_ft
    for _, line in ipairs(lines) do
        local ft = filetype_from_path(path_from_header(line))
        if ft then
            default_ft = ft
            break
        end
    end
    if not default_ft then
        local first = lines[1] or ""
        if first:match "^/" or first:match "%.[%w_]+$" then
            default_ft = filetype_from_path(first)
        end
    end
    if not default_ft then
        local cur = vim.api.nvim_get_current_buf()
        local ft = vim.bo[cur].filetype
        if ft ~= "" and not ft:match "^Telescope" then
            default_ft = ft
        end
    end
    if not default_ft then
        return
    end

    local line_lang = {}
    local current_ft = default_ft
    local in_diff = false
    local header_patterns = {
        "^diff %-%-",
        "^index ",
        "^@@",
        "^%-%-%- ",
        "^%+%+%+ ",
        "^\\ No newline",
        "^new file",
        "^deleted file",
        "^similarity ",
        "^rename ",
        "^old mode ",
        "^new mode ",
    }
    for i, line in ipairs(lines) do
        local ft = filetype_from_path(path_from_header(line))
        if ft then
            current_ft = ft
        end
        if line:match "^diff %-%-" or line:match "^@@" or line:match "^%-%-%- " or line:match "^%+%+%+ " then
            in_diff = true
        end
        local is_header = false
        for _, pattern in ipairs(header_patterns) do
            if line:match(pattern) then
                is_header = true
                break
            end
        end
        local prefix = line:sub(1, 1)
        if in_diff and not is_header and (prefix == "+" or prefix == "-" or prefix == " ") then
            line_lang[i] = current_ft
        end
    end

    local langs = {}
    for _, lang in pairs(line_lang) do
        langs[lang] = true
    end

    for lang in pairs(langs) do
        local text_lines = {}
        for i, line in ipairs(lines) do
            text_lines[i] = line_lang[i] == lang and line:sub(2) or ""
        end
        local text = table.concat(text_lines, "\n")
        local parser_ok, parser = pcall(vim.treesitter.get_string_parser, text, lang)
        if not parser_ok or not parser then
            goto continue
        end

        local parsed = parser:parse()
        local root = parsed and parsed[1] and parsed[1]:root()
        if not root then
            goto continue
        end
        local ok_q, query = pcall(vim.treesitter.query.get, lang, "highlights")
        if not ok_q or not query then
            goto continue
        end

        local ok_iter, iter = pcall(query.iter_captures, query, root, text, 0, -1)
        if not ok_iter or not iter then
            goto continue
        end
        local function mark_node(node, hl_group, priority)
            local sr, sc, er, ec = node:range()
            for row = sr, math.min(er, #lines - 1) do
                local diff_row = row + 1
                if line_lang[diff_row] == lang then
                    local line_len = #lines[diff_row]
                    local start_col = (row == sr and sc or 0) + 1
                    local end_col = (row == er and ec or #text_lines[diff_row]) + 1
                    if end_col > start_col and start_col < line_len then
                        end_col = math.min(end_col, line_len)
                        pcall(vim.api.nvim_buf_set_extmark, buf, diff_code_ns, row, start_col, {
                            end_row = row,
                            end_col = end_col,
                            hl_group = hl_group,
                            priority = priority,
                        })
                    end
                end
            end
        end

        for id, node in iter do
            local capture = query.captures[id]
            mark_node(node, "@" .. capture .. "." .. lang, 150)
        end

        -- Rainbow delimiters on the same parsed code: walk its match tree so
        -- nesting levels match the colors used in normal buffers.
        local ok_plugin, _ = pcall(require, "rainbow-delimiters")
        local ok_lib, rb_lib = pcall(require, "rainbow-delimiters.lib")
        local ok_mt, rb_mt = pcall(require, "rainbow-delimiters.match-tree")
        local ok_st, rb_stack = pcall(require, "rainbow-delimiters.stack")
        local rb_query = ok_plugin and vim.treesitter.query.get(lang, "rainbow-delimiters") or nil
        if ok_lib and ok_mt and ok_st and rb_query then
            pcall(function()
                local match_trees = rb_stack.new()
                for _, match in rb_query:iter_matches(root, text, 0, -1) do
                    local this = rb_mt.assemble(rb_query, match)
                    while match_trees:size() > 0 do
                        local other = match_trees:pop()
                        if this < other then
                            this(other)
                        else
                            match_trees:push(other)
                            break
                        end
                    end
                    match_trees:push(this)
                end
                local function walk(tree, level)
                    local hl_group = rb_lib.hlgroup_at(level)
                    for delimiter in tree.match.delimiters:items() do
                        mark_node(delimiter, hl_group, 160)
                    end
                    for child in tree.children:items() do
                        walk(child, level + 1)
                    end
                end
                for _, tree in match_trees:iter() do
                    walk(tree, 1)
                end
            end)
        end
        ::continue::
    end
end

--- Configure the window that displays a Telescope preview buffer.
---@param buf integer
---@param data? table
function M.configure_preview(buf, data)
    if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype == "terminal" then
        return
    end

    local title = current_picker_title()
    local diff = is_diff_preview(buf, title)

    pcall(vim.api.nvim_buf_clear_namespace, buf, diff_code_ns, 0, -1)

    -- Sticky context (treesitter-context) reads this flag through its
    -- on_attach hook and stays out of every Telescope preview.
    vim.b[buf].telescope_preview = true

    -- Give the preview the real filetype so Treesitter highlighting and the
    -- rainbow-delimiters plugin can attach to it like to any other buffer.
    if not diff and vim.bo[buf].filetype == "" then
        local ft = data and data.filetype or ""
        if ft == "" then
            local name = vim.api.nvim_buf_get_name(buf)
            if name ~= "" then
                ft = vim.filetype.match { filename = name } or ""
            end
        end
        if ft ~= "" then
            vim.bo[buf].filetype = ft
        end
    end

    local win = find_window_for_buf(buf)
    if win then
        local wo = vim.wo[win]
        wo.number = not diff
        wo.relativenumber = false
        -- Compact number column: the default width leaves a wide gap between
        -- the line number and the code in a narrow preview.
        wo.numberwidth = 1
        wo.signcolumn = "no"
        wo.foldcolumn = "0"
        wo.statuscolumn = ""
        wo.foldenable = false
        wo.foldlevel = 99
        wo.winbar = ""
        wo.list = diff
        if diff then
            -- Trailing spaces and tabs matter in a diff, nowhere else.
            wo.listchars = "tab:··,trail:·,nbsp:␣"
        end
    end

    if diff then
        pcall(highlight_diff_code, buf)
    end

    if not diff and vim.bo[buf].filetype ~= "" then
        local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
        if lang and vim.treesitter.language.add(lang) then
            -- The previewer may still be filling the buffer asynchronously;
            -- start the parser now so rainbow-delimiters has a tree to walk.
            pcall(vim.treesitter.start, buf, lang)
            local ok_p, parser = pcall(vim.treesitter.get_parser, buf, lang)
            if ok_p and parser then
                pcall(parser.parse, parser)
            end
        end
        local ok, rainbow = pcall(require, "rainbow-delimiters")
        if ok then
            pcall(rainbow.enable, buf)
        end
    end
end

--- Focus the preview window from the prompt, and return with <C-h>.
local function focus_preview(prompt_bufnr)
    local action_state = require "telescope.actions.state"
    local picker = action_state.get_current_picker(prompt_bufnr)
    local win = picker and picker.preview_win
    local prompt_win = picker and picker.prompt_win
    local prompt_buf = prompt_bufnr
    if not win or not vim.api.nvim_win_is_valid(win) then
        return
    end
    if not prompt_win or not vim.api.nvim_win_is_valid(prompt_win) then
        return
    end

    -- Telescope closes the whole picker when its prompt buffer loses focus
    -- (BufLeave autocmd). Replace that autocmd with one that allows moving
    -- between the prompt, results and preview windows, but still closes the
    -- picker when focus goes anywhere else or the preview window disappears.
    local state = require "telescope.state"

    local function get_picker()
        if not vim.api.nvim_buf_is_valid(prompt_buf) then
            return nil
        end
        local status = state.get_status(prompt_buf)
        local p = status and status.picker
        if not p or not p.prompt_win or not vim.api.nvim_win_is_valid(p.prompt_win) then
            return nil
        end
        return p
    end

    local function close_picker()
        if not get_picker() then
            return
        end
        pcall(function()
            require("telescope.pickers").on_close_prompt(prompt_buf)
        end)
    end

    pcall(vim.api.nvim_clear_autocmds, {
        group = "PickerInsert",
        event = "BufLeave",
        buffer = prompt_buf,
    })

    if not vim.b[prompt_buf].telescope_focus_cleanup then
        vim.b[prompt_buf].telescope_focus_cleanup = true
        local group = vim.api.nvim_create_augroup("TelescopeFocusCleanup", { clear = false })
        vim.api.nvim_create_autocmd("BufLeave", {
            group = group,
            buffer = prompt_buf,
            callback = function()
                vim.schedule(function()
                    local p = get_picker()
                    if not p then
                        return
                    end
                    local cur_win = vim.api.nvim_get_current_win()
                    if cur_win == p.prompt_win or cur_win == p.results_win or cur_win == p.preview_win then
                        return
                    end
                    close_picker()
                end)
            end,
            desc = "Telescope: close picker when focus leaves its windows",
        })
        vim.api.nvim_create_autocmd("WinClosed", {
            group = group,
            pattern = tostring(win),
            once = true,
            callback = function()
                vim.schedule(function()
                    local p = get_picker()
                    if not p then
                        return
                    end
                    if p.preview_win and vim.api.nvim_win_is_valid(p.preview_win) then
                        return
                    end
                    close_picker()
                end)
            end,
            desc = "Telescope: close picker when its preview window closes",
        })
    end

    local function back()
        if vim.api.nvim_win_is_valid(prompt_win) and vim.api.nvim_buf_is_valid(prompt_buf) then
            vim.api.nvim_set_current_win(prompt_win)
            vim.cmd "startinsert!"
        end
    end

    local buf = vim.api.nvim_win_get_buf(win)

    -- Clicking outside while the preview is focused must close the picker too;
    -- the prompt's BufLeave autocmd does not fire in that case.
    if not vim.b[buf].telescope_preview_cleanup then
        vim.b[buf].telescope_preview_cleanup = true
        local group = vim.api.nvim_create_augroup("TelescopeFocusCleanup", { clear = false })
        vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave" }, {
            group = group,
            buffer = buf,
            callback = function()
                vim.schedule(function()
                    local p = get_picker()
                    if not p then
                        return
                    end
                    local cur_win = vim.api.nvim_get_current_win()
                    if cur_win == p.prompt_win or cur_win == p.results_win or cur_win == p.preview_win then
                        return
                    end
                    close_picker()
                end)
            end,
            desc = "Telescope: close picker when focus leaves the preview window",
        })
    end

    local function scroll(key)
        return function()
            vim.cmd("normal! " .. vim.v.count1 .. key)
        end
    end

    vim.keymap.set("n", "<C-h>", back, { buffer = buf, silent = true, desc = "Telescope: back to prompt" })
    vim.keymap.set("n", "<Esc>", back, { buffer = buf, silent = true, desc = "Telescope: back to prompt" })
    vim.keymap.set("n", "<C-q>", close_picker, { buffer = buf, silent = true, desc = "Telescope: close picker" })
    vim.keymap.set("n", "<C-j>", scroll "j", { buffer = buf, silent = true, desc = "Telescope: scroll preview down" })
    vim.keymap.set("n", "<C-k>", scroll "k", { buffer = buf, silent = true, desc = "Telescope: scroll preview up" })
    vim.keymap.set("n", "j", scroll "j", { buffer = buf, silent = true, desc = "Telescope: scroll preview down" })
    vim.keymap.set("n", "k", scroll "k", { buffer = buf, silent = true, desc = "Telescope: scroll preview up" })

    vim.cmd "stopinsert"
    vim.api.nvim_set_current_win(win)
end

--- Merge the config into NvChad's Telescope defaults (called by lazy.nvim).
function M.extend(opts)
    opts = opts or {}
    opts.defaults = opts.defaults or {}
    local d = opts.defaults
    local actions = require "telescope.actions"

    -- A clear block marker on the selected result: Telescope moves the list
    -- selection with j/k, but the terminal cursor stays in the prompt. This
    -- is the visible "block cursor" on the selected row.
    d.selection_caret = "█"
    d.entry_prefix = d.entry_prefix or " "

    d.mappings = d.mappings or {}
    d.mappings.i = d.mappings.i or {}
    d.mappings.n = d.mappings.n or {}
    for _, mode in ipairs { "i", "n" } do
        d.mappings[mode]["<C-j>"] = actions.move_selection_next
        d.mappings[mode]["<C-k>"] = actions.move_selection_previous
        d.mappings[mode]["<C-l>"] = focus_preview
    end

    -- telescope-undo defaults to piping the diff through `delta`, which
    -- breaks the preview when delta changes its output mid-navigation. Use
    -- the built-in diff previewer instead; it is fast and stable.
    opts.extensions = opts.extensions or {}
    opts.extensions.undo = vim.tbl_deep_extend("force", {
        use_delta = false,
        vim_diff_opts = { ctxlen = 3 },
    }, opts.extensions.undo or {})

    return opts
end

--- Same entry maker as Telescope's gen_from_buffer_lines, but without the
--- vertical bar between the line number and the code. The number column is
--- right-aligned to the buffer's digit count so it stays compact.
local function buffer_lines_entry_maker(opts, width)
    local entry_display = require "telescope.pickers.entry_display"
    local make_entry = require "telescope.make_entry"
    local displayer = entry_display.create {
        separator = " ",
        items = {
            { width = width, right_justify = true },
            { remaining = true },
        },
    }

    local make_display = function(entry)
        return displayer {
            { entry.lnum, opts.lnum_highlight_group or "TelescopeResultsSpecialComment" },
            {
                entry.text,
                function()
                    if not opts.line_highlights then
                        return {}
                    end

                    local line_hl = opts.line_highlights[entry.lnum] or {}
                    local result = {}
                    for col, hl in pairs(line_hl) do
                        table.insert(result, { { col, col + 1 }, hl })
                    end
                    return result
                end,
            },
        }
    end

    return function(entry)
        if opts.skip_empty_lines and string.match(entry.text, "^$") then
            return
        end

        return make_entry.set_default_entry_mt({
            ordinal = entry.text,
            display = make_display,
            filename = entry.filename,
            lnum = entry.lnum,
            text = entry.text,
        }, opts)
    end
end

--- Open the current-buffer fuzzy finder with the compact result layout.
function M.fuzzy_find()
    local bufnr = vim.api.nvim_get_current_buf()
    local width = math.max(2, #tostring(vim.api.nvim_buf_line_count(bufnr)))
    local opts = { bufnr = bufnr }
    opts.entry_maker = buffer_lines_entry_maker(opts, width)
    require("telescope.builtin").current_buffer_fuzzy_find(opts)
end

--- Register the preview hook. Called from autocmds.lua at startup.
function M.setup()
    local group = vim.api.nvim_create_augroup("TelescopePreviewSetup", { clear = true })
    vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "TelescopePreviewerLoaded",
        callback = function(args)
            M.configure_preview(args.buf, args.data)
        end,
        desc = "Telescope: configure preview windows as read-only views",
    })
end

return M
