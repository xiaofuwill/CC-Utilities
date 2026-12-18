--[[
  Auto-craft Turtle  autocraft.lua  (CC:Tweaked / ComputerCraft)
  ============================================================
  - Learn mode (no barrel needed!): press E to enter learn mode,
    put materials directly into the turtle's 3x3 crafting grid,
    press E again to craft and record the recipe. If the craft
    fails the items are left untouched.
  - After a successful learn, the turtle asks for a batch limit
    (1-64) - the max items it extracts/crafts at once per recipe.
  - TOP container: material input (turtle pulls items UP with
    pushItems/suckUp). Turtle crafts, then drops products DOWN
    (below the turtle).
  - Bottom container: product output.
  - Redstone: any side with signal = stop (finish current craft
    then sleep), signal clears = resume.
  - Adaptive polling: materials available = 1s, insufficient = 10s.
  - On boot the turtle wakes (turns on) the computer/turtle sitting on
    its RIGHT side, and re-checks it every 30 seconds.
  - New recipe overwrites old one with same output; recipes with
    a duplicate ingredient signature are removed.
  - Requires Crafty Turtle. Wired modem recommended for precise
    slot extraction; falls back to suckUp() without one.
--]]

local RECIPES_FILE = "recipes.json"

-- Turtle craft grid slots (3x3)
local GRID = { 1, 2, 3, 5, 6, 7, 9, 10, 11 }
local GRID_SET = {}
for _, s in ipairs(GRID) do GRID_SET[s] = true end

-- Non-grid slots: 4,8,12,13,14,15,16 -- buffer / output
local OUTPUT_SLOT = 16
local MAX_STACK  = 64

-- E key codes: keys.e exists in CC:Tweaked, keep fallbacks for safety
local E_KEYS = {}
if type(keys) == "table" and keys.e then
  E_KEYS[keys.e] = true
else
  E_KEYS[18] = true
  E_KEYS[69] = true
end
local TOGGLE_COOLDOWN = 0.6   -- ignore repeated key events (key repeat)

local recipes = {}          -- [outputName] = { ingredients = {9}, output_count = n, batch_limit = n }
local selfName    = nil     -- turtle network name (nil=unknown, false=no network)
local usePush     = nil     -- use pushItems path?
local lastToggle  = 0       -- last E toggle timestamp
local learnLock   = false   -- failed learn left items in the grid: pause auto-craft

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

--------------------------------------------------------------------
-- Wake the turtle / computer sitting on our RIGHT side.
-- CC:Tweaked exposes adjacent computers as the "computer" peripheral
-- with isOn() / turnOn() / reboot() / getID().
--------------------------------------------------------------------
local function wakeRight(quiet)
  local p = wrap("right")
  if not p then
    if not quiet then log("Wake: nothing on the right side") end
    return false
  end
  if type(p.turnOn) ~= "function" and type(p.reboot) ~= "function" then
    if not quiet then log("Wake: right side is not a computer/turtle") end
    return false
  end

  local id, isOn = nil, nil
  if type(p.getID) == "function" then
    local ok, v = pcall(p.getID)
    if ok then id = v end
  end
  if type(p.isOn) == "function" then
    local ok, v = pcall(p.isOn)
    if ok then isOn = v end
  end

  if isOn == true then
    if not quiet then log("Wake: right turtle #" .. tostring(id) .. " is already on") end
    return true
  end

  local ok = false
  if type(p.turnOn) == "function" then
    ok = pcall(p.turnOn)
  end
  if not ok and type(p.reboot) == "function" then
    ok = pcall(p.reboot)
  end

  if ok then
    log("Wake: right turtle #" .. tostring(id) .. " turned on")
    return true
  end
  if not quiet then log("Wake: failed to turn on the right turtle") end
  return false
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
    if input == nil then return 64 end  -- EOF, use default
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

