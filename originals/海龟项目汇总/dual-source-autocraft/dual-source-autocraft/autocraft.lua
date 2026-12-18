--[[
  Dual-source Auto-craft Turtle  autocraft.lua  (CC:Tweaked)
  ============================================================
  TWO material containers: one in FRONT of the turtle, one ABOVE it.
  Products are still dropped DOWN (below the turtle).

  - Learn mode: press E, put materials into the turtle's own 3x3
    crafting grid, press E again. If the craft fails, nothing moves.
  - After a successful learn the turtle asks for a batch limit
    (1-64), then it extracts one item from the FRONT container and
    one from the TOP container, reads their item IDs and auto-marks
    which container each ingredient comes from.
  - Then it starts auto-crafting: each ingredient is pulled from its
    marked source (front/top). If that source is short it re-routes
    to the other one automatically.
  - Redstone: any side with signal = stop (finish current craft
    then sleep), signal clears = resume. The wake scan keeps running
    while the machine is paused.
  - Adaptive polling: materials available = 1s, insufficient = 10s.
  - Rotating wake scan: every 30 s (and at boot) the turtle turns a full
    circle and switches on every neighbour turtle/computer that is off.
    Four turns restore the pose, and turning costs no fuel.
  - Front landmark: the block standing in FRONT is recorded on the first
    boot ("front_marker") and looked for again on every boot, so a chunk
    unload that interrupted a turn can never leave the turtle pulling
    materials from the wrong container.
  - New recipe overwrites the old one with same output; recipes with
    a duplicate ingredient signature are removed.
  - Requires Crafty Turtle. Wired modem recommended for precise
    slot extraction; falls back to suck()/suckUp() without one.
--]]

local RECIPES_FILE = "recipes.json"

-- Turtle craft grid slots (3x3)
local GRID = { 1, 2, 3, 5, 6, 7, 9, 10, 11 }
local GRID_SET = {}
for _, s in ipairs(GRID) do GRID_SET[s] = true end

-- Non-grid slots: 4,8,12,13,14,15,16 -- buffer / output
local OUTPUT_SLOT = 16
local MAX_STACK   = 64

-- The two material input containers
local SOURCES = { "front", "top" }
-- Slots used for the "extract one item to see what's in there" probe
local PROBE_SLOT = { front = 13, top = 14 }

-- E key codes: keys.e exists in CC:Tweaked, keep fallbacks for safety
local E_KEYS = {}
if type(keys) == "table" and keys.e then
  E_KEYS[keys.e] = true
else
  E_KEYS[18] = true
  E_KEYS[69] = true
end
local TOGGLE_COOLDOWN = 0.6   -- ignore repeated key events (key repeat)

local recipes   = {}   -- [outputName] = { ingredients={9}, output_count=n, batch_limit=n, source={9} }
local pushOK    = {}   -- [side] = pushItems works?
local selfName  = nil  -- turtle network name (false = no network)
local lastToggle = 0
local learnLock = false  -- failed learn left items in the grid: pause auto-craft

--------------------------------------------------------------------
-- Utils
--------------------------------------------------------------------
local function log(msg)
  if term.setTextColor then term.setTextColor(colors.lightGray) end
  print("[" .. os.date("%H:%M:%S") .. "] " .. tostring(msg))
end

local function sides() return { "front", "back", "left", "right", "top", "bottom" } end

local function redstoneActive()
  for _, s in ipairs(sides()) do
    if redstone.getInput(s) then return true end
  end
  return false
end

local function wrap(side)
  local ok, p = pcall(peripheral.wrap, side)
  if ok and p then return p end
  return nil
end

-- Move items to the given side ("front" / "top" / "bottom")
local function dropToSide(side, count)
  count = count or 64
  if side == "top" then return turtle.dropUp(count) end
  if side == "bottom" then return turtle.dropDown(count) end
  return turtle.drop(count)
end

-- Pull items from the given side
local function suckFromSide(side, count)
  count = count or 1
  if side == "top" then return turtle.suckUp(count) end
  return turtle.suck(count)
end

