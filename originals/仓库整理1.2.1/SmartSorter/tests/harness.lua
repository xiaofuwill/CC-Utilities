-- Offline test suite for sort.lua (run through lupa, Lua 5.4).
-- TEST_ROOT and SORT_FILE are set by run_tests.py.

local mock = dofile(TEST_ROOT .. "/mock_cc.lua")
mock.install()

_G.SORT_NO_MAIN = true
local src = assert(io.open(SORT_FILE, "r")):read("*a")
local loader = loadstring or load
local S = assert(loader(src, "@sort.lua"))()

local pass, fail = 0, 0
local function out(s) io.write(s .. "\n") end
local function check(name, cond, detail)
  if cond then
    pass = pass + 1
    out("  PASS  " .. name)
  else
    fail = fail + 1
    out("  FAIL  " .. name .. (detail ~= nil and ("   [" .. tostring(detail) .. "]") or ""))
  end
end

local FILES = { S.CONFIG_FILE, S.STATE_FILE, S.REPORT_FILE }
local function clean()
  for _, f in ipairs(FILES) do os.remove(f) end
  mock.reset()
end

local function slotName(chest, slot)
  local it = mock.slotAt(chest, slot)
  return it and it.name or nil
end
local function slotCount(chest, slot)
  local it = mock.slotAt(chest, slot)
  return it and it.count or 0
end

-- =====================================================================
out("== 1. group: split item is gathered into one chest ==")
clean()
mock.add("minecraft:chest_0", 27, {
  { slot = 1, name = "minecraft:iron_ingot", count = 30 },
  { slot = 2, name = "minecraft:gold_ingot", count = 64 },
})
mock.add("minecraft:chest_1", 27, {
  { slot = 1, name = "minecraft:iron_ingot", count = 20 },
})
S.main({ "--yes", "--quiet" })
check("all iron in one chest", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))
check("iron total preserved", mock.total("minecraft:iron_ingot") == 50, mock.total("minecraft:iron_ingot"))
check("one scan: list called once per chest", mock.calls.list == 2, mock.calls.list)
check("one scan: size called once per chest", mock.calls.size == 2, mock.calls.size)
check("push count equals reported moves", mock.calls.push == S.last.stats.moves,
  mock.calls.push .. " vs " .. tostring(S.last.stats.moves))
check("item detail lookups stay small", mock.calls.detail <= 2, mock.calls.detail)

-- =====================================================================
out("== 2. pack: partial stacks merge inside a chest ==")
clean()
mock.add("minecraft:chest_0", 27, {
  { slot = 1, name = "minecraft:stone", count = 60 },
  { slot = 2, name = "minecraft:stone", count = 60 },
  { slot = 3, name = "minecraft:stone", count = 3 },
})
S.main({ "pack", "--yes", "--quiet" })
check("stone stays in one chest", mock.chestsWith("minecraft:stone") == 1)
check("packed to 64 + 59", (slotCount("minecraft:chest_0", 1) == 64 and slotCount("minecraft:chest_0", 2) == 59)
  or (slotCount("minecraft:chest_0", 2) == 64 and slotCount("minecraft:chest_0", 1) == 59),
  slotCount("minecraft:chest_0", 1) .. "/" .. slotCount("minecraft:chest_0", 2))
check("two used slots only", mock.usedSlots("minecraft:chest_0") == 2, mock.usedSlots("minecraft:chest_0"))
check("total preserved", mock.total("minecraft:stone") == 123)

-- =====================================================================
out("== 3. different NBT is never merged ==")
clean()
mock.add("minecraft:chest_0", 27, {
  { slot = 1, name = "minecraft:diamond_pickaxe", count = 1, nbt = "aaaa" },
  { slot = 2, name = "minecraft:diamond_pickaxe", count = 1, nbt = "bbbb" },
})
S.main({ "group", "--yes", "--quiet" })
check("both pickaxes kept", slotName("minecraft:chest_0", 1) == "minecraft:diamond_pickaxe"
  and slotName("minecraft:chest_0", 2) == "minecraft:diamond_pickaxe")