local function validatePush()
  if usePush ~= nil then return usePush end
  usePush = false
  local name = detectSelf()
  if not name then return false end
  local chest = wrap("top")
  if not chest then return false end
  local ok, list = pcall(chest.list)
  if not ok or type(list) ~= "table" then return false end
  local slot, it = next(list)
  if not it or (it.count or 0) == 0 then return false end
  local ok2, mv = pcall(chest.pushItems, name, slot, 1, OUTPUT_SLOT)
  if ok2 and type(mv) == "number" and mv > 0 then
    turtle.select(OUTPUT_SLOT); turtle.dropUp(64)   -- return to top chest
    usePush = true
  end
  return usePush
end

--------------------------------------------------------------------
-- Container reading
--------------------------------------------------------------------
local function readStock(chest)
  local stock = {}
  if not chest then return stock end
  local ok, list = pcall(chest.list)
  if not ok or type(list) ~= "table" then return stock end
  for _, it in pairs(list) do
    if it and it.name then
      stock[it.name] = (stock[it.name] or 0) + (it.count or 0)
    end
  end
  return stock
end

--------------------------------------------------------------------
-- Clear turtle: products go DOWN, residue materials go UP to the top
--------------------------------------------------------------------
local function clearTurtleDown()
  -- Non-grid slots (products) -> drop DOWN
  for s = 1, 16 do
    if not GRID_SET[s] and turtle.getItemCount(s) > 0 then
      turtle.select(s); turtle.dropDown(64)
    end
  end
  -- Grid slots (residue materials) -> drop to TOP
  for _, s in ipairs(GRID) do
    if turtle.getItemCount(s) > 0 then
      turtle.select(s); turtle.dropUp(64)
    end
  end
  turtle.select(1)
end

-- Return everything to the top chest (used on failure / shortage)
local function returnAllToTop()
  for s = 1, 16 do
    if turtle.getItemCount(s) > 0 then
      turtle.select(s); turtle.dropUp(64)
    end
  end
  turtle.select(1)
end

--------------------------------------------------------------------
-- Gather specific item into targetSlot (filtered extraction)
--------------------------------------------------------------------
local function gatherItem(itemName, count, targetSlot)
  local chest = wrap("top")
  if not chest then return 0 end

  -- Already have some in target slot?
  local collected = 0
  local cur = turtle.getItemCount(targetSlot)
  if cur > 0 then
    local det = turtle.getItemDetail(targetSlot)
    if det and det.name == itemName then collected = cur end
  end
  if collected >= count then return collected end

  -- Wired network: pushItems directly to targetSlot
  if validatePush() then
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
    return collected
  end

  -- No network: suck directly into target slot, wrong items via temp slot
  local temp = nil
  for s = 1, 16 do
    if not GRID_SET[s] and s ~= targetSlot and turtle.getItemCount(s) == 0 then
      temp = s; break
    end
  end

  local guard = 0
  while collected < count and guard < 256 do
    guard = guard + 1
    turtle.select(targetSlot)
    local before = turtle.getItemCount(targetSlot)
    if not turtle.suckUp(count - collected) then break end
    local after = turtle.getItemCount(targetSlot)
    if after <= before then break end  -- nothing landed in target

    local det = turtle.getItemDetail(targetSlot)
    if det and det.name == itemName then
      collected = after
    else
      -- Wrong item landed, move to temp and drop back up
      turtle.select(targetSlot)
      turtle.transferTo(temp, 64)
      turtle.select(temp)
      turtle.dropUp(64)
    end
  end
  return collected
end

--------------------------------------------------------------------
-- Max batch for a recipe given stock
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
  -- Cap by the recipe's batch_limit (1-64), default 64 for old recipes
  local limit = tonumber(recipe.batch_limit) or MAX_STACK
  if limit < 1 then limit = 1 end
  if limit > MAX_STACK then limit = MAX_STACK end
  if b > limit then b = limit end
  return b
end

