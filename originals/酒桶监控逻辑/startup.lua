-- Kaleidoscope Tavern Barrel Brew Monitor
-- Auto-detect blockReader peripheral | Redstone output: left

-- Auto-find block reader peripheral
local reader = peripheral.find("blockReader")
if not reader then
    print("Error: No blockReader peripheral found")
    return
end

local redstoneSide = "left"
rs.setOutput(redstoneSide, false)

print("Brew monitor started.")
print("Auto-detected block reader")
print("----------------------------------")

-- Main loop
while true do
    -- Base cycle: sleep 0.5s then read data
    sleep(0.5)

    local blockData = reader.getBlockData()

    -- Fault tolerance: no tile entity data
    if not blockData then
        print("Warning: No tile entity data. Aim at the core barrel block.")
        rs.setOutput(redstoneSide, false)
        sleep(10)
        goto continue
    end

    local brewLevel = blockData.brew_level or 0
    local brewTime = blockData.brew_time or 0

    -- State 1: Idle, no active brew
    if brewLevel == 0 then
        print("Status: Idle (no active brew)")
        rs.setOutput(redstoneSide, false)
        sleep(10)

    -- State 2: Brewing, not level 6 → fixed 10s sleep
    elseif brewLevel ~= 6 then
        print(string.format("Status: Brewing | Level: %d | Elapsed: %dt",
            brewLevel, brewTime))
        rs.setOutput(redstoneSide, false)
        sleep(10)

    -- State 3: Level 6 complete → hold redstone ON, recheck every 1s
    else
        print("Status: COMPLETE (Level 6) | Redstone ON")
        rs.setOutput(redstoneSide, true)
        sleep(1)
    end

    ::continue::
end