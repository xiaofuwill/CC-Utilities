-- Benchmark: peripheral traffic of the Aegis optStore algorithm versus SmartSorter.
-- Both run against the same freshly built storage wall; the metric is peripheral
-- calls, because every call is a game-tick/network round trip on a real server.

local mock = dofile(TEST_ROOT .. "/mock_cc.lua")
mock.install()
_G.SORT_NO_MAIN = true
local src = assert(io.open(SORT_FILE, "r")):read("*a")
local loader = loadstring or load
local S = assert(loader(src, "@sort.lua"))()

local CHESTS = 18
local SIZE = 27
local KINDS = {
  { name = "minecraft:iron_ingot", max = 64 },
  { name = "minecraft:gold_ingot", max = 64 },
  { name = "minecraft:stone", max = 64 },
  { name = "minecraft:coal", max = 64 },
  { name = "minecraft:redstone", max = 64 },
  { name = "minecraft:apple", max = 64 },
  { name = "minecraft:snowball", max = 16 },
  { name = "minecraft:ender_pearl", max = 16 },
  { name = "minecraft:diamond_pickaxe", max = 1 },
  { name = "minecraft:oak_log", max = 64 },
  { name = "minecraft:cobblestone", max = 64 },
  { name = "minecraft:copper_ingot", max = 64 },
  { name = "minecraft:glass", max = 64 },
  { name = "minecraft:torch", max = 64 },
  { name = "minecraft:bread", max = 64 },
  { name = "minecraft:wheat", max = 64 },
  { name = "minecraft:bone", max = 64 },
  { name = "minecraft:string", max = 64 },
  { name = "minecraft:slime_ball", max = 64 },
  { name = "minecraft:gunpowder", max = 64 },
  { name = "minecraft:egg", max = 16 },
  { name = "minecraft:ink_sac", max = 64 },
  { name = "minecraft:diamond", max = 64 },
  { name = "minecraft:emerald", max = 64 },
}

local function clearFiles()
  for _, f in ipairs({ S.CONFIG_FILE, S.STATE_FILE, S.REPORT_FILE }) do os.remove(f) end
end

local function buildWall()
  mock.reset()
  clearFiles()
  math.randomseed(777)
  local slots, total = {}, 0
  for c = 1, CHESTS do slots[c] = {} end
  for _, k in ipairs(KINDS) do
    local stacks = math.random(3, 8)
    for _ = 1, stacks do
      local c = math.random(1, CHESTS)
      local s = math.random(1, SIZE)
      if not slots[c][s] then
        local count = math.random(1, k.max)
        slots[c][s] = { name = k.name, count = count, max = k.max }
        total = total + count
      end
    end
  end
  for c = 1, CHESTS do
    local items = {}
    for s, it in pairs(slots[c]) do
      items[#items + 1] = { slot = s, name = it.name, count = it.count, max = it.max }
    end
    mock.add("minecraft:chest_" .. c, SIZE, items)
  end
  return total
end

local function zeroCalls()
  for k in pairs(mock.calls) do mock.calls[k] = 0 end
end

local function totalCalls()
  local n = 0
  for _, v in pairs(mock.calls) do n = n + v end
  return n
end

local function maxSpread()
  local worst = 0
  for _, k in ipairs(KINDS) do
    local n = mock.chestsWith(k.name)
    if n > worst then worst = n end
  end
  return worst
end

local function totalsAll()
  local n = 0
  for _, k in ipairs(KINDS) do n = n + mock.total(k.name) end
  return n
end

-- A.E.G.I.S. computer/20_storage/20_0_inventory.lua -> optStore (port)
local function aegisOptStore()
  mock.allowAutoSlot = true
  local names = {}
  for name in pairs(mock.chests) do names[#names + 1] = name end
  table.sort(names)

  -- phase 1: pack inside each chest
  for _, nm in ipairs(names) do
    local p = peripheral.wrap(nm)
    local list = p.list()
    local byName = {}
    for slot, it in pairs(list) do
      local g = byName[it.name] or {}
      byName[it.name] = g
      g[#g + 1] = slot
    end
    for _, slots in pairs(byName) do
      table.sort(slots)
      local target = slots[1]
      for i = 2, #slots do
        local moved = p.pushItems(nm, slots[i], 64, target)
        if moved == 0 then target = slots[i] end
      end
    end
  end

  -- phase 2: one full scan, choose the chest holding most of each item, then
  -- move every other stack with a fresh getItemDetail before each push
  local scan = {}
  for _, nm in ipairs(names) do scan[nm] = peripheral.wrap(nm).list() end
  local perItem = {}
  for _, nm in ipairs(names) do
    local sums = {}
    for _, it in pairs(scan[nm]) do sums[it.name] = (sums[it.name] or 0) + it.count end
    for itemName, count in pairs(sums) do
      local e = perItem[itemName]
      if not e then e = { best = nil, bestCount = 0 }; perItem[itemName] = e end
      if count > e.bestCount then e.bestCount = count; e.best = nm end
    end
  end
  for _, nm in ipairs(names) do
    local p = peripheral.wrap(nm)
    for slot, it in pairs(scan[nm]) do
      local e = perItem[it.name]
      if e and e.best ~= nm then
        local det = p.getItemDetail(slot)
        if det then peripheral.wrap(e.best).pushItems(nm, slot, det.count) end
      end
    end
  end
end

local function runCase(label, fn, keepWall)
  mock.allowAutoSlot = false
  local total = keepWall and mock.total() or buildWall()
  zeroCalls()
  local t0 = os.clock()
  fn()
  local dt = (os.clock() - t0) * 1000
  return {
    label = label,
    calls = totalCalls(),
    list = mock.calls.list,
    size = mock.calls.size,
    detail = mock.calls.detail,
    limit = mock.calls.limit,
    push = mock.calls.push,
    zero = mock.calls.pushZero,
    ms = dt,
    items = totalsAll(),
    spread = maxSpread(),
    wantItems = total,
  }
end

local grandTotal = buildWall()
local rows = {}
rows[#rows + 1] = runCase("aegis optStore", aegisOptStore)
rows[#rows + 1] = runCase("SmartSorter group", function()
  S.main({ "group", "--yes", "--quiet" })
end)
rows[#rows + 1] = runCase("  ...run again", function()
  S.main({ "group", "--yes", "--quiet" })
end, true)
rows[#rows + 1] = runCase("SmartSorter tidy", function()
  S.main({ "tidy", "--yes", "--quiet" })
end)

io.write(("storage wall: %d chests x %d slots, %d items, %d kinds, torn apart on purpose\n\n")
  :format(CHESTS, SIZE, grandTotal, #KINDS))
io.write(("%-20s %7s %6s %6s %7s %6s %6s %9s %8s\n")
  :format("case", "calls", "list", "size", "detail", "push", "0-move", "items kept", "max spread"))
for _, r in ipairs(rows) do
  io.write(("%-20s %7d %6d %6d %7d %6d %6d %9d %8d\n")
    :format(r.label, r.calls, r.list, r.size, r.detail, r.push, r.zero, r.items, r.spread))
end
io.write("\n(max spread = worst number of chests that still hold copies of one item; 1 = perfectly grouped)\n")