--------------------------------------------------------------------
-- Rotating neighbour wake-up
--
-- Every pose already exposes the four horizontal neighbours, but the scan
-- still walks around the turtle (four turns, so it ends exactly where it
-- started) because a neighbour can be hidden from one pose by an equipped
-- upgrade. Turning costs no fuel.
--
-- Because the turtle rotates, FRONT must be re-established afterwards.
-- That is what the landmark below is for.
--------------------------------------------------------------------
local MARKER_FILE = "front_marker"

local frontMarker = nil     -- block id of the FRONT container, learned once
local lastWake    = 0
local WAKE_EVERY  = 30

local function nowSeconds()
  return os.epoch("utc") / 1000
end

local function tryWakeSide(side, seen)
  if not peripheral.isPresent(side) then return end
  if not peripheral.hasType(side, "turtle")
     and not peripheral.hasType(side, "computer") then
    return
  end

  local p = wrap(side)
  if not p then return end
  if type(p.turnOn) ~= "function" and type(p.reboot) ~= "function" then return end

  local id, isOn = nil, nil
  if type(p.getID) == "function" then
    local ok, v = pcall(p.getID)
    if ok then id = v end
  end
  if type(p.isOn) == "function" then
    local ok, v = pcall(p.isOn)
    if ok then isOn = v end
  end

  if id ~= nil then
    if seen[id] then return end
    seen[id] = true
  end

  if isOn == true then return end

  local ok = false
  if type(p.turnOn) == "function" then ok = pcall(p.turnOn) end
  if not ok and type(p.reboot) == "function" then ok = pcall(p.reboot) end
  if ok then
    log("Wake: " .. side .. " turtle #" .. tostring(id) .. " turned on")
  end
end

local function wakeSides(seen)
  for _, side in ipairs({ "front", "back", "left", "right" }) do
    tryWakeSide(side, seen)
  end
end

-- Four turns walk a full circle, so the pose is restored.
local function wakeRotating()
  local seen = {}
  for _ = 1, 4 do
    wakeSides(seen)
    turtle.turnRight()
  end
end

local function wakeMaybe(force)
  local now = nowSeconds()
  if force or (now - lastWake) >= WAKE_EVERY then
    lastWake = now
    wakeRotating()
  end
end

--------------------------------------------------------------------
-- Front landmark
--
-- Rotating to wake the neighbours would be dangerous if a chunk unload
-- stopped the program half way round: the turtle would come back facing
-- the wrong way and pull materials from the wrong container. CC:Tweaked
-- cannot read the heading, so the block standing in FRONT is recorded on
-- the first boot ("front_marker") and searched for on every later boot.
--
--   1. scan the four horizontal poses, remembering block name + whether
--      the block is an inventory (the front side is a container)
--   2. find the poses holding the recorded block
--   3. turn right until it is in front again
--------------------------------------------------------------------
local function loadMarker()
  if not fs.exists(MARKER_FILE) then return end
  local f = fs.open(MARKER_FILE, "r")
  if not f then return end
  local raw = f.readAll(); f.close()
  local ok, t = pcall(textutils.unserialize, raw or "")
  if ok and type(t) == "table" and type(t.name) == "string" then
    frontMarker = t.name
  end
end

local function saveMarker()
  local f = fs.open(MARKER_FILE, "w")
  if not f then return end
  f.write(textutils.serialize({ name = frontMarker }))
  f.close()
end

-- Four turns bring the turtle back to the pose it started from.
local function scanPoses()
  local poses = {}
  for i = 0, 3 do
    local ok, data = turtle.inspect()
    local name = (ok and data) and data.name or nil
    if name == "minecraft:air" or name == "minecraft:cave_air"
       or name == "minecraft:void_air" then
      name = nil
    end
    local okInv, hasInv = pcall(peripheral.hasType, "front", "inventory")
    poses[i] = { name = name, inv = (okInv and hasInv) or false }
    turtle.turnRight()
  end
  return poses
end

