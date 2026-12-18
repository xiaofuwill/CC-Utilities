--[[
  Auto-craft Turtle  autocraft.lua  (CC:Tweaked / ComputerCraft)
  ============================================================
  - Top barrel: learn recipes. Place materials in center 9 slots,
    turtle sucks them up, crafts, records recipe. New recipe
    overwrites old one with same output; duplicate-signature
    recipes are deleted.
  - Front container: material input. Turtle extracts matching
    items, crafts, then drops products DOWN (below the turtle).
  - Bottom container: product output.
  - Redstone: any side with signal = stop (finish current craft
    then sleep), signal clears = resume.
  - Adaptive polling: materials available = 1s, insufficient = 10s.
  - After learning a recipe, the turtle asks for a batch limit
    (1-64) — the max items it extracts/crafts at once per recipe.
  - Requires Crafty Turtle. Wired modem recommended for precise
    slot extraction; falls back to suck() without one.
--]]

local RECIPES_FILE = "recipes.json"

-- Turtle craft grid slots (3x3)
local GRID = { 1, 2, 3, 5, 6, 7, 9, 10, 11 }
local GRID_SET = {}
for _, s in ipairs(GRID) do GRID_SET[s] = true end

-- 27-slot barrel center 9 slots (3x3 center)
local BARREL_CENTER = { 4, 5, 6, 13, 14, 15, 22, 23, 24 }

-- Non-grid slots: 4,8,12,13,14,15,16 -- buffer / output
local OUTPUT_SLOT = 16
local MAX_STACK  = 64

local recipes = {}          -- [outputName] = { ingredients = {9}, output_count = n }
local lastLearnSig = nil
local selfName    = nil     -- turtle network name (nil=unknown, false=no network)
local usePush     = nil     -- use pushItems path?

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
  local chest = wrap("front")
  if not chest then return false end
  local ok, list = pcall(chest.list)
  if not ok or type(list) ~= "table" then return false end
  local slot, it = next(list)
  if not it or (it.count or 0) == 0 then return false end
  local ok2, mv = pcall(chest.pushItems, name, slot, 1, OUTPUT_SLOT)
  if ok2 and mv and mv > 0 then
    turtle.select(OUTPUT_SLOT); turtle.drop(64)   -- return to front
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
-- Clear turtle: products go DOWN, other items go to FRONT
--------------------------------------------------------------------
local function clearTurtleDown()
  -- Non-grid slots (products) -> drop DOWN
  for s = 1, 16 do
    if not GRID_SET[s] and turtle.getItemCount(s) > 0 then
      turtle.select(s); turtle.dropDown(64)
    end
  end
  -- Grid slots (residue materials) -> drop to FRONT
  for _, s in ipairs(GRID) do
    if turtle.getItemCount(s) > 0 then
      turtle.select(s); turtle.drop(64)
    end
  end
  turtle.select(1)
end

-- Return everything to front (used on failure / shortage)
local function returnAllToFront()
  for s = 1, 16 do
    if turtle.getItemCount(s) > 0 then
      turtle.select(s); turtle.drop(64)
    end
  end
  turtle.select(1)
end

--------------------------------------------------------------------
-- Gather item directly into targetSlot (no caching)
-- Network: pushItems to exact slot
-- No network: select target slot and suck, bypass wrong items via
--   a single temp slot
--------------------------------------------------------------------
local function gatherItem(itemName, count, targetSlot)
  local chest = wrap("front")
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
          local _, mv = pcall(chest.pushItems, selfName, slot, want, targetSlot)
          if mv then collected = collected + mv end
        end
      end
    end
    return collected
  end

  -- No network: suck directly into target slot
  -- Find a spare non-grid slot as temp buffer for wrong items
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
    if not turtle.suck(count - collected) then break end
    local after = turtle.getItemCount(targetSlot)
    if after <= before then break end  -- nothing landed in target

    local det = turtle.getItemDetail(targetSlot)
    if det and det.name == itemName then
      collected = after
    else
      -- Wrong item landed in target slot, move it to temp and drop back
      turtle.select(targetSlot)
      turtle.transferTo(temp, 64)
      turtle.select(temp)
      turtle.drop(64)
    end
  end
  return collected
