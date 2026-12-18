-- ComputerCraft startup script
-- Auto-runs radia.lua on boot

print("[startup] SouthCoast Hall booting...")
print("[startup] Launching radia...")

local ok, err = pcall(function()
    shell.run("radia")
end)

if not ok then
    print("[startup] radia crashed: " .. tostring(err))
    print("[startup] Press Ctrl+T to terminate, then restart.")
end