check("no moves", S.last.stats.moves == 0, S.last.stats.moves)

-- =====================================================================
out("== 4. dry run moves nothing ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 30 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 20 } })
S.main({ "group", "--dry", "--yes", "--quiet" })
check("no pushes in dry run", mock.calls.push == 0, mock.calls.push)
check("world unchanged", mock.chestsWith("minecraft:iron_ingot") == 2 and mock.total("minecraft:iron_ingot") == 50)
check("dry run still planned moves", S.last.stats.moves > 0, S.last.stats.moves)
check("reported items preserved", mock.total("minecraft:iron_ingot") == 50)

-- =====================================================================
out("== 5. second run is a no-op (idempotent) ==")
clean()
mock.add("minecraft:chest_0", 27, {
  { slot = 1, name = "minecraft:iron_ingot", count = 30 },
  { slot = 4, name = "minecraft:coal", count = 7 },
})
mock.add("minecraft:chest_1", 27, {
  { slot = 2, name = "minecraft:iron_ingot", count = 20 },
  { slot = 5, name = "minecraft:coal", count = 64 },
})
S.main({ "group", "--yes", "--quiet" })
local firstMoves = S.last.stats.moves
S.main({ "group", "--yes", "--quiet" })
check("first run moved something", firstMoves > 0, firstMoves)
check("second run moves nothing", S.last.stats.moves == 0, S.last.stats.moves)

-- =====================================================================
out("== 6. tidy: same item becomes one contiguous block (pack merges first) ==")
clean()
mock.add("minecraft:chest_0", 27, {
  { slot = 3, name = "minecraft:iron_ingot", count = 10 },
  { slot = 5, name = "minecraft:gold_ingot", count = 5 },
  { slot = 1, name = "minecraft:iron_ingot", count = 20 },
  { slot = 7, name = "minecraft:apple", count = 3 },
})
S.main({ "tidy", "--yes", "--quiet" })
check("slot 1 apple", slotName("minecraft:chest_0", 1) == "minecraft:apple", slotName("minecraft:chest_0", 1))
check("slot 2 gold", slotName("minecraft:chest_0", 2) == "minecraft:gold_ingot", slotName("minecraft:chest_0", 2))
check("slot 3 iron x30 (20+10 merged)", slotName("minecraft:chest_0", 3) == "minecraft:iron_ingot"
  and slotCount("minecraft:chest_0", 3) == 30,
  tostring(slotName("minecraft:chest_0", 3)) .. "/" .. slotCount("minecraft:chest_0", 3))
check("only 3 used slots", mock.usedSlots("minecraft:chest_0") == 3, mock.usedSlots("minecraft:chest_0"))
check("no gap in slots", mock.slotAt("minecraft:chest_0", 4) == nil)

-- =====================================================================
out("== 7. home selection respects capacity (moves pile to the chest with room) ==")
clean()
mock.add("minecraft:chest_0", 2, {
  { slot = 1, name = "minecraft:iron_ingot", count = 60 },
  { slot = 2, name = "minecraft:stone", count = 64 },
})
mock.add("minecraft:chest_1", 3, {
  { slot = 1, name = "minecraft:iron_ingot", count = 40 },
})
S.main({ "group", "--yes", "--quiet" })
check("iron gathered in chest_1", mock.chestsWith("minecraft:iron_ingot") == 1, mock.chestsWith("minecraft:iron_ingot"))
check("100 iron in chest_1", mock.totalIn("minecraft:chest_1", "minecraft:iron_ingot") == 100,
  mock.totalIn("minecraft:chest_1", "minecraft:iron_ingot"))
check("two slots used", mock.usedSlots("minecraft:chest_1") == 2, mock.usedSlots("minecraft:chest_1"))

-- =====================================================================
out("== 8. no free slot: cannot gather, does not corrupt ==")
clean()
mock.add("minecraft:chest_0", 1, { { slot = 1, name = "minecraft:dirt", count = 64 } })
mock.add("minecraft:chest_1", 1, { { slot = 1, name = "minecraft:dirt", count = 64 } })
S.main({ "group", "--yes", "--quiet" })
check("dirt still split (impossible to merge)", mock.chestsWith("minecraft:dirt") == 2)
check("dirt total kept", mock.total("minecraft:dirt") == 128, mock.total("minecraft:dirt"))
check("reported as partial", #S.last.stats.partial >= 1, #S.last.stats.partial)

-- =====================================================================
out("== 9. stack size 16 is respected ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:snowball", count = 10, max = 16 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:snowball", count = 10, max = 16 } })
S.main({ "group", "--yes", "--quiet" })
check("snowballs in one chest", mock.chestsWith("minecraft:snowball") == 1, mock.chestsWith("minecraft:snowball"))
check("20 snowballs", mock.total("minecraft:snowball") == 20)
local one = mock.chest("minecraft:chest_0")
local other = mock.chest("minecraft:chest_1")
local a, b = mock.totalIn("minecraft:chest_0", "minecraft:snowball"), mock.totalIn("minecraft:chest_1", "minecraft:snowball")
check("all 20 snowballs in one chest", (a == 20 and b == 0) or (a == 0 and b == 20), a .. "/" .. b)
check("two stacks of 16 and 4",
  (slotCount("minecraft:chest_0", 1) == 16 and slotCount("minecraft:chest_0", 2) == 4)
  or (a == 4 and b == 16), tostring(slotCount("minecraft:chest_0", 1)) .. "+" .. tostring(slotCount("minecraft:chest_0", 2)))

-- =====================================================================
out("== 10. config exclude is honoured ==")
local function writeFile(path, text)
  local f = assert(io.open(path, "w")); f:write(text); f:close()
end
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 30 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 20 } })
writeFile(S.CONFIG_FILE, 'return { storages = {}, exclude = { "minecraft:chest_1" }, mode = "group" }\n')
S.main({ "group", "--quiet", "--yes" })
check("excluded chest untouched", mock.slotAt("minecraft:chest_1", 1) ~= nil)
check("chest_0 kept its iron", mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot") == 30,
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot"))

-- =====================================================================
out("== 11. scan moves nothing ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 30 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 20 } })
S.main({ "scan", "--quiet" })
check("scan performs no pushes", mock.calls.push == 0, mock.calls.push)

-- =====================================================================
out("== 12. a chest that frees room mid-run is used by a second pass ==")
clean()
-- iron needs two slots; both chests are full at the start, so nothing can move
-- yet.  Gathering the stone frees a slot in chest_0, and only a second pass can
-- then put all four iron stacks there.
mock.add("minecraft:chest_0", 2, {
  { slot = 1, name = "minecraft:iron_ingot", count = 64 },
  { slot = 2, name = "minecraft:stone", count = 20 },
})
mock.add("minecraft:chest_1", 2, {
  { slot = 1, name = "minecraft:iron_ingot", count = 64 },
  { slot = 2, name = "minecraft:stone", count = 44 },
})
S.main({ "group", "--yes", "--quiet" })
check("one run is enough to gather the iron", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))
check("all 128 iron kept", mock.total("minecraft:iron_ingot") == 128, mock.total("minecraft:iron_ingot"))
check("all stone kept", mock.total("minecraft:stone") == 64, mock.total("minecraft:stone"))
check("it took more than one pass", (S.last.passes or 0) > 1, S.last.passes)
S.main({ "group", "--yes", "--quiet" })
check("a second run moves nothing", S.last.stats.moves == 0, S.last.stats.moves)

-- =====================================================================
out("== 13. stack sizes learned by earlier runs are remembered ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 30 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 20 } })
S.main({ "group", "--yes", "--quiet" })
local _, caps1 = S.loadState()
check("iron cap learned", caps1["minecraft:iron_ingot|"] == 64, caps1["minecraft:iron_ingot|"])
mock.reset()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:snowball", count = 10, max = 16 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:snowball", count = 10, max = 16 } })
S.main({ "group", "--yes", "--quiet" })
local _, caps2 = S.loadState()
check("snowball cap learned", caps2["minecraft:snowball|"] == 16, caps2["minecraft:snowball|"])
check("iron cap kept in the state file", caps2["minecraft:iron_ingot|"] == 64, caps2["minecraft:iron_ingot|"])
mock.install()
mock.reset()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:snowball", count = 16, max = 16 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:snowball", count = 4, max = 16 } })
local d0 = mock.calls.detail
S.main({ "group", "--yes", "--quiet" })
check("known item costs no getItemDetail", mock.calls.detail == d0, (mock.calls.detail - d0) .. " detail call(s)")