end

--------------------------------------------------------------------
-- Max batch for a recipe given stock (capped at MAX_STACK)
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
-- Products drop DOWN, residue returns to FRONT
--------------------------------------------------------------------
local function doCraft(recipe, batch)
  -- Clear turtle first (products down, residue front)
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
        returnAllToFront()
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
    returnAllToFront()
    return false, 0
  end

  -- Products drop DOWN, grid residue to FRONT
  clearTurtleDown()
  return true, batch * (recipe.output_count or 1)
end

--------------------------------------------------------------------
-- Craft round: iterate all recipes
--------------------------------------------------------------------
local function craftRound()
  local chest = wrap("front")
  if not chest then
    log("No front container found!")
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
    log("Front container empty - put materials in front chest")
  end

  return crafted
end

--------------------------------------------------------------------
-- Learn recipe (top barrel center 9 slots)
-- Learning products also drop DOWN
--------------------------------------------------------------------
local function barrelCenterItems()
  local barrel = wrap("top")
  if not barrel or not barrel.list then return nil, nil end
  local ok, list = pcall(barrel.list)
  if not ok or type(list) ~= "table" then return nil, nil end
  local items, any = {}, false
  for i = 1, 9 do
    local it = list[BARREL_CENTER[i]]
    if it and it.name then
      items[i] = { name = it.name, count = it.count or 0 }
      any = true
    else
      items[i] = nil
    end
  end
  if not any then return nil, barrel end
  return items, barrel
end

local function learnRecipe()
  local items, barrel = barrelCenterItems()
  if not items then lastLearnSig = nil; return false end

  local ing = {}
  for i = 1, 9 do ing[i] = items[i] and items[i].name or "nil" end
  local sig = table.concat(ing, ",")
  if sig == lastLearnSig then return false end

  log("Learning recipe...")
  clearTurtleDown()

  -- Suck barrel center 9 slots into turtle grid
  if validatePush() then
    for i = 1, 9 do
      if items[i] then
        pcall(barrel.pushItems, selfName, BARREL_CENTER[i], items[i].count, GRID[i])
      end
    end
  else
    for i = 1, 9 do
      if items[i] then
        turtle.select(GRID[i])
        turtle.suckUp(items[i].count)
      end
    end
  end

  turtle.select(OUTPUT_SLOT)
  turtle.craft(1)

  -- Find output in non-grid slots
  local out = nil
  for _, s in ipairs({ 4, 8, 12, 13, 14, 15, 16 }) do
    local det = turtle.getItemDetail(s)
    if det and det.name then out = det; break end
  end
  if not out then
    log("Learning failed: cannot craft or no output found")
    returnAllToFront()
    lastLearnSig = sig
    return false
  end

  -- Record: new recipe overwrites same-output old, delete same-signature old
  for outName, r in pairs(recipes) do
    if type(r) == "table" and recipeSig(r) == sig then recipes[outName] = nil end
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

  -- Learning products drop DOWN
  clearTurtleDown()
  lastLearnSig = sig
  return true
end

--------------------------------------------------------------------
-- Sleep with redstone wake
--------------------------------------------------------------------
local function sleepWatch(sec)
  local timer = os.startTimer(sec)
  while true do
    local ev = { os.pullEvent() }
    if ev[1] == "timer" and ev[2] == timer then return end
    if ev[1] == "redstone" then return end
  end
end

--------------------------------------------------------------------
-- Main loop
--------------------------------------------------------------------
local function run()
  loadRecipes()
  log("Auto-craft turtle started | " .. countRecipes() .. " recipes loaded")
  log("Top barrel = learn  Front = materials  Bottom = products  Redstone = stop")

  local interval = 1
  while true do
    -- Redstone gate
    while redstoneActive() do
      log("Redstone stop (waiting for signal to clear)...")
      os.pullEvent("redstone")
    end

    -- Learn first
    pcall(learnRecipe)

    -- Craft
    local ok, crafted = pcall(craftRound)
    if not ok then
      log("Craft error: " .. tostring(crafted))
      crafted = 0
    end

    if crafted > 0 then
      interval = 1
    else
      interval = 10
    end

    sleepWatch(interval)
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
