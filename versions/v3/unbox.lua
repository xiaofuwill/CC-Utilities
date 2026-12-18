-- Shulker box unboxing turtle (mining turtle)
--
-- Layout:
--   * container ABOVE  : source of fresh shulker boxes
--   * block in FRONT   : the working spot, one shulker box at a time
--   * container BELOW  : destination for the emptied shulker boxes
--
-- Loop:
--   1. any empty box still inside is pushed DOWN first (one box at a time)
--   2. front holds a shulker box  -> read its contents
--        empty     -> dig it, pick it up, drop it into the container below
--        still has items -> wait 15 seconds and look again
--   3. front has no shulker box   -> pull one from the container above and
--                                    place it in front
--        nothing above -> wait 15 seconds
--
-- Order matters: an empty box always leaves the turtle BEFORE a new box
-- is fetched, so the turtle never carries one box of each kind.
--
-- The carried box and the front box state are written to "unbox_state"
-- so a chunk unload or reboot does not make the turtle forget whether a
-- box was waiting to be placed or pushed down.
--
-- Heading:
--   The turtles stand in a row: FRONT is the open work area (air, or the
--   shulker box on the spot), LEFT/RIGHT are the neighbouring turtles and
--   BACK is solid. The front side is therefore never a usable landmark,
--   so the heading is recovered from the surroundings instead:
--     1. the work area is the only OPEN side -> face it (no learning)
--     2. otherwise the three non-front sides are matched against the
--        signature stored in "heading_state" on the first clean boot.
--
-- Note about content detection:
--   turtle.inspect() only returns name / state / tags (block tags) and
--   getItemDetail().nbt is a hash, not real NBT, so vanilla CC: Tweaked
--   cannot read a shulker box payload directly. What we can do is talk to
--   the placed shulker box as a generic "inventory" peripheral (a shulker
--   box block entity is a Container). If that peripheral is not available
--   the turtle warns once and refuses to guess.

local SHULKER_KEY = "shulker_box"
local WAIT_BUSY   = 15      -- seconds to wait while a box still holds items
local WAIT_RETRY  = 5       -- seconds to wait on a recoverable problem
local WAKE_EVERY   = 30     -- seconds between neighbour wake scans
local PLACE_TRIES = 3       -- attempts per placement
local PLACE_DELAY = 1       -- seconds between attempts

--------------------------------------------------------------------
-- Utils
--------------------------------------------------------------------
local function log(msg)
    print(("[%s] %s"):format(os.date("%H:%M:%S"), msg))
end

local function isShulker(name)
    return type(name) == "string" and name:find(SHULKER_KEY, 1, true) ~= nil
end

local function blockName(data)
    if type(data) == "string" then return data end
    if type(data) == "table" then return data.name end
    return nil
end

local function inspectFront()
    local ok, data = turtle.inspect()
    if not ok then return nil end
    return data
end

-- Wrap a side and only accept it when it really is an inventory.
local function sideInventory(side)
    if not peripheral.isPresent(side) then return nil end
    local ok, wrapped = pcall(peripheral.wrap, side)
    if not ok or type(wrapped) ~= "table" then return nil end
    if type(wrapped.list) ~= "function" or type(wrapped.size) ~= "function" then
        return nil
    end
    return wrapped
end

-- Total number of items inside an inventory peripheral, or nil on failure.
local function inventoryCount(inv)
    if not inv then return nil end
    local ok, items = pcall(inv.list)
    if not ok or type(items) ~= "table" then return nil end
    local total = 0
    for _, item in pairs(items) do
        if type(item) == "table" and tonumber(item.count) then
            total = total + item.count
        end
    end
    return total
end

-- Snapshot of every slot, used to tell which slot received a new item.
local function slotSignatures()
    local t = {}
    for slot = 1, 16 do
        local detail = turtle.getItemDetail(slot)
        t[slot] = detail and (detail.name .. "|" .. detail.count) or nil
    end
    return t
end