-- =====================================================================
out("== 14. the smallest peripheral ID of a kind wins when several fit ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 10 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 64 } })
mock.add("minecraft:chest_2", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 64 } })
S.main({ "group", "--yes", "--quiet" })
check("chest_0 wins although it had the smallest pile",
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot") == 138,
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot"))
check("nothing left in the higher IDs", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))

-- =====================================================================
out("== 15. the ID is compared as a number (chest_2 before chest_10) ==")
clean()
mock.add("minecraft:chest_10", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 10 } })
mock.add("minecraft:chest_2", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 64 } })
S.main({ "group", "--yes", "--quiet" })
check("chest_2 is the home, not chest_10",
  mock.totalIn("minecraft:chest_2", "minecraft:iron_ingot") == 74,
  mock.totalIn("minecraft:chest_2", "minecraft:iron_ingot"))
check("all iron in one chest", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))

-- =====================================================================
out("== 16. one kind of peripheral is used before the next ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 64 } })
mock.add("minecraft:barrel_5", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 10 } },
  { kind = "minecraft:barrel" })
S.main({ "group", "--yes", "--quiet" })
check("barrel (type before chest) became the home",
  mock.totalIn("minecraft:barrel_5", "minecraft:iron_ingot") == 74,
  mock.totalIn("minecraft:barrel_5", "minecraft:iron_ingot"))
