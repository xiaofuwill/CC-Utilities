--[[
  Auto Decompose Turtle  autocraft.lua  (CC:Tweaked)
  ==========================================================
  Loop, no recipes and no manual limits:

    1. Pull a full stack (max) from the container ABOVE into slot 1.
    2. Decompose that item with turtle.craft(16) repeatedly until the
       pulled item is fully consumed - one API call per 16 crafts.
    3. Drop every slot DOWN, except slots still holding the very item
       we pulled (leftovers are kept inside the turtle and retried).
    4. Repeat.

  Neighbour wake-up:
   On start and then every 30 seconds the turtle wakes any turtle sitting
   next to it. The scan turns ONE step to the right and immediately back,
   so an interrupted scan can never leave the turtle far from HOME.

  Heading recovery:
   CC:Tweaked cannot read a turtle's heading. If a chunk unload or reboot
   happens while the turtle is turning, it would stay pointing the wrong
   way for good. At boot the heading is therefore rebuilt from a landmark
   block standing next to the turtle: the four sides are inspected, and
   the turtle rotates so the landmark sits on the same side as it did on
   the first clean boot (that offset is stored in "heading_state").

  Layout:
       [ input container ]      <- ABOVE  (suckUp)
          [ turtle ]            <- Crafty Turtle required
       [ output container ]     <- BELOW  (dropDown)

  Notes:
   - Leftovers are kept by ITEM ID, not by slot number, so a turtle
     working on several different items never drops a half-processed
     stack by accident.
   - craft() places results in the first free slot, sometimes inside
     the crafting grid. That is harmless here because every slot whose
     item differs from the pulled item is dumped DOWN each pass.
   - Items that cannot be decomposed at all are passed straight DOWN,
     and if the bottom container is full the input stack is kept and
     retried on the next round.
--]]

local INPUT_SIDE  = "top"
local SLOT        = 1        -- the only slot we pull into
local MAX_STACK   = 64
local CRAFT_CHUNK = 64       -- crafts per turtle.craft() call
local MAX_PASSES  = 16       -- safety cap for the per-round craft loop
local WAKE_EVERY  = 30       -- seconds between neighbour wake scans

--------------------------------------------------------------------
-- Utils
--------------------------------------------------------------------
local function log(msg)
  if term.setTextColor then term.setTextColor(colors.lightGray) end
  print("[" .. os.date("%H:%M:%S") .. "] " .. tostring(msg))
end

local function wrap(side)
  local ok, p = pcall(peripheral.wrap, side)
  if ok and p then return p end
  return nil
end

--------------------------------------------------------------------
-- Neighbour wake-up
--
-- Rotating costs no fuel, and four turns bring the turtle back to its
-- exact starting orientation, so the front/bottom facing used by
-- craft() and dropDown() is unchanged afterwards.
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

  local okOn2 = pcall(peripheral.call, side, "turnOn")
  if okOn2 then
    log(("Wake turtle #%d"):format(id))
  end
end

local function wakeVisibleSides(seen)
  for _, side in ipairs({ "front", "back", "left", "right" }) do
    tryWakeSide(side, seen)
  end
end

local function wakeAll()
  local seen = {}
  wakeVisibleSides(seen)      -- HOME pose already sees all four sides

  -- One extra pose finds a neighbour hidden behind an equipped upgrade
  -- (the crafting upgrade sits on one side). One turn out, one turn back.
  turtle.turnRight()
  wakeVisibleSides(seen)
  turtle.turnLeft()
end

--------------------------------------------------------------------
-- Absolute heading (landmark recovery)
--
-- CC:Tweaked has no API for the turtle's heading, so it has to be rebuilt
-- from a landmark: a block that sits next to the turtle on exactly ONE of
-- its four horizontal sides. The offset between HOME and that landmark is
-- learned on the first clean boot and kept in HEADING_FILE, so later
-- boots only have to find the landmark again.
--------------------------------------------------------------------
local HEADING_FILE  = "heading_state"
local ANCHOR_BLOCKS = { "minecraft:barrel", "create:mechanical_saw" }
local ANCHOR_STEP   = nil     -- set 0..3 to pin the offset and skip learning

