-- Heavier randomized stress test than the 12-round fuzz in harness.lua.
local realPrint = print
local mock = dofile(TEST_ROOT .. "/mock_cc.lua")
mock.install()
local say = realPrint
_G.print = function() end   -- the sorter's own summary is noise here
_G.term = nil

_G.SORT_NO_MAIN = true
local src = assert(io.open(SORT_FILE, "r")):read("*a")
local S = assert((loadstring or load)(src, "@sort.lua"))()

local KINDS = {
  { name = "minecraft:iron_ingot", max = 64 },
  { name = "minecraft:snowball", max = 16 },
  { name = "minecraft:ender_pearl", max = 16 },
  { name = "minecraft:diamond_pickaxe", max = 1 },
  { name = "minecraft:stone", max = 64 },
  { name = "minecraft:coal", max = 64 },
  { name = "minecraft:apple", max = 64 },
  { name = "minecraft:oak_log", max = 64 },
  { name = "minecraft:glass", max = 64 },
  { name = "minecraft:torch", max = 64 },
  { name = "minecraft:egg", max = 16 },
  { name = "minecraft:diamond", max = 64 },
}

local fails = 0
local function fail(msg)
  fails = fails + 1
  if fails <= 12 then say("FAIL: " .. msg) end
end

local function totals()
  local out, n = {}, 0
  for _, c in pairs(mock.chests) do
    for _, it in pairs(c.slots) do
      out[it.name] = (out[it.name] or 0) + it.count
      n = n + it.count
    end
  end
  return out, n
end

local function spreadByKey()
  local out = {}
  for _, c in pairs(mock.chests) do
    local seen = {}
    for _, it in pairs(c.slots) do
      if not seen[it.name] then
        seen[it.name] = true
        out[it.name] = (out[it.name] or 0) + 1
      end
    end
  end
  return out
end

local function clean()
  for _, f in ipairs({ S.CONFIG_FILE, S.STATE_FILE, S.REPORT_FILE }) do os.remove(f) end
end

local ROUNDS = 40
for round = 1, ROUNDS do
  mock.reset()
  clean()
  math.randomseed(1000 + round)
  local chestCount = math.random(6, 18)
  local size = ({ 9, 27, 54 })[math.random(1, 3)]
  local nk = math.random(3, #KINDS)
  for c = 1, chestCount do
    local items = {}
    for slot = 1, size do
      if math.random() < 0.55 then
        local kd = KINDS[math.random(1, nk)]
        items[#items + 1] = { slot = slot, name = kd.name, count = math.random(1, kd.max) }
      end
    end
    mock.add("chest_" .. (c - 1), size, items)
  end
  local before, nBefore = totals()

  S.main({ "group", "--yes", "--quiet" })
  local after, nAfter = totals()
  if nBefore ~= nAfter then
    fail(("round %d: item count %d -> %d"):format(round, nBefore, nAfter))
  end
  for k, v in pairs(before) do
    if after[k] ~= v then fail(("round %d: %s %d -> %s"):format(round, k, v, tostring(after[k]))) end
  end
  local sp = spreadByKey()
  local split = 0
  for _, n in pairs(sp) do if n > 1 then split = split + 1 end end

  -- a second run must not move anything at all
  local push0 = mock.calls.push
  S.main({ "group", "--yes", "--quiet" })
  if S.last.stats.moves ~= 0 then
    fail(("round %d: second group run moved %d"):format(round, S.last.stats.moves))
  end
  if mock.calls.push ~= push0 then
    fail(("round %d: second group run issued %d pushes"):format(round, mock.calls.push - push0))
  end

  -- tidy: contiguous blocks, alphabetical, and a second tidy is a no-op.
  -- Tidy legitimately moves nothing when every chest is empty or completely
  -- full (a full chest has no scratch slot to reorder in), so that case is not
  -- treated as a failure.
  S.main({ "tidy", "--yes", "--quiet" })
  for _, chest in ipairs(S.last.chests) do
    local prev
    -- a completely full chest has no scratch slot, so it cannot be reordered
    local slotCount = 0
    for _ in pairs(chest.slots) do slotCount = slotCount + 1 end
    for slot = 1, chest.size do
      if slotCount >= chest.size then break end
      local it = chest.slots[slot]
      if it then
        if not prev then
          if slot > 1 then fail(("round %d: gap in %s"):format(round, chest.name)) end
        elseif it.key == prev.key then
          if it.count > prev.count then fail(("round %d: stack order in %s"):format(round, chest.name)) end
        elseif it.key < prev.key then
          fail(("round %d: key order in %s"):format(round, chest.name))
        end
        prev = it
      end
    end
  end
  local push1 = mock.calls.push
  S.main({ "tidy", "--yes", "--quiet" })
  if S.last.stats.moves ~= 0 then
    fail(("round %d: second tidy moved %d"):format(round, S.last.stats.moves))
  end
  if mock.calls.push ~= push1 then
    fail(("round %d: second tidy issued %d pushes"):format(round, mock.calls.push - push1))
  end
  if round % 10 == 0 then
    say(("round %d ok (%d chests x %d, %d items, %d kinds, split %d)")
      :format(round, chestCount, size, nAfter, nk, split))
  end
end
say(("stress: %d rounds, %d failure(s)"):format(ROUNDS, fails))
