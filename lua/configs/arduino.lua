-- ── ARDUINO MONITOR ──────────────────────────────────────────────
-- vim-arduino opens its serial monitor with `screen` in a Vim terminal. The
-- rest of this config keeps long-running programs in the terminal slots
-- (utils/terminal.lua), so this module adds a monitor that runs
-- `arduino-cli monitor` in slot 3: it hides instead of dying, keeps its output
-- and shares the window options of every other terminal.
--
-- The serial port belongs to one program at a time, so :ArduinoUpload closes
-- the monitor first. Otherwise the upload fails while the monitor holds the
-- port.
local M = {}

-- Slot reserved for the monitor, apart from the three shell slots.
M.SLOT = 3
M.DEFAULT_BAUD = 9600

-- ── PURE HELPERS ─────────────────────────────────────────────────

---Port and baud declared by an `arduino-cli` sketch.yaml.
---Only the two keys a monitor needs are read; the file is not parsed as YAML.
---@param text string|nil file contents
---@return string|nil port, string|nil baud
function M.from_sketch_yaml(text)
    if type(text) ~= "string" then
        return nil, nil
    end
    local port = text:match "default_port:%s*([^%s#]+)"
    if port then
        port = port:gsub("^[\"']", ""):gsub("[\"']$", "")
    end
    local baud = text:match "baudrate:%s*(%d+)"
    return port, baud
end

---The command `arduino-cli` needs for a monitor.
---@param port string
---@param baud string|integer|nil
---@return string[]
function M.command(port, baud)
    return { "arduino-cli", "monitor", "-p", port, "-c", "baudrate=" .. tostring(baud or M.DEFAULT_BAUD) }
end

---Split `:ArduinoMonitor <port> [baud]`.
---@param args string|nil
---@return string|nil port, string|nil baud
function M.parse_args(args)
    if type(args) ~= "string" or args == "" then
        return nil, nil
    end
    local port, baud = args:match "^(%S+)%s*(%d*)"
    if baud == "" then
        baud = nil
    end
    return port, baud
end

---Port and baud to use, in order of authority: the command arguments, then the
---sketch.yaml next to the file, then vim-arduino's own settings.
---@param port_arg string|nil
---@param baud_arg string|nil
---@param yaml_text string|nil
---@param vim_port string|nil g:arduino_serial_port
---@param vim_baud string|integer|nil g:arduino_serial_baud
---@return string|nil port, string|integer baud
function M.resolve(port_arg, baud_arg, yaml_text, vim_port, vim_baud)
    local yaml_port, yaml_baud = M.from_sketch_yaml(yaml_text)

    local port = port_arg or yaml_port or (type(vim_port) == "string" and vim_port ~= "" and vim_port or nil)

    local baud = baud_arg or yaml_baud or vim_baud or M.DEFAULT_BAUD
    return port, baud
end

-- ── RUNTIME ──────────────────────────────────────────────────────

---Contents of the sketch.yaml next to the current buffer, when it exists.
---@return string|nil
local function sketch_yaml()
    local file = vim.api.nvim_buf_get_name(0)
    if file == "" then
        return nil
    end
    local path = vim.fs.joinpath(vim.fs.dirname(file), "sketch.yaml")
    if vim.fn.filereadable(path) == 0 then
        return nil
    end
    return table.concat(vim.fn.readfile(path), "\n")
end

---Port and baud that vim-arduino already resolved for this project.
---@return string|nil port, string|integer|nil baud
local function vim_arduino_settings()
    if vim.fn.exists "*arduino#GetPort" == 0 then
        return vim.g.arduino_serial_port, vim.g.arduino_serial_baud
    end
    pcall(vim.fn["arduino#InitializeConfig"])
    local port
    pcall(function()
        port = vim.fn["arduino#GetPort"]()
    end)
    -- GetPort returns 0 when no port is found.
    if port == 0 or port == "" then
        port = nil
    end
    return port or vim.g.arduino_serial_port, vim.g.arduino_serial_baud
end

---Close the monitor so another program can use the serial port.
---@return boolean stopped
function M.stop_monitor()
    return require("utils.terminal").stop(M.SLOT)
end

---Open, hide or restart the monitor in its slot.
---@param args string|nil ":ArduinoMonitor [port] [baud]"
function M.monitor(args)
    local port_arg, baud_arg = M.parse_args(args)
    local vim_port, vim_baud = vim_arduino_settings()
    local port, baud = M.resolve(port_arg, baud_arg, sketch_yaml(), vim_port, vim_baud)

    if not port then
        vim.notify("Arduino: no serial port found. Pass one: :ArduinoMonitor /dev/ttyACM0 115200", vim.log.levels.WARN)
        return
    end

    require("utils.terminal").toggle_command(M.SLOT, M.command(port, baud), "bottom")
end

---Install the commands. Safe to call more than once.
function M.setup()
    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("ArduinoMonitor", { clear = true }),
        pattern = "arduino",
        desc = "Arduino: monitor in a terminal slot, upload frees the port first",
        callback = function(args)
            local buf = args.buf

            vim.api.nvim_buf_create_user_command(buf, "ArduinoMonitor", function(opts)
                M.monitor(opts.args)
            end, { nargs = "*", desc = "Serial monitor in terminal slot 3" })

            -- vim-arduino defines ArduinoUpload on the same event. Redefine it
            -- afterwards, so the monitor releases the port before the upload.
            vim.schedule(function()
                if not vim.api.nvim_buf_is_valid(buf) or vim.fn.exists ":ArduinoUpload" == 0 then
                    return
                end
                vim.api.nvim_buf_create_user_command(buf, "ArduinoUpload", function()
                    M.stop_monitor()
                    pcall(vim.cmd, "call arduino#Upload()")
                end, { desc = "Upload the sketch, closing the serial monitor first" })
            end)
        end,
    })
end

return M
