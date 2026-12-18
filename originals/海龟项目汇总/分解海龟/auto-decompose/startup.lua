--[[
  startup.lua  --  Turtle auto-start
  Place this file with autocraft.lua in the turtle root directory.
  autocraft.lua already has crash-restart logic; this adds an outer
  guard to relaunch even if the main program exits completely.
--]]

local MAIN = "autocraft.lua"

if not fs.exists(MAIN) then
  print("[startup] " .. MAIN .. " not found. Please place autocraft.lua in the turtle root directory.")
  return
end

print("[startup] Starting auto-decompose turtle...")
while true do
  shell.run(MAIN)
  print("[startup] " .. MAIN .. " exited, restarting in 3s...")
  sleep(3)
end
