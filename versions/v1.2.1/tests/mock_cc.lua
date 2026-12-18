-- Mock CC:Tweaked environment for offline tests of sort.lua.
-- Implements the inventory peripheral API (size/list/getItemDetail/getItemLimit/pushItems)
-- against plain Lua tables, so the sorter can be exercised without Minecraft.

local M = { chests = {}, calls = {}, signals = {}, pullEventHook = nil }

local function resetCalls()
  M.calls = { push = 0, pushZero = 0, list = 0, size = 0, detail = 0, limit = 0 }
end
M.resetCalls = resetCalls
resetCalls()

function M.reset()
  M.chests = {}
  M.signals = {}
  M.pullEventHook = nil
  resetCalls()
end

-- redstone side -> boolean. The sorter only watches one side.
function M.setSignal(side, value)
  M.signals = M.signals or {}
  M.signals[side] = value and true or false
end

-- items: { {slot=1, name="minecraft:iron_ingot", count=30, nbt=nil, max=64}, ... }
function M.add(name, size, items, opts)
  opts = opts or {}
  local chest = {
    name = name,
    size = size,
    kind = opts.kind or "minecraft:chest",
    slots = {},
    limit = opts.limit,
  }
  for _, it in ipairs(items or {}) do
    if it.slot < 1 or it.slot > size then error("test item out of range: " .. tostring(it.slot)) end
    if chest.slots[it.slot] then error("duplicate test slot " .. tostring(it.slot)) end
    chest.slots[it.slot] = {
      name = it.name,
      count = it.count,
      nbt = it.nbt,
      maxCount = it.max or 64,
    }
  end
  M.chests[name] = chest
  return chest
end

function M.chest(name)
  return M.chests[name]
end

function M.totalIn(chestName, itemName)
  local c = M.chests[chestName]
  if not c then return 0 end
  local n = 0
  for _, it in pairs(c.slots) do
    if it.name == itemName then n = n + it.count end
  end
  return n
end

function M.total(itemName)
  local n = 0
  for _, c in pairs(M.chests) do
    for _, it in pairs(c.slots) do
      if it.name == itemName then n = n + it.count end
    end
  end
  return n
end

function M.chestsWith(itemName)
  local n = 0
  for _, c in pairs(M.chests) do
    for _, it in pairs(c.slots) do
      if it.name == itemName then n = n + 1; break end
    end
  end
  return n
end

function M.slotAt(chestName, slot)
  local c = M.chests[chestName]
  local it = c and c.slots[slot] or nil
  return it
end

function M.usedSlots(chestName)
  local c = M.chests[chestName]
  if not c then return 0 end
  local n = 0
  for _ in pairs(c.slots) do n = n + 1 end
  return n
end

-- totals keyed by (name|nbt), for conservation checks
function M.totalsByKey()
  local out = {}
  for _, c in pairs(M.chests) do
    for _, it in pairs(c.slots) do
      local k = it.name .. "|" .. tostring(it.nbt or "")
      out[k] = (out[k] or 0) + it.count
    end
  end
  return out
end

local function wrap(name)
  local c = M.chests[name]
  if not c then return nil end
  local p = {}

  p.size = function()
    M.calls.size = M.calls.size + 1
    return c.size
  end

  p.list = function()
    M.calls.list = M.calls.list + 1
    local out = {}
    for slot, it in pairs(c.slots) do
      out[slot] = { name = it.name, count = it.count, nbt = it.nbt }
    end
    return out
  end

  p.getItemDetail = function(slot)
    M.calls.detail = M.calls.detail + 1
    local it = c.slots[slot]
    if not it then return nil end
    return { name = it.name, count = it.count, nbt = it.nbt, maxCount = it.maxCount }
  end

  p.getItemLimit = function(slot)
    M.calls.limit = M.calls.limit + 1
    return c.limit or 64
  end

  local function doPush(toName, fromSlot, limit, toSlot)
    local dstChest = M.chests[toName]
    if not dstChest then error("no such peripheral: " .. tostring(toName)) end
    if not toSlot then
      -- Aegis-style callers let the peripheral pick a slot; SmartSorter always
      -- passes toSlot, and the test suite keeps that flag off to prove it.
      if not M.allowAutoSlot then error("SmartSorter must always pass toSlot") end
      local src0 = c.slots[fromSlot]
      if not src0 then return 0 end
      for slot2 = 1, dstChest.size do
        local d0 = dstChest.slots[slot2]
        if d0 and d0.name == src0.name and (d0.nbt or "") == (src0.nbt or "") and d0.count < d0.maxCount then
          toSlot = slot2
          break
        end
      end
      if not toSlot then
        for slot2 = 1, dstChest.size do
          if not dstChest.slots[slot2] then toSlot = slot2; break end
        end
      end
      if not toSlot then return 0 end
    end
    if toSlot < 1 or toSlot > dstChest.size then error("toSlot out of range") end
    local src = c.slots[fromSlot]
    if not src then return 0 end
    local amount = limit or src.maxCount
    if amount > src.count then amount = src.count end
    if amount <= 0 then return 0 end
    local d = dstChest.slots[toSlot]
    if d then
      if d.name ~= src.name or (d.nbt or "") ~= (src.nbt or "") then return 0 end
      local space = d.maxCount - d.count
      if space <= 0 then return 0 end
      local n = math.min(amount, space)
      d.count = d.count + n
      src.count = src.count - n
      if src.count <= 0 then c.slots[fromSlot] = nil end
      return n
    end
    local n = math.min(amount, src.maxCount)
    dstChest.slots[toSlot] = {
      name = src.name, count = n, nbt = src.nbt, maxCount = src.maxCount,
    }
    src.count = src.count - n
    if src.count <= 0 then c.slots[fromSlot] = nil end
    return n
  end

  p.pushItems = function(...)
    M.calls.push = M.calls.push + 1
    local n = doPush(...)
    if n == 0 then M.calls.pushZero = M.calls.pushZero + 1 end
    return n
  end

  return p
end

function M.install()
  _G.peripheral = {
    getNames = function()
      local t = {}
      for name in pairs(M.chests) do t[#t + 1] = name end
      table.sort(t)
      return t
    end,
    wrap = wrap,
    getType = function(name)
      local c = M.chests[name]
      return c and c.kind or nil
    end,
  }
  _G.term = {
    clearLine = function() end,
    setCursorPos = function() end,
    getCursorPos = function() return 1, 1 end,
  }
  _G.write = function(s) end
  _G.print = function(...) end
  _G.read = function() return "y" end
  _G.sleep = function() end
  _G.redstone = {
    getInput = function(side) return (M.signals or {})[side] == true end,
    setOutput = function() end,
  }
  -- waitForRedstone pulls events until the input goes high. Tests replace the
  -- hook to change the signal when the event arrives.
  _G.os.pullEvent = function(filter)
    if not M.pullEventHook then
      error("os.pullEvent: no events queued", 0)
    end
    local ok, ev, p1 = pcall(M.pullEventHook, filter)
    if not ok then error(ev, 0) end
    return ev, p1
  end
end

return M