--------------------------------------------------------------------
-- Execute one craft (batch times)
-- Products drop DOWN, residue returns UP to the top chest
--------------------------------------------------------------------
local function doCraft(recipe, batch)
  -- Clear turtle first (products down, residue up to top chest)
  clearTurtleDown()

  -- Group grid slots by ingredient
  local slotsFor = {}
  for i = 1, 9 do
    local ing = recipe.ingredients[i]
    if ing and ing ~= "nil" then
      slotsFor[ing] = slotsFor[ing] or {}
      table.insert(slotsFor[ing], GRID[i])
    end
  end

  -- Gather each ingredient directly into its grid slot
  for ing, gslots in pairs(slotsFor) do
    for _, gs in ipairs(gslots) do
      local got = gatherItem(ing, batch, gs)
      if got < batch then
        log("Not enough materials: " .. ing .. " need " .. batch .. " got " .. got)
        returnAllToTop()
        return false, 0
      end
    end
  end

  -- Craft
  turtle.select(OUTPUT_SLOT)
  turtle.craft(batch)
  local produced = false
  for _, s in ipairs({ 4, 8, 12, 13, 14, 15, 16 }) do
    if turtle.getItemCount(s) > 0 then produced = true break end
  end
  if not produced then
    returnAllToTop()
    return false, 0
  end

  -- Products drop DOWN, grid residue to TOP
  clearTurtleDown()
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

  local chest = wrap("top")
  if not chest then
    log("No top container found!")
    return 0
  end
  local stock = readStock(chest)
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
          stock = readStock(chest)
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
    log("Top container empty - put materials in the chest above")
  end

  return crafted
end

--------------------------------------------------------------------
-- Learn: materials are placed directly inside the turtle's grid
-- Craft once; on success record recipe. On failure move nothing.
--------------------------------------------------------------------
local function learnFromTurtle()
  local sig, ing = gridSignature()
  if not sig then
    log("Craft failed: turtle 3x3 grid is empty")
    return false
  end

  log("Crafting...")
  turtle.select(OUTPUT_SLOT)
  local ok, err = pcall(turtle.craft, 1)
  if not ok then
    log("Craft failed: " .. tostring(err) .. " (items left untouched)")
    return false
  end

  -- Find output in non-grid slots
  local out = nil
  for _, s in ipairs({ 4, 8, 12, 13, 14, 15, 16 }) do
    local det = turtle.getItemDetail(s)
    if det and det.name then out = det; break end
  end
  if not out then
    log("Craft failed: no output produced (items left untouched)")
    return false
  end

  -- New recipe overwrites same-output old, delete same-signature old
  for outName, r in pairs(recipes) do
    if type(r) == "table" and r.ingredients and recipeSig(r) == sig then
      recipes[outName] = nil
    end
  end

  -- Ask player for max items per craft (1-64)
  local batchLimit = askBatchLimit(out.name)

  recipes[out.name] = {
    ingredients = ing,
    output_count = out.count or 1,
    batch_limit = batchLimit
  }
  saveRecipes()
  log("Learned recipe -> " .. out.name .. " x" .. (out.count or 1)
      .. "  (batch limit " .. batchLimit .. ", " .. countRecipes() .. " recipes total)")

  -- Learning products drop DOWN, residue to FRONT
  clearTurtleDown()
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

  -- Blink a hint while waiting for the second E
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
  -- Wake the turtle on our right side on every boot
  wakeRight(false)
  log("Auto-craft turtle started | " .. countRecipes() .. " recipes loaded")
  log("Top = materials  Bottom = products  Redstone = stop")
  log("Press E to learn (materials in turtle grid), E again to finish")

  local interval = 1
  local wakeCheck = os.clock()
  while true do
    -- Wake the right neighbour again if it was turned off (every 30s, silent)
    if os.clock() - wakeCheck >= 30 then
      wakeCheck = os.clock()
      wakeRight(true)
    end
    -- Redstone gate
    if redstoneActive() then
      log("Redstone stop (waiting for signal to clear)...")
      while redstoneActive() do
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
