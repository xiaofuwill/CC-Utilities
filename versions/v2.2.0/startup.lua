--[[
  startup.lua - auto-start for schematic_craft_ui.lua

  Boot sequence
    1. give the computer a moment to attach its peripherals
    2. wait (up to WAIT seconds) for the monitor - the UI draws on it, and
       starting without it would render into the tiny terminal instead
    3. run the UI in the foreground, so Ctrl+T still works normally

  Peripherals are optional beyond the monitor: without a block reader or a
  modem the UI still opens, it just cannot talk to AEGIS.
--]]

local PROGRAM = "schematic_craft_ui"
local WAIT    = 10   -- seconds to wait for the monitor after boot

local function log(msg)
	print("[STARTUP] " .. msg)
end

sleep(1)

if not fs.exists(PROGRAM) then
	log("Cannot find " .. PROGRAM .. " - put it next to this file")
	return
end

-- The monitor is required: the UI renders on it instead of the terminal.
local waited = 0
while not peripheral.find("monitor") and waited < WAIT do
	if waited == 0 then log("Waiting for a monitor...") end
	sleep(0.5)
	waited = waited + 0.5
end

if not peripheral.find("monitor") then
	log("No monitor found after " .. WAIT .. "s - starting anyway")
end

for _, name in ipairs({ "blockReader", "modem" }) do
	if not peripheral.find(name) then
		log("No " .. name .. " - that part of the UI will stay idle")
	end
end

log("Starting " .. PROGRAM)
local ok = shell.run(PROGRAM)

if ok then
	log(PROGRAM .. " closed normally - dropping to the shell")
	log("Type " .. PROGRAM .. " to open it again, or reboot to auto-start")
else
	log(PROGRAM .. " stopped (terminated or crashed) - see the message above")
end
