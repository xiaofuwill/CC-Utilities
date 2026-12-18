--[[
  Saw Filter Turtle  sawfilter.lua  (CC:Tweaked, for Create)
  ==========================================================
  Purpose: feed ONE item to the FRONT side (the mechanical saw's
  filter slot) and return everything else to the container ABOVE.

  Layout:
        [ chest ABOVE ]      <- items go back up here (dropUp)
           [ turtle ]        <- items get inserted into this turtle
        [ FRONT ]            <- the saw / filter spot (place)

  Loop:
    0. If a clearing was interrupted (chunk unload, container full,
       reboot) -> a state file marks it and the turtle keeps pushing
       everything UP until its inventory really is empty.
    1. No container above at all -> sleep, retry.
    2. Turtle inventory empty   -> sleep 10 s, retry.
    3. Top container NOT empty  -> sleep 10 s, retry until it is empty.
    4. Top container empty      -> scan the inventory for a slot holding
                                   exactly ONE item and place THAT one to
                                   the FRONT (the saw's filter slot, which
                                   is occupied, so place() may return false
                                   - ignored on purpose).
    5. Push EVERY slot up into the top container (turtle left clean),
       but ONLY when that container is still empty - it is re-checked
       right before pushing, so nothing is ever added to a container
       that already holds items. Anything that cannot be pushed stays
       inside the turtle and is retried.
    6. Repeat.

  Other behaviour:
   - Wakes neighbouring turtles: a full rotating scan at boot (four
     rotations, ends in the original pose) plus a light re-scan of
     the four horizontal sides every 30 s.
   - No redstone pause.
   - Crash auto-restart.
--]]

local TOP_SIDE   = "top"
local MAX_STACK  = 64
local WAKE_EVERY = 30      -- seconds between neighbour re-scans
local SLEEP_IDLE = 10      -- sleep when empty / blocked
local PLACE_TRIES = 3      -- place attempts per filter swap
local PLACE_DELAY = 1.0    -- seconds between place attempts
local CLEAR_SETTLE = 1.0   -- settle pause after the turtle is cleared

--------------------------------------------------------------------
-- Utils
--------------------------------------------------------------------
local function log(msg)
  print("[" .. os.date("%H:%M:%S") .. "] " .. tostring(msg))
end

--------------------------------------------------------------------
-- Neighbour wake propagation (ported from the factory program)
--------------------------------------------------------------------
local function tryWakeSide(side, seen)
  if not peripheral.isPresent(side) then return false end
  if not (peripheral.hasType(side, "turtle") or peripheral.hasType(side, "computer")) then
    return false
  end

  local okId, id = pcall(peripheral.call, side, "getID")
  if not okId or type(id) ~= "number" then return false end
  if seen and seen[id] then return false end
  if seen then seen[id] = true end

  local okOn, isOn = pcall(peripheral.call, side, "isOn")
  if not okOn then return false end
  if isOn then return false end          -- already running, do not disturb

  local okWake = pcall(peripheral.call, side, "turnOn")
  if okWake then
    log(("Wake turtle #%d"):format(id))
    return true
  end
  return false
end

local function wakeSides(sides, seen)
  local woke = 0
  for _, side in ipairs(sides) do
    if tryWakeSide(side, seen) then woke = woke + 1 end
  end
  return woke
end

-- Boot scan: four rotations cover front/back/left/right and return to
-- the exact starting pose, so the FRONT side still points at the saw.
local function fullWakeScan()
  local seen = {}
  for _ = 1, 4 do
    wakeSides({ "front", "back", "left", "right" }, seen)
    turtle.turnRight()
  end
end

--------------------------------------------------------------------
-- Top container (chest above)
--------------------------------------------------------------------
local topChest = nil

local function getTop()
  -- Re-wrap when the block was replaced / its chunk got reloaded
  if (not topChest) or (not peripheral.isPresent(TOP_SIDE)) then
    topChest = peripheral.wrap(TOP_SIDE)
  end
  return topChest
end

-- Returns: hasItems (true/false), count (number), ok (boolean)
local function topStatus()
  local c = getTop()
  if not c then return false, 0, false end
  local ok, list = pcall(c.list)
  if not ok or type(list) ~= "table" then return false, 0, false end
  local n = 0
  for _, info in pairs(list) do
    if type(info) == "table" and info.count then n = n + info.count end
  end
  return n > 0, n, true
