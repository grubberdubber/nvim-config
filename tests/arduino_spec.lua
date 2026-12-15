-- Headless tests for the Arduino monitor module.
-- The command itself needs hardware, so only the decisions are checked: which
-- port and baud the monitor gets, and which slot it uses.
local H = dofile "tests/helpers.lua"
local arduino = require "configs.arduino"

H.check("the monitor has its own slot", arduino.SLOT == 3, tostring(arduino.SLOT))
H.check("the default baud rate is 9600", arduino.DEFAULT_BAUD == 9600)

-- ── sketch.yaml ─────────────────────────────────────────────────
local port, baud = arduino.from_sketch_yaml "default_fqbn: arduino:avr:uno\ndefault_port: /dev/ttyACM0\n"
H.check("sketch.yaml gives the port", port == "/dev/ttyACM0", tostring(port))
H.check("sketch.yaml without a baud gives nil", baud == nil, tostring(baud))

port, baud = arduino.from_sketch_yaml 'default_port: "/dev/ttyUSB1"\nbaudrate: 115200\n'
H.check("a quoted port loses its quotes", port == "/dev/ttyUSB1", tostring(port))
H.check("sketch.yaml gives the baud rate", baud == "115200", tostring(baud))

port, baud = arduino.from_sketch_yaml "default_fqbn: arduino:avr:uno\n"
H.check("a sketch without a port gives nil", port == nil and baud == nil)
H.check("nil text gives nil", select(1, arduino.from_sketch_yaml(nil)) == nil)

-- ── Command ─────────────────────────────────────────────────────
local cmd = arduino.command("/dev/ttyACM0", 115200)
H.check("the command runs arduino-cli", cmd[1] == "arduino-cli" and cmd[2] == "monitor")
H.check("the command passes the port", cmd[3] == "-p" and cmd[4] == "/dev/ttyACM0")
H.check("the command passes the baud rate", cmd[5] == "-c" and cmd[6] == "baudrate=115200")

local fallback = arduino.command "/dev/ttyACM0"
H.check("a command without baud uses the default", fallback[6] == "baudrate=9600", fallback[6])
H.check("the default form is a list of plain arguments", type(fallback) == "table" and #fallback == 6)

-- ── Arguments ───────────────────────────────────────────────────
local p, b = arduino.parse_args "/dev/ttyACM0 115200"
H.check("both arguments are read", p == "/dev/ttyACM0" and b == "115200")

p, b = arduino.parse_args "/dev/ttyACM0"
H.check("the port alone leaves the baud unset", p == "/dev/ttyACM0" and b == nil)

p, b = arduino.parse_args ""
H.check("empty arguments give nothing", p == nil and b == nil)
p, b = arduino.parse_args(nil)
H.check("nil arguments give nothing", p == nil and b == nil)

-- ── Precedence ──────────────────────────────────────────────────
local yaml = "default_port: /dev/ttyUSB0\nbaudrate: 57600\n"

p, b = arduino.resolve("/dev/ttyACM1", "9600", yaml, "/dev/ttyS0", 4800)
H.check("the arguments win over everything", p == "/dev/ttyACM1" and b == "9600")

p, b = arduino.resolve(nil, nil, yaml, "/dev/ttyS0", 4800)
H.check("sketch.yaml wins over the plugin settings", p == "/dev/ttyUSB0" and b == "57600")

p, b = arduino.resolve(nil, nil, nil, "/dev/ttyS0", 4800)
H.check("the plugin settings are the last resort", p == "/dev/ttyS0" and b == 4800)

p, b = arduino.resolve(nil, nil, nil, nil, nil)
H.check("no source gives no port and the default baud", p == nil and b == 9600)

p, b = arduino.resolve(nil, nil, nil, "", nil)
H.check("an empty plugin port is not a port", p == nil)

H.finish()
