-- collector.lua - automatic item collector turtle
--
-- Layout:
--   * ABOVE : items dropped / falling on top of the turtle are sucked up
--   * FRONT : container that receives everything the turtle holds
--
-- No redstone control, no waking of neighbouring turtles.
--
-- Loop:
--   1. suck up everything sitting above the turtle
--   2. push every occupied slot into the front container
--   3. nothing above -> poll again shortly
--      front container full -> wait a few seconds and retry
--
-- Interfaces on the front side are read through peripheral.wrap("front").

local POLL_IDLE  = 0.5   -- seconds to wait when nothing fell down
local POLL_RETRY = 5     -- seconds to wait when the front container is full
local SUCK_TRIES = 32    -- max item stacks taken per round

local function log(message)
    print(("[%s] %s"):format(os.date("%H:%M:%S"), message))
end

-- The wrapper for a side, or nil when that side has no inventory.
local function sideInventory(side)
    local ok, wrapper = pcall(peripheral.wrap, side)
    if not ok or type(wrapper) ~= "table" then return nil end
    local good = pcall(function() return wrapper.list() end)
    if good then return wrapper end
    return nil
end

local function countAll()
    local total = 0
    for slot = 1, 16 do
        total = total + turtle.getItemCount(slot)
    end
    return total
end

-- Take everything that sits in the block above the turtle.
-- suckUp() takes one item entity per call, so it is repeated until the
-- block above is empty (or the safety limit is reached).
local function suckAbove()
    local stacks = 0
    for _ = 1, SUCK_TRIES do
        if not turtle.suckUp() then break end
        stacks = stacks + 1
    end
    if stacks > 0 then
        log(("Sucked %d stack(s) from above"):format(stacks))
    end
    return stacks
end

-- Push every occupied slot into the cover in front.
-- Returns moved, error message and the slot that got stuck.
local function pushFront()
    local moved = 0
    for slot = 1, 16 do
        local count = turtle.getItemCount(slot)
        if count > 0 then
            turtle.select(slot)
            local ok, err = turtle.drop(count)
            if not ok then
                return moved, tostring(err), slot
            end
            moved = moved + count
        end
    end
    return moved
end

-- One work cycle. Returns "idle", "done", "partial" or "blocked".
local function step()
    suckAbove()

    local total = countAll()
    if total == 0 then return "idle" end

    local moved, err, slot = pushFront()
    local left = countAll()

    if left == 0 then
        log(("Pushed %d items into the front container"):format(moved))
        return "done"
    end

    log(("Front container took %d items, %d left inside (slot %s: %s)"):format(
        moved, left, tostring(slot), tostring(err)))
    return moved > 0 and "partial" or "blocked"
end

local warnedNoFront = false

local function main()
    log("Item collector turtle started")

    while true do
        if not sideInventory("front") then
            if not warnedNoFront then
                warnedNoFront = true
                log("No container in front - waiting for one")
            end
            os.sleep(POLL_RETRY)
        else
            warnedNoFront = false

            local ok, result = pcall(step)
            if not ok then
                log("Error: " .. tostring(result))
                os.sleep(POLL_RETRY)
            elseif result == "idle" then
                os.sleep(POLL_IDLE)
            elseif result == "done" then
                os.sleep(POLL_IDLE)
            else
                os.sleep(POLL_RETRY)
            end
        end
    end
end

main()