end

-- Nothing may ever be pushed up while the top container still holds items.
-- Returns: empty (boolean), reachable (boolean), count (number)
local function topEmpty()
  local has, n, ok = topStatus()
  if not ok then return false, false, 0 end
  return (not has), true, n
end

--------------------------------------------------------------------
-- Turtle inventory helpers
--------------------------------------------------------------------
local function countAll()
  local n = 0
  for s = 1, 16 do n = n + turtle.getItemCount(s) end
  return n
end

-- First slot holding exactly ONE item -> that item is the filter carrier.
-- (The order in which items arrive cannot be controlled, so the single
-- item is used as the signal instead of relying on slot 1.)
local function findSingleSlot()
  for s = 1, 16 do
    if turtle.getItemCount(s) == 1 then return s end
  end
  return nil
end

-- Snapshot the current content by item ID, used to tell apart
-- "the batch we were flushing" from "items that arrived just now".
local function snapshotCounts()
  local t = {}
  for s = 1, 16 do
    local c = turtle.getItemCount(s)
    if c > 0 then
      local d = turtle.getItemDetail(s)
      local n = d and d.name
      if n then t[n] = (t[n] or 0) + c end
    end
  end
  return t
end

-- How many items of the snapshotted batch are still inside.
local function remainingOf(snap)
  local left = 0
  for s = 1, 16 do
    local c = turtle.getItemCount(s)
    if c > 0 then
      local d = turtle.getItemDetail(s)
      local n = d and d.name
      if n and snap[n] then left = left + c end
    end
  end
  return left
end

local function dropAllUp()
  local moved = 0
  for s = 1, 16 do
    local c = turtle.getItemCount(s)
    if c > 0 then
      turtle.select(s)
      if turtle.dropUp(MAX_STACK) then
        moved = moved + (c - turtle.getItemCount(s))
      end
    end
  end
  turtle.select(1)
  return moved
end

--------------------------------------------------------------------
-- Unfinished clearing state (survives chunk unloads and reboots)
-- If items could not all be pushed UP (chunk unloaded, container full,
-- reboot in the middle), a state file is written and the turtle keeps
-- finishing that clearing before it does anything else.
--------------------------------------------------------------------
local STATE_FILE = "clear_pending"
local clearing = false

local function setClearing(on)
  clearing = on
  if on then
    local f = fs.open(STATE_FILE, "w")
    if f then f.write("clearing") f.close() end
  elseif fs.exists(STATE_FILE) then
    fs.delete(STATE_FILE)
  end
end

local function loadClearing()
  if not fs.exists(STATE_FILE) then return false end
  local f = fs.open(STATE_FILE, "r")
  if not f then return true end
  local txt = f.readAll() or ""
  f.close()
  return txt:find("clearing") ~= nil
end

--------------------------------------------------------------------
-- One round
--------------------------------------------------------------------
-- Continue an interrupted clearing: push every slot UP until empty.
-- Pushing is ONLY allowed while the top container is empty.
local function resumeClear()
  local empty, reachable, count = topEmpty()
  if not reachable then
    log("Top container not reachable - waiting to finish clearing")
    return false
  end

  if not empty then
    log("Top container still holds " .. count .. " items - not pushing, waiting")
    return false
  end

  -- Only the batch that existed BEFORE this clear is our responsibility.
  -- Items arriving during/after the push are a NEW request and must not
  -- keep the clearing state alive (that is what skipped place()).
  local snap = snapshotCounts()
  local before = countAll()
  local moved = dropAllUp()
  local left = remainingOf(snap)

  if left == 0 then
    setClearing(false)
    log("Cleared (no place) -> " .. moved .. " of " .. before .. " items pushed up")
    sleep(CLEAR_SETTLE)   -- safety pause after the turtle is emptied
    return true
  end

  log("Clearing still incomplete - " .. left .. " of " .. before .. " items inside, retrying")
  return false
end