-- The shulker box slot that changed since `before`, i.e. the one we just
-- picked up. This keeps a box already inside the turtle from being
-- mistaken for the freshly dug one.
local function findChangedShulkerSlot(before)
    for slot = 1, 16 do
        local detail = turtle.getItemDetail(slot)
        if detail and isShulker(detail.name) then
            local signature = detail.name .. "|" .. detail.count
            if before[slot] ~= signature then return slot end
        end
    end
    return nil
end

local function firstEmptySlot()
    for slot = 1, 16 do
        if turtle.getItemCount(slot) == 0 then return slot end
    end
    return nil
end

--------------------------------------------------------------------
-- Neighbour wake-up (port of the factory scanner)
--------------------------------------------------------------------
local function tryWakeSide(side, seen)
    if not peripheral.isPresent(side) then return end
    if not peripheral.hasType(side, "turtle") then return end

    local okId, id = pcall(peripheral.call, side, "getID")
    if not okId or type(id) ~= "number" then return end
    if seen[id] then return end
    seen[id] = true

    local okOn, isOn = pcall(peripheral.call, side, "isOn")
    if not okOn or isOn then return end

    if pcall(peripheral.call, side, "turnOn") then
        log(("Wake turtle #%d"):format(id))
    end
end

-- A single pose already sees all four horizontal neighbours, so the scan
-- only turns once and turns straight back. An interrupted scan can
-- therefore leave the turtle one turn away from HOME at worst.
local function wakeVisibleSides(seen)
    for _, side in ipairs({ "front", "back", "left", "right" }) do
        tryWakeSide(side, seen)
    end
end

local function wakeAll()
    local seen = {}
    wakeVisibleSides(seen)      -- HOME pose

    -- One extra pose finds a neighbour hidden by an equipped upgrade.
    turtle.turnRight()
    wakeVisibleSides(seen)
    turtle.turnLeft()
end

--------------------------------------------------------------------
-- Absolute heading (open-side rule + side signature)
--
-- The real layout is a ROW of these turtles: the FRONT is the open work
-- area (air, or a shulker box on the spot), the LEFT and RIGHT sides are
-- the neighbouring turtles, and the BACK is solid. CC:Tweaked cannot read
-- the turtle's heading, but the surroundings can:
--
--   Rule 1 - the work area is the ONLY open side
--            (open = air or a shulker box). If exactly one of the four
--            sides is open, that side is the work spot, so the turtle
--            just turns to face it. This needs no learning and survives
--            any chunk unload.
--
--   Rule 2 - side signature, used when Rule 1 is ambiguous (for example
--            the turtle sits at the end of the row, so a second side is
--            open as well). The three non-front sides are recorded on the
--            first clean boot and matched again:
--              observed[(k + i) % 4] == saved[i]      (i = 1..3)
--            Neighbouring turtles are reduced to the token "turtle" so
--            the comparison does not depend on their on/off state.
--
-- The front side is always excluded from the signature because it changes
-- between air and a box all the time.
--------------------------------------------------------------------
local HEADING_FILE = "heading_state"

local savedSides = nil      -- { [1]=right, [2]=back, [3]=left } at HOME

local function isAir(name)
    return name == nil
        or name == "minecraft:air"
        or name == "minecraft:cave_air"
        or name == "minecraft:void_air"
end

local function sideToken(entry)
    if entry.turtle then return "turtle" end
    if isAir(entry.name) then return "air" end
    if isShulker(entry.name) then return "shulker_box|inv" end
    if entry.inv then return entry.name .. "|inv" end
    return entry.name
end

local function saveSignature(sides)
    local handle = fs.open(HEADING_FILE, "w")
    if not handle then return end
    handle.write(textutils.serialize({ sides = sides }))
    handle.close()
end

local function loadSignature()
    if not fs.exists(HEADING_FILE) then return end

    local handle = fs.open(HEADING_FILE, "r")
    if not handle then return end
    local raw = handle.readAll()
    handle.close()

    local ok, data = pcall(textutils.unserialize, raw or "")
    if ok and type(data) == "table" and type(data.sides) == "table" then
        local sides = {}
        for i = 1, 3 do
            if type(data.sides[i]) ~= "string" then return end
            sides[i] = data.sides[i]
        end
        savedSides = sides
    end