check("the chest was emptied of iron",
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot") == 0,
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot"))

-- =====================================================================
out("== 17. a clogged home is cleared by moving other items out ==")
local function buildEvictWall()
  local c0 = {}
  for i = 1, 26 do c0[#c0 + 1] = { slot = i, name = "minecraft:stone", count = 64 } end
  c0[#c0 + 1] = { slot = 27, name = "minecraft:iron_ingot", count = 64 }
  mock.add("minecraft:chest_0", 27, c0)
  local c1 = {}
  for i = 1, 27 do c1[#c1 + 1] = { slot = i, name = "minecraft:stone", count = 64 } end
  mock.add("minecraft:chest_1", 27, c1)
  local c2 = {}
  for i = 1, 24 do c2[#c2 + 1] = { slot = i, name = "minecraft:dirt", count = 64 } end
  c2[#c2 + 1] = { slot = 25, name = "minecraft:iron_ingot", count = 64 }
  c2[#c2 + 1] = { slot = 26, name = "minecraft:iron_ingot", count = 64 }
  mock.add("minecraft:chest_2", 27, c2)
  local c3 = {}
  for i = 1, 24 do c3[#c3 + 1] = { slot = i, name = "minecraft:gravel", count = 64 } end
  c3[#c3 + 1] = { slot = 25, name = "minecraft:iron_ingot", count = 64 }
  mock.add("minecraft:chest_3", 27, c3)
end
clean()
buildEvictWall()
S.main({ "group", "--yes", "--quiet" })
check("iron gathered into one chest", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))
check("all 256 iron kept", mock.total("minecraft:iron_ingot") == 256, mock.total("minecraft:iron_ingot"))
check("all 3392 stone kept", mock.total("minecraft:stone") == 3392, mock.total("minecraft:stone"))
check("other stacks were evicted to make room", (S.last.stats.evicted or 0) > 0, S.last.stats.evicted)
S.main({ "group", "--yes", "--quiet" })
check("a second run moves nothing", S.last.stats.moves == 0, S.last.stats.moves)

-- =====================================================================
out("== 18. --no-evict never moves another item out of the home ==")
clean()
buildEvictWall()
S.main({ "group", "--no-evict", "--yes", "--quiet" })
check("nothing was evicted", (S.last.stats.evicted or 0) == 0, S.last.stats.evicted)
check("iron stays split (the wall has no free room for it)",
  mock.chestsWith("minecraft:iron_ingot") > 1, mock.chestsWith("minecraft:iron_ingot"))
check("a second run still moves nothing", (function()
  S.main({ "group", "--no-evict", "--yes", "--quiet" })
  return S.last.stats.moves == 0
end)())

-- =====================================================================
out("== 19. --dry plans the eviction but touches nothing ==")
clean()
buildEvictWall()
local realBefore = mock.totalsByKey()
S.main({ "group", "--dry", "--yes", "--quiet" })
check("dry run still reports the moves it would make", (S.last.stats.moves or 0) > 0, S.last.stats.moves)
check("dry run even plans the evictions", (S.last.stats.evicted or 0) > 0, S.last.stats.evicted)
check("dry run never called pushItems", mock.calls.push == 0, mock.calls.push)
local realAfter = mock.totalsByKey()
local same = true
for k, v in pairs(realBefore) do
  if realAfter[k] ~= v then same = false end
end
for k in pairs(realAfter) do
  if realBefore[k] == nil then same = false end
end
check("dry run left every chest untouched", same)

-- =====================================================================
out("== 20. random storage fuzz: conservation + idempotency + tidy layout ==")
math.randomseed(20241124)
local kinds = {
  { name = "minecraft:iron_ingot", max = 64 },
  { name = "minecraft:stone", max = 64 },
  { name = "minecraft:snowball", max = 16 },
  { name = "minecraft:apple", max = 64 },
  { name = "minecraft:coal", max = 64 },
  { name = "minecraft:diamond_pickaxe", max = 1 },
  { name = "minecraft:redstone", max = 64 },
}
for round = 1, 12 do
  clean()
  local chestCount = 3 + math.random(0, 4)
  for c = 1, chestCount do
    local size = math.random(0, 1) == 0 and 27 or 9
    local items, used = {}, {}
    local stacks = math.random(0, size)
    for _ = 1, stacks do
      local slot = math.random(1, size)
      if not used[slot] then
        used[slot] = true
        local k = kinds[math.random(1, #kinds)]
        local count = math.random(1, k.max)
        items[#items + 1] = { slot = slot, name = k.name, count = count, max = k.max }
      end
    end
    mock.add("minecraft:chest_" .. c, size, items)
  end
  local before = mock.totalsByKey()
  S.main({ "tidy", "--yes", "--quiet" })
  local afterFirst = mock.totalsByKey()

  local conserved, lost = true, nil
  for k, v in pairs(before) do
    if afterFirst[k] ~= v then conserved = false; lost = k .. " " .. tostring(v) .. " -> " .. tostring(afterFirst[k]) end
  end
  for k in pairs(afterFirst) do
    if before[k] == nil then conserved = false; lost = "invented " .. k end
  end

  -- layout invariant after tidy: used slots are 1..k and item blocks are contiguous
  local layoutOk, layoutErr = true, nil
  for name, c in pairs(mock.chests) do
    local used = {}
    for slot in pairs(c.slots) do used[#used + 1] = slot end
    table.sort(used)
    local k = #used
    -- a completely full chest cannot be reordered without deleting items:
    -- both invariants are impossible there, so skip the whole chest
    if k < c.size then
      for i = 1, k do
        if used[i] ~= i then
          layoutOk = false
          layoutErr = "hole before slot " .. used[i] .. " in " .. name
          break
        end
      end
      if layoutOk then
        local seen, last = {}, nil
        for pos = 1, k do
          local it = c.slots[pos]
          local key = it.name .. "|" .. tostring(it.nbt or "")
          if key ~= last then
            if seen[key] then
              layoutOk = false
              layoutErr = "item split into two blocks in " .. name
              break
            end
            seen[key] = true
            last = key
          end
        end
      end
    end
    if not layoutOk then break end
  end

  local beforeSecond = mock.totalsByKey()
  S.main({ "tidy", "--yes", "--quiet" })
  local secondMoves = S.last.stats.moves
  local afterSecond = mock.totalsByKey()
  local stable = true
  for k, v in pairs(beforeSecond) do
    if afterSecond[k] ~= v then stable = false end
  end

  check("fuzz " .. round .. ": conservation", conserved, lost)
  check("fuzz " .. round .. ": tidy layout", layoutOk, layoutErr)
  check("fuzz " .. round .. ": second tidy run is a no-op", secondMoves == 0, secondMoves)
  check("fuzz " .. round .. ": stable totals", stable)
end

-- =====================================================================
out("== 21. huddle: whole kinds move into the lowest IDs by default ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 10 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:gold_ingot", count = 64 } })
mock.add("minecraft:chest_2", 27, { { slot = 1, name = "minecraft:diamond", count = 64 } })
S.main({ "group", "--yes", "--quiet" })
check("all three kinds ended up in chest_0",
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot") == 10
  and mock.totalIn("minecraft:chest_0", "minecraft:gold_ingot") == 64
  and mock.totalIn("minecraft:chest_0", "minecraft:diamond") == 64,
  tostring(slotName("minecraft:chest_0", 1)) .. "/" .. tostring(slotName("minecraft:chest_0", 2))
  .. "/" .. tostring(slotName("minecraft:chest_0", 3)))
check("chest_1 and chest_2 were emptied",
  mock.usedSlots("minecraft:chest_1") == 0 and mock.usedSlots("minecraft:chest_2") == 0,
  mock.usedSlots("minecraft:chest_1") .. "/" .. mock.usedSlots("minecraft:chest_2"))
check("huddle moved something", (S.last.stats.huddleMoves or 0) > 0, S.last.stats.huddleMoves)
S.main({ "group", "--yes", "--quiet" })
check("a second huddle run moves nothing", S.last.stats.moves == 0, S.last.stats.moves)

-- =====================================================================
out("== 22. --no-huddle keeps one kind per chest ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 10 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:gold_ingot", count = 64 } })
mock.add("minecraft:chest_2", 27, { { slot = 1, name = "minecraft:diamond", count = 64 } })
S.main({ "group", "--no-huddle", "--yes", "--quiet" })
check("every kind stayed in its own chest",
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot") == 10
  and mock.totalIn("minecraft:chest_1", "minecraft:gold_ingot") == 64
  and mock.totalIn("minecraft:chest_2", "minecraft:diamond") == 64,
  mock.totalIn("minecraft:chest_0", "minecraft:iron_ingot") .. "/"
  .. mock.totalIn("minecraft:chest_1", "minecraft:gold_ingot") .. "/"
  .. mock.totalIn("minecraft:chest_2", "minecraft:diamond"))
check("huddle was disabled", (S.last.stats.huddleMoves or 0) == 0, S.last.stats.huddleMoves)

-- =====================================================================
out("== 23. huddle never splits a kind just to fill a lower ID ==")
clean()
local fill = {}
for i = 1, 26 do fill[#fill + 1] = { slot = i, name = "test:filler_" .. i, count = 1 } end
mock.add("minecraft:chest_0", 27, fill)
-- gold needs three slots, but the only earlier chest has one free slot
mock.add("minecraft:chest_1", 27, {
  { slot = 1, name = "minecraft:gold_ingot", count = 64 },
  { slot = 2, name = "minecraft:gold_ingot", count = 64 },
  { slot = 3, name = "minecraft:gold_ingot", count = 64 },
})
S.main({ "group", "--no-evict", "--yes", "--quiet" })
check("gold stayed whole in its own chest", mock.chestsWith("minecraft:gold_ingot") == 1,
  mock.chestsWith("minecraft:gold_ingot"))
check("it was not split to use the one free slot", mock.usedSlots("minecraft:chest_1") == 3,
  mock.usedSlots("minecraft:chest_1"))
check("huddle moved nothing", (S.last.stats.huddleMoves or 0) == 0, S.last.stats.huddleMoves)
S.main({ "group", "--no-evict", "--yes", "--quiet" })
check("a second run moves nothing", S.last.stats.moves == 0, S.last.stats.moves)

-- =====================================================================
out("== 24. the right container registers the exemption list ==")
clean()
mock.add("right", 27, { { slot = 1, name = "minecraft:diamond", count = 5 } })
mock.add("minecraft:chest_0", 27, {
  { slot = 1, name = "minecraft:diamond", count = 5 },
  { slot = 2, name = "minecraft:iron_ingot", count = 30 },
})
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 40 } })
S.main({ "--yes", "--quiet" })
local cfg = S.loadConfig()
check("the diamond id was registered",
  cfg and cfg.exempt and cfg.exempt[1] == "minecraft:diamond",
  cfg and cfg.exempt and cfg.exempt[1])
check("the exemption container is not part of the wall",
  cfg and #cfg.storages == 2 and cfg.storages[1] == "minecraft:chest_0"
  and cfg.storages[2] == "minecraft:chest_1",
  cfg and (#cfg.storages .. " storage(s)"))
check("iron was still gathered", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))
check("the exempt diamond did not move", mock.totalIn("minecraft:chest_0", "minecraft:diamond") == 5,
  mock.totalIn("minecraft:chest_0", "minecraft:diamond"))
check("the exemption container was left alone", mock.totalIn("right", "minecraft:diamond") == 5,
  mock.totalIn("right", "minecraft:diamond"))

-- =====================================================================
out("== 25. tidy skips a chest that holds exempt items ==")
clean()
mock.add("right", 27, { { slot = 1, name = "minecraft:diamond", count = 5 } })
mock.add("minecraft:chest_0", 27, {
  { slot = 1, name = "minecraft:iron_ingot", count = 30 },
  { slot = 5, name = "minecraft:diamond", count = 5 },
})
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 40 } })
S.saveConfig({
  storages = { "minecraft:chest_0", "minecraft:chest_1" },
  exclude = {}, mode = "group", huddle = true,
  exempt_side = "right", exempt = { "minecraft:diamond" },
  redstone_side = "top",
})
S.main({ "tidy", "--yes", "--quiet" })
check("the exempt chest was reported as skipped", (S.last.stats.exemptChests or 0) >= 1,
  S.last.stats.exemptChests)
check("the diamond stayed in slot 5",
  slotName("minecraft:chest_0", 5) == "minecraft:diamond" and slotCount("minecraft:chest_0", 5) == 5,
  tostring(slotName("minecraft:chest_0", 5)) .. " x" .. slotCount("minecraft:chest_0", 5))
check("iron was still gathered in the other chest", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))

-- =====================================================================
out("== 26. watch --once sorts immediately when the signal is already high ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 30 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 40 } })
mock.setSignal("top", true)
S.main({ "watch", "--once", "--yes", "--quiet" })
check("the high signal started one run", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))
check("all iron kept", mock.total("minecraft:iron_ingot") == 70, mock.total("minecraft:iron_ingot"))

-- =====================================================================
out("== 27. watch --once waits for the redstone event ==")
clean()
mock.add("minecraft:chest_0", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 30 } })
mock.add("minecraft:chest_1", 27, { { slot = 1, name = "minecraft:iron_ingot", count = 40 } })
mock.setSignal("top", false)
local sawEvent = false
mock.pullEventHook = function(filter)
  sawEvent = sawEvent or (filter == "redstone")
  mock.setSignal("top", true)
  return "redstone", "top"
end
S.main({ "watch", "--once", "--yes", "--quiet" })
check("it waited for a redstone event", sawEvent)
check("the event started the sort", mock.chestsWith("minecraft:iron_ingot") == 1,
  mock.chestsWith("minecraft:iron_ingot"))
check("all iron kept", mock.total("minecraft:iron_ingot") == 70, mock.total("minecraft:iron_ingot"))

-- =====================================================================
out("")
out(("RESULT: %d passed, %d failed"):format(pass, fail))
_G.TEST_PASS, _G.TEST_FAIL = pass, fail
