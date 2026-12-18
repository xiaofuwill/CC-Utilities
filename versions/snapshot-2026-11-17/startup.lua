--[[
  startup.lua  --  auto-start for the front pickup turtle
  Put this file and pickup.lua in the turtle's root directory.
  startup.lua only auto-runs from "/", so keep both files there.
--]]

local MAIN = "pickup.lua"

if not fs.exists(MAIN) then
	print("[startup] " .. MAIN .. " not found - place pickup.lua in the root directory")
	return
end

print("[startup] Starting front pickup turtle...")
while true do
	shell.run(MAIN)
	print("[startup] " .. MAIN .. " exited, restarting in 3s...")
	sleep(3)
end