local function recoverHeading()
  local poses = scanPoses()

  if not frontMarker then
    if not poses[0].name then
      log("Front is empty - no landmark recorded, keep an input container in front")
      return false
    end
    frontMarker = poses[0].name
    saveMarker()
    log("Front landmark recorded: " .. frontMarker)
    return true
  end

  local hits = {}
  for i = 0, 3 do
    if poses[i].name == frontMarker then hits[#hits + 1] = i end
  end

  if #hits == 0 then
    log("Front landmark " .. frontMarker .. " not found - heading NOT verified")
    log("Delete " .. MARKER_FILE .. " while facing the right way to re-record it")
    return false
  end

  local target = hits[1]
  if #hits > 1 then
    -- Several sides hold the same block: the front one is a container.
    local withInv = {}
    for _, i in ipairs(hits) do
      if poses[i].inv then withInv[#withInv + 1] = i end
    end
    if #withInv == 1 then
      target = withInv[1]
    else
      log("Front landmark is on " .. #hits .. " sides - using the first match")
    end
  end

  for _ = 1, target do turtle.turnRight() end

  if target == 0 then
    log("Heading OK (front landmark " .. frontMarker .. " in place)")
  else
    log("Heading corrected by " .. target .. " turn(s) using " .. frontMarker)
  end
  return true
end

local function countRecipes()
  local n = 0
  for _ in pairs(recipes) do n = n + 1 end
  return n
end

local function recipeSig(r)
  local parts = {}
  for i = 1, 9 do parts[i] = tostring(r.ingredients[i] or "nil") end
  return table.concat(parts, ",")
end

local function gridHasItems()
  for _, s in ipairs(GRID) do
    if turtle.getItemCount(s) > 0 then return true end
  end
  return false
end

-- Read the turtle's own 3x3 grid, return signature + ingredient names
local function gridSignature()
  local ing, any = {}, false
  for i = 1, 9 do
    local det = turtle.getItemDetail(GRID[i])
    if det and det.name then
      ing[i] = det.name
      any = true
    else
      ing[i] = "nil"
    end
  end
  if not any then return nil end
  return table.concat(ing, ","), ing
end

--------------------------------------------------------------------
-- Ask the player to input a batch limit (1-64) for a newly learned
-- recipe. Returns the validated number. Empty input = default 64.
--------------------------------------------------------------------
local function askBatchLimit(outName)
  print("")
  if term.setTextColor then term.setTextColor(colors.yellow) end
  print("Learned: " .. tostring(outName))
  print("Enter max items per craft (1-64, Enter = 64): ")
  if term.setTextColor then term.setTextColor(colors.white) end
  while true do
    local input = read()
    if input == nil then return 64 end
    input = input:gsub("^%s*(.-)%s*$", "%1")
    if input == "" then
      log("Batch limit set to 64 (default)")
      return 64
    end
    local n = tonumber(input)
    if n ~= nil and n >= 1 and n <= 64 then
      n = math.floor(n)
      log("Batch limit set to " .. n)
      return n
    end
    if term.setTextColor then term.setTextColor(colors.red) end
    print("Invalid input. Enter a number from 1 to 64: ")
    if term.setTextColor then term.setTextColor(colors.white) end
  end
end

--------------------------------------------------------------------
-- Recipe storage
--------------------------------------------------------------------
local function loadRecipes()
  if not fs.exists(RECIPES_FILE) then recipes = {} return end
  local f = fs.open(RECIPES_FILE, "r")
  if not f then recipes = {} return end
  local data = f.readAll(); f.close()
  local ok, t = pcall(textutils.unserializeJSON, data or "")
  recipes = (ok and type(t) == "table") and t or {}
end

local function saveRecipes()
  local f = fs.open(RECIPES_FILE, "w")
  if not f then return end
  f.write(textutils.serializeJSON(recipes))
  f.close()
end

--------------------------------------------------------------------
-- Network name / pushItems availability
--------------------------------------------------------------------
local function detectSelf()
  if selfName ~= nil then return selfName end
  if peripheral.find("modem") then
    selfName = "turtle_" .. tostring(os.getComputerID())
  else
    selfName = false
  end
  return selfName
end

local function canPush(side)
  if pushOK[side] ~= nil then return pushOK[side] end
  pushOK[side] = false
  local name = detectSelf()
  if not name then return false end
  local chest = wrap(side)
  if not chest then return false end
  local ok, list = pcall(chest.list)
  if not ok or type(list) ~= "table" then return false end
  local slot, it = next(list)
  if not it or (it.count or 0) == 0 then return false end

  local probe = PROBE_SLOT[side] or 15
  if turtle.getItemCount(probe) > 0 then turtle.select(probe); dropToSide(side, 64) end

  local ok2, mv = pcall(chest.pushItems, name, slot, 1, probe)
  if ok2 and type(mv) == "number" and mv > 0 then
    turtle.select(probe); dropToSide(side, 64)
    pushOK[side] = true
  elseif ok2 and mv == true then
    turtle.select(probe); dropToSide(side, 64)
    pushOK[side] = true
  end
  return pushOK[side]
end

local function listHas(list, name)
  for _, it in pairs(list or {}) do
    if it and it.name == name and (it.count or 0) > 0 then return true end
  end
  return false
end

--------------------------------------------------------------------
-- Container reading: combined stock of BOTH sources
--------------------------------------------------------------------
local function readStock()
  local stock = {}
  for _, side in ipairs(SOURCES) do
    local chest = wrap(side)
    if chest then
      local ok, list = pcall(chest.list)
      if ok and type(list) == "table" then
        for _, it in pairs(list) do
          if it and it.name then
            stock[it.name] = (stock[it.name] or 0) + (it.count or 0)
          end
        end
      end
    end
  end
  return stock
end

--------------------------------------------------------------------
-- Clear the turtle
--   non-grid slots (products) -> drop DOWN
--   grid residue               -> drop to its source side
--------------------------------------------------------------------
local function clearNonGridDown()
  for s = 1, 16 do
    if not GRID_SET[s] and turtle.getItemCount(s) > 0 then
      turtle.select(s); turtle.dropDown(64)
    end
  end
end

local function clearTurtleDown(src)
  src = src or {}
  clearNonGridDown()
  for i = 1, 9 do
    local s = GRID[i]
    if turtle.getItemCount(s) > 0 then
      turtle.select(s); dropToSide(src[i] or "top", 64)
    end
  end
  turtle.select(1)
end

-- Return everything (used on failure / shortage)
local function returnAll(src)
  src = src or {}
  clearNonGridDown()
  for i = 1, 9 do
    local s = GRID[i]
    if turtle.getItemCount(s) > 0 then
      turtle.select(s); dropToSide(src[i] or "top", 64)
    end
  end
  turtle.select(1)
end

--------------------------------------------------------------------
-- Gather one specific item into targetSlot, from a given side only
--------------------------------------------------------------------
local function gatherItem(itemName, count, targetSlot, side)
  local collected = 0
  local cur = turtle.getItemCount(targetSlot)
  if cur > 0 then
    local det = turtle.getItemDetail(targetSlot)
    if det and det.name == itemName then collected = cur end
  end
  if collected >= count then return collected end

  local chest = wrap(side)
  if not chest then return collected end

  -- Wired network: pushItems directly into the target slot
  if canPush(side) then
    local ok, list = pcall(chest.list)
    if ok and type(list) == "table" then
      for slot, it in pairs(list) do
        if collected >= count then break end
        if it and it.name == itemName and (it.count or 0) > 0 then
          local want = math.min(count - collected, it.count)
          local ok2, mv = pcall(chest.pushItems, selfName, slot, want, targetSlot)
          if ok2 and type(mv) == "number" then
            collected = collected + mv
          elseif ok2 and mv == true then
            collected = count
            break
          end
        end
      end
    end
    if collected >= count then return collected end
  end

  -- No network: suck straight into the target slot, wrong items go back
  local temp = nil
  for s = 1, 16 do
    if not GRID_SET[s] and s ~= targetSlot and turtle.getItemCount(s) == 0 then
      temp = s; break
    end
  end
  if not temp then return collected end

  local guard = 0
  while collected < count and guard < 256 do
    guard = guard + 1
    turtle.select(targetSlot)
    local before = turtle.getItemCount(targetSlot)
    if not suckFromSide(side, count - collected) then break end
    local after = turtle.getItemCount(targetSlot)
    if after <= before then break end

    local det = turtle.getItemDetail(targetSlot)
    if det and det.name == itemName then
      collected = after
    else
      turtle.select(targetSlot)
      turtle.transferTo(temp, 64)
      turtle.select(temp)
      dropToSide(side, 64)
    end
  end
  return collected
end

--------------------------------------------------------------------
-- Max batch for a recipe given combined stock
--------------------------------------------------------------------
local function maxBatch(recipe, stock)
  local need = {}
  for i = 1, 9 do
    local ing = recipe.ingredients[i]
    if ing and ing ~= "nil" then
      need[ing] = (need[ing] or 0) + 1
    end
  end
  local b = math.huge
  for ing, perCraft in pairs(need) do
    local possible = math.floor((stock[ing] or 0) / perCraft)
    if possible < b then b = possible end
  end
  if b == math.huge then b = 0 end
  local limit = tonumber(recipe.batch_limit) or MAX_STACK
  if limit < 1 then limit = 1 end
  if limit > MAX_STACK then limit = MAX_STACK end
  if b > limit then b = limit end
  return b
end

--------------------------------------------------------------------
-- Probe both input containers
--   1) really extract one item from FRONT and one from TOP
--   2) read both containers and auto-mark the source per ingredient
--------------------------------------------------------------------
local function freeNonGridSlot()
  for s = 1, 16 do
    if not GRID_SET[s] and s ~= OUTPUT_SLOT and turtle.getItemCount(s) == 0 then
      return s
    end
  end
  return nil
end

local function probeSources(ing)
  local seen, used = {}, {}

  for _, side in ipairs(SOURCES) do
    local ps = PROBE_SLOT[side]
    if turtle.getItemCount(ps) > 0 then
      turtle.select(ps); dropToSide(side, 64)
    end
    if turtle.getItemCount(ps) > 0 then ps = freeNonGridSlot() end

    if not ps then
      log("Probe " .. side .. ": no free slot to probe with")
    else
      used[side] = ps
      turtle.select(ps)
      local ok = suckFromSide(side, 1)
      local det = ok and turtle.getItemDetail(ps) or nil
      if det and det.name then
        seen[side] = det.name
        log("Probe " .. side .. ": extracted " .. det.name .. " x" .. (det.count or 1))
      else
        log("Probe " .. side .. ": nothing extracted (empty or no container)")
      end
    end
  end

  -- Read both containers so every ingredient can be mapped
  local lists = {}
  for _, side in ipairs(SOURCES) do
    local chest = wrap(side)
    local ok, l = false, nil
    if chest then ok, l = pcall(chest.list) end
    lists[side] = (ok and type(l) == "table") and l or {}
  end

  local source = {}
  for i = 1, 9 do
    local name = ing[i]
    if name and name ~= "nil" then
      local inFront = listHas(lists["front"], name)
      local inTop   = listHas(lists["top"], name)
      if inFront and not inTop then
        source[i] = "front"
      elseif inTop and not inFront then
        source[i] = "top"
      elseif inFront and inTop then
        source[i] = "front"          -- both have it: use front first
      elseif seen["front"] == name then
        source[i] = "front"
      elseif seen["top"] == name then
        source[i] = "top"
      else
        source[i] = "front"          -- unknown: try front, re-route later
      end
    end
  end

  -- Return the probe items back to their own container
  for _, side in ipairs(SOURCES) do
    local ps = used[side]
    if ps and turtle.getItemCount(ps) > 0 then
      turtle.select(ps); dropToSide(side, 64)
    end
  end
  turtle.select(1)

  return source
end

--------------------------------------------------------------------
-- Execute one craft (batch times)
--   Products drop DOWN, residue returns to its source side
--------------------------------------------------------------------
local function doCraft(recipe, batch)
  local src = recipe.source or {}
  clearTurtleDown(src)

  -- Group grid slots by ingredient
  local slotsFor = {}
  for i = 1, 9 do
    local ing = recipe.ingredients[i]
    if ing and ing ~= "nil" then
      slotsFor[ing] = slotsFor[ing] or {}
      table.insert(slotsFor[ing], i)
    end
  end

  -- Gather each ingredient into its grid slot BY ITS MARKED SOURCE
  for ing, idxs in pairs(slotsFor) do
    for _, i in ipairs(idxs) do
      local side = src[i] or "front"
      local got = gatherItem(ing, batch, GRID[i], side)

      if got < batch then
        -- Marked source is short: re-route to the other container
        for _, alt in ipairs(SOURCES) do
          if alt ~= side and got < batch then
            local g2 = gatherItem(ing, batch, GRID[i], alt)
            if g2 > got then
              log("Source reroute: " .. ing .. " " .. side .. " -> " .. alt)
              src[i] = alt
              got = g2
            end
          end
        end
      end

      if got < batch then
        log("Not enough materials: " .. ing .. " need " .. batch .. " got " .. got)
        returnAll(src)
        return false, 0
      end
    end
  end

  -- Craft (all non-grid slots must be empty beforehand)
  turtle.select(OUTPUT_SLOT)
  turtle.craft(batch)
  local produced = false
  for _, s in ipairs({ 4, 8, 12, 13, 14, 15, 16 }) do
    if turtle.getItemCount(s) > 0 then produced = true; break end
  end
  if not produced then
    returnAll(src)
    return false, 0
  end

  -- Products drop DOWN, grid residue back to its source side
  clearTurtleDown(src)
  return true, batch * (recipe.output_count or 1)
end

--------------------------------------------------------------------
-- Craft round: iterate all recipes
--------------------------------------------------------------------
local function craftRound()
  -- A failed learn left items inside the turtle: do not move them.
  if learnLock then
    if gridHasItems() then
      log("Learn failed - clear the turtle's 3x3 grid to resume crafting")
      return 0
    end
    learnLock = false
    log("Turtle grid cleared - resuming crafting")
  end

  local anyChest = false
  for _, side in ipairs(SOURCES) do
    if wrap(side) then anyChest = true end
  end
  if not anyChest then
    log("No input container found on front or top!")
    return 0
  end

  local stock = readStock()
  local crafted = 0
  local waiting = {}

  for outName, recipe in pairs(recipes) do
    if redstoneActive() then break end
    if type(recipe) == "table" and recipe.ingredients then
      local b = maxBatch(recipe, stock)
      if b >= 1 then
        local ok, n = doCraft(recipe, b)
        if ok then
          crafted = crafted + (n or b)
          stock = readStock()
          log("Crafted " .. outName .. " x" .. (n or b))
        end
      else
        local parts = {}
        local need = {}
        for i = 1, 9 do
          local ing = recipe.ingredients[i]
          if ing and ing ~= "nil" then
            need[ing] = (need[ing] or 0) + 1
          end
        end
        for ing, perCraft in pairs(need) do
          local have = stock[ing] or 0
          parts[#parts + 1] = ing .. " " .. have .. "/" .. perCraft
        end
        waiting[#waiting + 1] = outName .. " (need: " .. table.concat(parts, ", ") .. ")"
      end
    end
  end

  if crafted == 0 and #waiting > 0 then
    log("Waiting for materials: " .. table.concat(waiting, "; "))
  elseif crafted == 0 and #waiting == 0 and countRecipes() > 0 then
    log("Both input containers empty - put materials in front/top chest")
  end

  return crafted
end

--------------------------------------------------------------------
-- Learn: materials placed directly inside the turtle's grid
-- Craft once; on success ask batch limit, probe sources, save.
-- On failure: move nothing.
--------------------------------------------------------------------
local function learnFromTurtle()
  local sig, ing = gridSignature()
  if not sig then
    log("Craft failed: turtle 3x3 grid is empty")
    return false
  end

  -- turtle.craft needs every non-grid slot empty
  clearNonGridDown()
  if turtle.getItemCount(OUTPUT_SLOT) > 0 then
    log("Craft failed: clear the non-grid slots first (items left untouched)")
    return false
  end

  log("Crafting...")
  turtle.select(OUTPUT_SLOT)
  local ok, err = pcall(turtle.craft, 1)
  if not ok then
    log("Craft failed: " .. tostring(err) .. " (items left untouched)")
    return false
  end

  -- Find the output in a non-grid slot
  local out = nil
  for _, s in ipairs({ 4, 8, 12, 13, 14, 15, 16 }) do
    local det = turtle.getItemDetail(s)
    if det and det.name then out = det; break end
  end
  if not out then
    log("Craft failed: no output produced (items left untouched)")
    return false
  end

  -- Step 1: batch limit
  local batchLimit = askBatchLimit(out.name)

  -- Step 2: extract one item from FRONT and one from TOP, then
  -- auto-mark the source of every ingredient
  clearNonGridDown()   -- learning product goes DOWN, keeps probe slots clean
  log("Probing inputs: extracting one item from front and top...")
  local source = probeSources(ing)
  log("Source map:")
  for i = 1, 9 do
    if ing[i] ~= "nil" then
      log("  grid " .. i .. ": " .. ing[i] .. " <- " .. (source[i] or "front"))
    end
  end

  -- New recipe overwrites same-output old, delete same-signature old
  for outName, r in pairs(recipes) do
    if type(r) == "table" and r.ingredients and recipeSig(r) == sig then
      recipes[outName] = nil
    end
  end

  recipes[out.name] = {
    ingredients = ing,
    output_count = out.count or 1,
    batch_limit = batchLimit,
    source = source
  }
  saveRecipes()
  log("Learned recipe -> " .. out.name .. " x" .. (out.count or 1)
      .. "  (batch limit " .. batchLimit .. ", " .. countRecipes() .. " recipes total)")

  -- Learning products drop DOWN, residue back to its source side
  clearTurtleDown(source)
  return true
end

--------------------------------------------------------------------
-- Event waiting: returns "timer" / "redstone" / "key" (E pressed)
--------------------------------------------------------------------
local function waitEvent(sec, allowKey)
  local timer = nil
  if sec and sec > 0 then timer = os.startTimer(sec) end
  while true do
    local ev = { os.pullEvent() }
    local t = ev[1]
    if t == "timer" and timer and ev[2] == timer then return "timer" end
    if t == "redstone" then return "redstone" end
    if allowKey and t == "key" and E_KEYS[ev[2]] then
      local now = os.clock()
      if now - lastToggle >= TOGGLE_COOLDOWN then
        lastToggle = now
        return "key"
      end
    end
  end
end

--------------------------------------------------------------------
-- Learn session: E starts it, E ends it
--------------------------------------------------------------------
local function learningSession()
  if term.setTextColor then term.setTextColor(colors.yellow) end
  print("")
  print("===== LEARN MODE ON =====")
  print("Put materials into the turtle's 3x3 crafting grid")
  print("(pattern must match the recipe), then press E again.")
  if term.setTextColor then term.setTextColor(colors.lightGray) end

  while true do
    local r = waitEvent(0.5, true)
    if r == "key" then break end
  end

  if term.setTextColor then term.setTextColor(colors.yellow) end
  print("===== LEARN MODE OFF =====")
  if term.setTextColor then term.setTextColor(colors.lightGray) end

  local ok = learnFromTurtle()
  if ok then
    learnLock = false
  elseif gridHasItems() then
    -- Do not move the player's items; pause auto-craft until cleared
    learnLock = true
    log("Items left in the turtle. Remove them or press E to retry.")
  end
  return ok
end

--------------------------------------------------------------------
-- Main loop
--------------------------------------------------------------------
local function run()
  loadRecipes()
  loadMarker()
  wakeMaybe(true)
  recoverHeading()
  log("Dual-source auto-craft turtle started | " .. countRecipes() .. " recipes loaded")
  log("Front + Top = materials  Bottom = products  Redstone = stop")
  log("Press E to learn (materials in turtle grid), E again to finish")

  local interval = 1
  while true do
    -- Rotating wake scan every 30 s keeps the neighbours running
    wakeMaybe(false)

    -- Redstone gate: stop between crafts, resume when the signal is gone.
    -- The wake scan keeps running while the machine is paused.
    if redstoneActive() then
      log("Redstone stop (current craft finished) - waiting for signal to clear")
      while redstoneActive() do
        wakeMaybe(false)
        waitEvent(0.5, false)
      end
      log("Redstone cleared - resuming")
    end

    local ev = waitEvent(interval, true)

    if ev == "key" then
      local ok, err = pcall(learningSession)
      if not ok then log("Learn error: " .. tostring(err)) end
      interval = 1
    elseif ev == "timer" then
      local ok, crafted = pcall(craftRound)
      if not ok then
        log("Craft error: " .. tostring(crafted))
        crafted = 0
      end
      if type(crafted) == "number" and crafted > 0 then
        interval = 1
      else
        interval = 10
      end
    end
    -- ev == "redstone": loop back to the gate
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