local anchorStep = ANCHOR_STEP

local function saveAnchorStep()
  local handle = fs.open(HEADING_FILE, "w")
  if not handle then return end
  handle.write(textutils.serialize({ step = anchorStep }))
  handle.close()
end

local function loadAnchorStep()
  if ANCHOR_STEP then
    anchorStep = ANCHOR_STEP % 4
    return
  end
  if not fs.exists(HEADING_FILE) then return end

  local handle = fs.open(HEADING_FILE, "r")
  if not handle then return end
  local raw = handle.readAll()
  handle.close()

  local ok, data = pcall(textutils.unserialize, raw or "")
  if ok and type(data) == "table" and tonumber(data.step) then
    anchorStep = tonumber(data.step) % 4
  end
end

-- Names of the four horizontal neighbours. Four turns bring the turtle
-- back to the pose it started from, so this scan never changes HOME.
local function scanSides()
  local names = {}
  for step = 0, 3 do
    local ok, data = turtle.inspect()
    names[step] = ok and data and data.name or nil
    turtle.turnRight()
  end
  return names
end

local function recoverHome()
  local names = scanSides()

  local anchorName, anchorAt
  for _, candidate in ipairs(ANCHOR_BLOCKS) do
    local hits = {}
    for step = 0, 3 do
      if names[step] == candidate then hits[#hits + 1] = step end
    end
    if #hits == 1 then
      anchorName, anchorAt = candidate, hits[1]
      break
    elseif #hits > 1 then
      log(("%s is on %d sides - cannot be used as a landmark"):format(candidate, #hits))
    end
  end

  if not anchorName then
    log("No landmark block beside the turtle - heading NOT verified")
    return false
  end

  if anchorStep == nil then
    anchorStep = anchorAt
    saveAnchorStep()
    log(("Landmark %s learned %d turn(s) right of HOME"):format(anchorName, anchorAt))
    return true
  end

  -- Rotate until the landmark is back on its learned side.
  local delta = (anchorAt - anchorStep) % 4
  for _ = 1, delta do turtle.turnRight() end

  if delta == 0 then
    log(("Heading OK (%s landmark in place)"):format(anchorName))
  else
    log(("Heading corrected by %d turn(s) using %s"):format(delta, anchorName))
  end
  return true
end

local lastWake = 0

local function wakeMaybe(force)
  local now = os.epoch("utc") / 1000
  if force or (now - lastWake) >= WAKE_EVERY then
    lastWake = now
    wakeAll()
  end
end

-- Every wait doubles as a chance to wake the turtles next door.
local function pause(seconds)
  wakeMaybe(false)
  sleep(seconds)
end

--------------------------------------------------------------------
-- Inventory helpers (item-ID based, slot numbers are irrelevant)
--------------------------------------------------------------------
local function itemName(slot)
  local c = turtle.getItemCount(slot)
  if c <= 0 then return nil end
  local d = turtle.getItemDetail(slot)
  return d and d.name or nil
end

local function countItem(name)
  if not name then return 0 end
  local n = 0
  for s = 1, 16 do
    if turtle.getItemCount(s) > 0 and itemName(s) == name then
      n = n + turtle.getItemCount(s)
    end
  end
  return n
end

-- Items in the turtle that are NOT the kept item (i.e. products that
-- could not leave because the bottom container is full)
local function countOthers(keepName)
  local n = 0
  for s = 1, 16 do
    local c = turtle.getItemCount(s)
    if c > 0 and (not keepName or itemName(s) ~= keepName) then
      n = n + c
    end
  end
  return n
end

-- Drop everything DOWN except slots holding `keepName`.
-- keepName == nil means "drop everything". Returns items actually dropped.
local function dropOthers(keepName)
  local moved = 0
  for s = 1, 16 do
    local c = turtle.getItemCount(s)
    if c > 0 then
      local isKeep = keepName and itemName(s) == keepName
      if not isKeep then
        turtle.select(s)
        if turtle.dropDown(64) then
          moved = moved + (c - turtle.getItemCount(s))
        end
      end
    end
  end
  turtle.select(SLOT)
  return moved
end

--------------------------------------------------------------------
-- Step 1: pull from the top container into slot 1 (one call, no waiting)
--------------------------------------------------------------------
local inputChest = nil
local function fillSlotOne()
  if turtle.getItemCount(SLOT) > 0 then return turtle.getItemCount(SLOT) end
  if not inputChest then inputChest = wrap(INPUT_SIDE) end
  if not inputChest then return 0 end
  turtle.select(SLOT)
  if not turtle.suckUp(MAX_STACK) then return 0 end
  return turtle.getItemCount(SLOT)
end

--------------------------------------------------------------------
-- Redstone stop signal (any of the 6 faces)
--------------------------------------------------------------------
local REDSTONE_SIDES = { "front", "back", "left", "right", "top", "bottom" }

local function redstoneActive()
  for _, side in ipairs(REDSTONE_SIDES) do
    local ok, v = pcall(redstone.getInput, side)
    if ok and v then return true end
  end
  return false
end

local function waitRedstoneClear()
  log("Redstone signal - paused")
  while redstoneActive() do pause(1) end
  log("Redstone off - resuming")
end

--------------------------------------------------------------------
-- Round: pull -> craft(64) until consumed -> dump products DOWN
--------------------------------------------------------------------
local pending = nil   -- item ID still waiting to be decomposed

local function round()
  -- Clear the turtle, but keep a stack that is still being decomposed
  dropOthers(pending)

  -- Nothing could leave the turtle -> the bottom container is full.
  -- Return early instead of burning CPU on failing crafts.
  if countOthers(pending) > 0 then
    log("Bottom container is full - keeping " .. tostring(pending) .. ", sleeping")
    return "full"
  end

  local keep, pulled
  if pending and countItem(pending) > 0 then
    keep = pending
    pulled = countItem(keep)
    log("Resuming " .. keep .. " (" .. pulled .. " left)")
  else
    pending = nil
    pulled = fillSlotOne()
    if pulled == 0 then
      log("Nothing in the top container - waiting")
      return false
    end
    keep = itemName(SLOT)
    if not keep then
      log("Cannot read the item in slot 1 - waiting")
      return false
    end
    pending = keep
    log("Pulled " .. keep .. " x" .. pulled .. " into slot 1")
  end

  -- Step 2: craft 64 at a time until this item is gone
  local total = 0
  local passes = 0
  local interrupted = false
  while countItem(keep) > 0 and passes < MAX_PASSES do
    if redstoneActive() then interrupted = true; break end

    local before = countItem(keep)
    passes = passes + 1

    turtle.select(SLOT)
    turtle.craft(CRAFT_CHUNK)          -- 64 crafts in one call
    total = total + dropOthers(keep)   -- products go DOWN, input stays

    if countItem(keep) == before then break end   -- no progress
  end

  local left = countItem(keep)

  if left == 0 then
    pending = nil
    log("Decomposed -> " .. total .. " items dropped DOWN")
    return true
  end

  if interrupted then
    log("Redstone stop - keeping " .. left .. " x " .. keep)
    return false
  end

  if total == 0 then
    -- Not a decomposable item: pass it DOWN so the loop keeps running
    log("Cannot decompose " .. keep .. " - passing it DOWN")
    pending = nil
    dropOthers(nil)
    return true
  end

  -- Bottom filled up mid-stack: keep the leftover input inside the turtle
  log("Output full - keeping " .. left .. " x " .. keep .. " for the next round")
  return "full"
end

--------------------------------------------------------------------
-- Main loop
--------------------------------------------------------------------
local function run()
  log("Auto-decompose turtle started")
  log("Top = input (slot 1, max pull) | Bottom = output | Keep by item ID")
  wakeMaybe(true)
  loadAnchorStep()
  recoverHome()
  while true do
    if redstoneActive() then waitRedstoneClear() end

    local ok, res = pcall(round)
    if not ok then
      log("Error: " .. tostring(res))
      pause(2)
    elseif res == "full" then
      pause(10)
    elseif res then
      pause(0.5)
    else
      pause(5)
    end
  end
end

-- Crash auto-restart
while true do
  local ok, err = pcall(run)
  if not ok then
    log("Program error: " .. tostring(err))
    log("Restarting in 5s...")
    pause(5)
  end
end