-- Place the filter item, three attempts one second apart.
-- place() here does swap the saw's filter and does NOT consume the item,
-- but the swap can fail when the previous filter has not been released
-- yet, so the retries are spaced 1 s apart to give the machine time.
-- Each attempt re-selects the carrier slot, and the item is verified to
-- still be there before placing. Items are only cleared AFTER this.
local function placeFilter(carrier, name)
  for attempt = 1, PLACE_TRIES do
    if turtle.getItemCount(carrier) <= 0 then
      log("Slot " .. carrier .. " is empty before place - aborting")
      return false
    end

    turtle.select(carrier)
    local ok = turtle.place()
    if ok then
      log("Placed " .. name .. " (slot " .. carrier .. ", try " .. attempt .. "/" .. PLACE_TRIES .. ") in front (filter set)")
      return true
    end

    if attempt < PLACE_TRIES then
      log("Place " .. name .. " failed (try " .. attempt .. "/" .. PLACE_TRIES .. ") - retrying")
      sleep(PLACE_DELAY)
    end
  end

  -- Diagnostics: show what actually occupies the front spot
  local inspected, data = turtle.inspect()
  local frontName = (inspected and data and data.name) or "unknown"
  log("Place " .. name .. " failed " .. PLACE_TRIES .. " times - front block is " .. frontName)
  return false
end

local function round()
  -- An unfinished clearing always takes priority, even after a reboot
  if clearing then return resumeClear() end

  local have = countAll()
  if have == 0 then
    log("Turtle is empty - sleeping " .. SLEEP_IDLE .. "s")
    return "idle"
  end

  local hasItems, count, ok = topStatus()
  if not ok then
    log("No container above - cannot push items back, sleeping")
    return "idle"
  end

  if hasItems then
    log("Top container is not empty (" .. count .. " items) - sleeping " .. SLEEP_IDLE .. "s")
    return "blocked"
  end

  -- Top is empty: find the slot holding exactly ONE item and place it to
  -- the FRONT (the saw filter slot). The saw occupies that spot, so
  -- place() may report false; that is expected and ignored, because
  -- swapping the filter does not consume the item.
  local carrier = findSingleSlot()
  if not carrier then
    log("No single item in the turtle (need exactly 1 for the filter) - waiting")
    return "idle"
  end

  local det = turtle.getItemDetail(carrier)
  local name = det and det.name or "?"
  placeFilter(carrier, name)

  -- Re-check right before pushing: the top container may have received
  -- items in the meantime. Never push into a container that is not empty.
  local empty, reachable, tcount = topEmpty()
  if not reachable then
    log("Top container not reachable - keeping items inside, waiting")
    return "idle"
  end
  if not empty then
    setClearing(true)
    log("Top container got " .. tcount .. " items during the swap - not pushing, will clear later")
    return "blocked"
  end

  -- Then push everything up, leaving the turtle clean.
  -- Only the batch present right now is ours; anything that slips in
  -- during the push does NOT mark the clearing as unfinished.
  local snap = snapshotCounts()
  local moved = dropAllUp()
  local left = remainingOf(snap)
  if left > 0 then
    setClearing(true)
    log("Pushed " .. moved .. " items up, but " .. left .. " of this batch left inside - will finish clearing")
  else
    setClearing(false)
    log("Cleared -> " .. moved .. " items pushed into the top container")
    sleep(CLEAR_SETTLE)   -- safety pause after the turtle is emptied
  end
  return true
end

--------------------------------------------------------------------
-- Main loop
--------------------------------------------------------------------
local function run()
  log("Saw-filter turtle started")
  log("Front = filter spot | Top = return container | Idle sleep = " .. SLEEP_IDLE .. "s")

  fullWakeScan()
  log("Boot wake scan done")

  clearing = loadClearing()
  if clearing then
    log("Unfinished clearing found (items left inside) - clearing first")
  end

  local lastWake = os.clock()

  while true do
    -- Periodic light wake scan (no rotation, so the pose is kept)
    if os.clock() - lastWake >= WAKE_EVERY then
      lastWake = os.clock()
      wakeSides({ "front", "back", "left", "right" }, nil)
    end

    local ok, res = pcall(round)
    if not ok then
      log("Error: " .. tostring(res))
      sleep(2)
    elseif res == true then
      sleep(0.5)
    else
      sleep(SLEEP_IDLE)
    end
  end
end

-- Crash auto-restart
while true do
  local ok, err = pcall(run)
  if not ok then
    log("Program error: " .. tostring(err))
    log("Restarting in 5s...")
    sleep(5)
  end
end