end

-- Block in front of each of the four poses, classified:
--   name   : block name (nil for air)
--   inv    : that side accepts the inventory peripheral
--   open   : air or a shulker box -> can hold the work spot
--   turtle : a neighbouring turtle
-- Four turns bring the turtle back to the pose it started from.
local function scanSides()
    local sides = {}
    for step = 0, 3 do
        local ok, data = turtle.inspect()
        local name = ok and data and data.name or nil
        local isTurtleSide = false

        local okType, hasTurtle = pcall(peripheral.hasType, "front", "turtle")
        if okType and hasTurtle then isTurtleSide = true end
        if not isTurtleSide then
            isTurtleSide = type(name) == "string" and name:find("turtle", 1, true) ~= nil
        end

        sides[step] = {
            name = name,
            inv = (sideInventory("front") ~= nil),
            open = isAir(name) or isShulker(name),
            turtle = isTurtleSide,
        }
        turtle.turnRight()
    end
    return sides
end

-- Turn right `count` times, normalised.
local function turnRightTimes(count)
    for _ = 1, count % 4 do turtle.turnRight() end
end

local function recoverHome()
    local sides = scanSides()

    -- Rule 1: the work area is the only open side around the turtle.
    local openAt, openCount = nil, 0
    for step = 0, 3 do
        if sides[step].open then
            openCount = openCount + 1
            openAt = step
        end
    end

    if openCount == 1 then
        turnRightTimes(openAt)
        if openAt == 0 then
            log("Heading OK (the work area is the only open side)")
        else
            log(("Heading corrected by %d turn(s): open work area found at pose %d")
                :format(openAt, openAt))
        end
        return true
    end

    -- Rule 2: match the stored signature of the three non-front sides.
    if savedSides == nil then
        local learned = { sideToken(sides[1]), sideToken(sides[2]), sideToken(sides[3]) }
        saveSignature(learned)
        log(("Heading signature learned: right=%s back=%s left=%s")
            :format(learned[1], learned[2], learned[3]))
        return true
    end

    local matches = {}
    for k = 0, 3 do
        local same = true
        for i = 1, 3 do
            if sideToken(sides[(k + i) % 4]) ~= savedSides[i] then
                same = false
                break
            end
        end
        if same then matches[#matches + 1] = k end
    end

    if #matches == 1 then
        local turns = (4 - matches[1]) % 4
        turnRightTimes(turns)
        if turns == 0 then
            log("Heading OK (side signature matches)")
        else
            log(("Heading corrected by %d turn(s) using the side signature"):format(turns))
        end
        return true
    end

    if #matches > 1 then
        log(("%d sides are open - cannot tell the work area from the others"):format(openCount))
        log("Wall off every side except the work area, or leave one barrel as a landmark")
    else
        log("No rotation matches the saved signature - heading NOT verified")
        log("Delete " .. HEADING_FILE .. " to learn the current pose instead")
    end
    return false
end

local lastWake = 0

local function wakeMaybe(force)
    local now = os.epoch("utc") / 1000
    if force or (now - lastWake) >= WAKE_EVERY then
        lastWake = now
        wakeAll()
    end
end

local function pause(seconds)
    wakeMaybe(false)
    os.sleep(seconds)
end

--------------------------------------------------------------------
-- Held box state (persisted)
--
-- "place"  : a box taken from above that still has to go in front
-- "return" : the box we dug out of the front spot, which must go BELOW
-- Keeping the two apart is what stops a dug box from being placed in
-- front as if it were a fresh one.
--
-- The state is written to disk because a chunk unload / reboot clears
-- the Lua variables: without it the turtle would forget whether the box
-- it carries is waiting to be placed or waiting to be pushed down, and
-- whether the box in front is one we placed.
--------------------------------------------------------------------
local STATE_FILE = "unbox_state"

local heldSlot, heldKind = nil, nil

local state = {
    frontPlaced = false,   -- true when the front box is one we placed
    frontCount = nil,      -- last known item count of the front box
    unboxed = 0,           -- boxes removed so far
}

local function saveState()
    local handle = fs.open(STATE_FILE, "w")
    if not handle then return end
    handle.write(textutils.serialize({
        heldSlot = heldSlot,
        heldKind = heldKind,
        frontPlaced = state.frontPlaced,
        frontCount = state.frontCount,
        unboxed = state.unboxed,
    }))
    handle.close()
end

local function loadState()
    if not fs.exists(STATE_FILE) then return end

    local handle = fs.open(STATE_FILE, "r")
    if not handle then return end
    local raw = handle.readAll()
    handle.close()
    if not raw then return end

    local ok, data = pcall(textutils.unserialize, raw)
    if not ok or type(data) ~= "table" then
        log("Saved state is unreadable - starting fresh")
        return
    end

    heldSlot = tonumber(data.heldSlot)
    if data.heldKind == "place" or data.heldKind == "return" then
        heldKind = data.heldKind
    else
        heldKind = nil
    end
    state.frontPlaced = data.frontPlaced and true or false
    state.frontCount = tonumber(data.frontCount)
    state.unboxed = tonumber(data.unboxed) or 0

    if heldSlot and turtle.getItemCount(heldSlot) == 0 then
        log(("Saved slot %d is empty now - dropping the saved held box"):format(heldSlot))
        heldSlot, heldKind = nil, nil
        saveState()
        return
    end

    log(("State restored: held=%s slot=%s, frontPlaced=%s, frontCount=%s, unboxed=%d"):format(
        tostring(heldKind), tostring(heldSlot), tostring(state.frontPlaced),
        tostring(state.frontCount), state.unboxed))
end

local function setHeld(slot, kind)
    heldSlot, heldKind = slot, kind
    saveState()
end

local function clearHeld()
    heldSlot, heldKind = nil, nil
    saveState()
end

--------------------------------------------------------------------
-- Moving shulker boxes
--------------------------------------------------------------------

-- Drop the selected stack (or `count` items) into the container below.
local function dropBelow(count)
    return turtle.dropDown(count)
end

-- Push every shulker box held by the turtle down, one box at a time, so
-- empties can never pile up inside. `exceptSlot` is skipped (it holds a
-- box that still has to be placed in front).
local function flushBoxes(exceptSlot)
    local moved, failed = 0, false

    for slot = 1, 16 do
        if slot ~= exceptSlot then
            local detail = turtle.getItemDetail(slot)
            if detail and isShulker(detail.name) then
                if not sideInventory("bottom") then
                    log("No inventory below - cannot push slot " .. slot .. " down")
                    return moved, true
                end

                turtle.select(slot)
                for _ = 1, 64 do
                    if turtle.getItemCount(slot) == 0 then break end
                    if not turtle.dropDown(1) then
                        log("Bottom container is full - cannot push slot " .. slot .. " down")
                        failed = true
                        break
                    end
                    moved = moved + 1
                    os.sleep(0.05)
                end

                if turtle.getItemCount(slot) == 0 then
                    log(("Box pushed down one by one (slot %d)"):format(slot))
                end
            end
        end
    end

    return moved, failed
end

-- Slot of any shulker box inside the turtle other than `exceptSlot`.
local function anyOtherBox(exceptSlot)
    for slot = 1, 16 do
        if slot ~= exceptSlot then
            local detail = turtle.getItemDetail(slot)
            if detail and isShulker(detail.name) then return slot end
        end
    end
    return nil
end

-- Dig the box in front, pick it up and push it into the container below.
-- On failure the dug box is remembered as "return" so the next round
-- pushes it down instead of placing it in front.
local function removeFrontBox()
    local before = slotSignatures()

    local ok, err = turtle.dig()
    if not ok then
        log("Cannot dig the box: " .. tostring(err))
        return false
    end

    os.sleep(0.2)   -- let the dropped item settle
    local empty = firstEmptySlot()
    if empty then turtle.select(empty) end
    if not turtle.suck() then
        log("Box broke but the drop was not picked up - retrying later")
        return false
    end

    -- Only the slot that changed is the box we just dug up.
    local slot = findChangedShulkerSlot(before)
    if not slot then
        log("Picked up something unexpected - check the turtle inventory")
        return false
    end

    -- One unboxed box out, then flush anything else still inside, so
    -- empty boxes never accumulate in the turtle.
    turtle.select(slot)
    if not sideInventory("bottom") then
        log("No inventory below - keeping the dug box inside")
        setHeld(slot, "return")
        return false
    end

    local dropped, dropErr = dropBelow(1)
    if not dropped then
        log("Bottom container is full - keeping the dug box inside: " .. tostring(dropErr))
        setHeld(slot, "return")
        return false
    end
    log(("Empty box removed -> one pushed into the bottom container (slot %d)"):format(slot))

    flushBoxes(heldKind == "place" and heldSlot or nil)
    if turtle.getItemCount(slot) == 0 then
        clearHeld()
    else
        log(("Slot %d still holds boxes - will be pushed down next round"):format(slot))
        setHeld(slot, "return")
    end
    return true
end

-- Place the box held in `slot` in front of the turtle.
local function placeFront(slot)
    for attempt = 1, PLACE_TRIES do
        turtle.select(slot)
        if turtle.getItemCount(slot) == 0 then
            log(("Slot %d is empty before place - aborting"):format(slot))
            return false
        end

        local ok, err = turtle.place()
        if ok then
            state.frontPlaced = true
            state.frontCount = nil
            saveState()
            log(("Placed box (slot %d, try %d/%d) in front"):format(slot, attempt, PLACE_TRIES))
            return true
        end

        log(("Place failed (try %d/%d): %s"):format(attempt, PLACE_TRIES, tostring(err)))
        if attempt < PLACE_TRIES then os.sleep(PLACE_DELAY) end
    end
    return false
end

-- Pull one shulker box from the container above.
local function fetchBoxAbove()
    if not sideInventory("top") then
        log("No inventory above the turtle - sleeping")
        return false
    end

    local slot = firstEmptySlot()
    if not slot then
        log("Turtle inventory is full - sleeping")
        return false
    end

    turtle.select(slot)
    if not turtle.suckUp() then
        log("No shulker box above - sleeping")
        return false
    end

    local detail = turtle.getItemDetail(slot)
    if not (detail and isShulker(detail.name)) then
        local name = detail and detail.name or "nothing"
        log("Item above is not a shulker box (" .. name .. ") - putting it back")
        turtle.dropUp()
        return false
    end

    log(("Pulled %s from above (slot %d)"):format(detail.name, slot))
    return slot
end

--------------------------------------------------------------------
-- Round
--------------------------------------------------------------------

-- Contents of the shulker box in front, or nil when it cannot be read.
local function frontBoxItemCount()
    local inv = sideInventory("front")
    if not inv then return nil end
    return inventoryCount(inv)
end

local warnedUnreadable = false

local function handleFrontBox(block)
    local count = frontBoxItemCount()

    if count == nil then
        -- The front box cannot be read (no inventory peripheral, or the
        -- chunk was reloaded mid-read). Fall back to the state on disk so
        -- the turtle still knows whether the box it placed was empty.
        if state.frontPlaced and state.frontCount ~= nil then
            count = state.frontCount
            log(("Front box unreadable - using the saved state (%d items)"):format(count))
        else
            if not warnedUnreadable then
                warnedUnreadable = true
                log("Cannot read the box contents: " .. tostring(block)
                    .. " has no inventory peripheral on the front side")
                log("The box will be left alone until the front block exposes one")
            end
            return false
        end
    elseif state.frontCount ~= count then
        state.frontCount = count
        saveState()
    end

    if count > 0 then
        log(("Box in front still holds %d items - sleeping %ds"):format(count, WAIT_BUSY))
        pause(WAIT_BUSY)
        return false
    end

    log("Box in front is empty - removing it")
    local removed = removeFrontBox()
    if removed then
        state.frontPlaced = false
        state.frontCount = nil
        state.unboxed = state.unboxed + 1
        saveState()
        log(("Unboxed %d so far"):format(state.unboxed))
    end
    return removed
end

-- Try to act on the box we are still holding. Returns true when this
-- round was handled here, false when the round should continue.
local function handleHeld()
    if not heldSlot then return false end

    if turtle.getItemCount(heldSlot) == 0 then
        log(("Held slot %d is empty - forgetting the held box"):format(heldSlot))
        clearHeld()
        return false
    end

    if heldKind == "return" then
        if not sideInventory("bottom") then
            log("No inventory below - keeping the dug box inside slot " .. heldSlot)
            pause(WAIT_RETRY)
            return true
        end

        turtle.select(heldSlot)
        local dropped, dropErr = dropBelow(1)
        if dropped then
            log(("Dug box pushed into the bottom container (slot %d)"):format(heldSlot))
            flushBoxes(nil)
            if turtle.getItemCount(heldSlot) == 0 then
                clearHeld()
            else
                log(("Slot %d still holds boxes - will keep pushing"):format(heldSlot))
            end
        else
            log("Bottom container is full - keeping the dug box inside: " .. tostring(dropErr))
        end
        pause(WAIT_RETRY)
        return true
    end

    -- heldKind == "place"
    local frontName = blockName(inspectFront())
    if frontName then
        log("Front is occupied by " .. frontName .. " - cannot place the carried box yet")
        pause(WAIT_RETRY)
        return true
    end

    if placeFront(heldSlot) then
        clearHeld()
    else
        log(("Place failed - the carried box stays in slot %d"):format(heldSlot))
        pause(WAIT_RETRY)
    end
    return true
end

local function round()
    -- Never let empty boxes sit inside: push them down before doing
    -- anything else. A box still waiting to be placed is left alone.
    flushBoxes(heldKind == "place" and heldSlot or nil)

    -- A box we are already carrying always gets resolved first, so a dug
    -- box is never reused as a fresh one.
    if handleHeld() then return true end

    local front = inspectFront()
    local frontName = blockName(front)

    if isShulker(frontName) then
        return handleFrontBox(frontName)
    end

    if frontName then
        log("Front is occupied by " .. frontName .. " - waiting")
        pause(WAIT_RETRY)
        return false
    end

    -- Front is empty. Empty boxes go down BEFORE a new one is fetched
    -- from above: the turtle must never hold one box of each kind.
    local stray = anyOtherBox(nil)
    if stray then
        log(("Empty box still inside slot %d - pushing it down before fetching a new one"):format(stray))
        pause(WAIT_RETRY)
        return false
    end

    local slot = fetchBoxAbove()
    if not slot then
        pause(WAIT_BUSY)
        return false
    end

    setHeld(slot, "place")
    if placeFront(slot) then
        clearHeld()
    else
        log(("Box stays in slot %d and will be placed next round"):format(slot))
    end
    os.sleep(0.5)
    return true
end

--------------------------------------------------------------------
-- Main
--------------------------------------------------------------------
local function main()
    log("Shulker unboxing turtle started")
    loadState()
    wakeMaybe(true)
    loadSignature()
    recoverHome()

    while true do
        local ok, result = pcall(round)
        if not ok then
            log("Round failed: " .. tostring(result))
            os.sleep(WAIT_RETRY)
        elseif result == false then
            -- the round already paused on purpose
        else
            os.sleep(0.5)
        end
        wakeMaybe(false)
    end
end

local function run()
    while true do
        local ok, err = pcall(main)
        if not ok then
            log("Program error: " .. tostring(err))
            os.sleep(5)
        end
    end
end

run()
