-- Package NBT Inspector
-- Place a Create package in the first slot of an inventory adjacent to the computer
-- (left side by default), then run this program to see its NBT structure

local side = ... or "left"
local slot = 1

print("=== Create Package NBT Inspector ===")
print()
print("Looking for inventory on side: " .. side)

local periph = peripheral.wrap(side)
if not periph then
  print("ERROR: No peripheral found on side '" .. side .. "'")
  print("Usage: inspectPackage <side> [slot]")
  print("Example: inspectPackage left 1")
  return
end

if not periph.list then
  print("ERROR: Peripheral on side '" .. side .. "' is not an inventory")
  return
end

-- List items
local items = periph.list()
if not items or not items[slot] then
  print("ERROR: No item in slot " .. slot)
  print("Put a Create package in slot " .. slot .. " and try again.")
  return
end

local itemInSlot = items[slot]
print("Item in slot " .. slot .. ":")
print("  name: " .. tostring(itemInSlot.name))
print("  count: " .. tostring(itemInSlot.count))
print("  nbt hash: " .. tostring(itemInSlot.nbt or "nil"))
print()

-- Get full item detail
if not periph.getItemDetail and not periph.getItemMeta then
  print("ERROR: This inventory doesn't support getItemDetail")
  return
end

local getItemDetail = periph.getItemDetail or periph.getItemMeta
local detail = getItemDetail(slot)

if not detail then
  print("ERROR: Could not get item detail")
  return
end

print("=== Full Item Detail ===")
print()

-- Helper function to recursively print table
local function printTable(tbl, indent, depth)
  indent = indent or ""
  depth = depth or 0

  if depth > 10 then
    print(indent .. "(too deep)")
    return
  end

  local keys = {}
  for k in pairs(tbl) do
    table.insert(keys, k)
  end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)

  for _, k in ipairs(keys) do
    local v = tbl[k]
    local keyStr = tostring(k)
    if type(v) == "table" then
      print(indent .. keyStr .. " = {")
      printTable(v, indent .. "  ", depth + 1)
      print(indent .. "}")
    elseif type(v) == "string" then
      if #v > 100 then
        print(indent .. keyStr .. ' = "' .. string.sub(v, 1, 100) .. '..." (' .. #v .. ' chars)')
      else
        print(indent .. keyStr .. ' = "' .. v .. '"')
      end
    else
      print(indent .. keyStr .. " = " .. tostring(v))
    end
  end
end

printTable(detail)

print()
print("=== Key Info Summary ===")
print()
print("Item name: " .. tostring(detail.name))
print("Display name: " .. tostring(detail.displayName or "nil"))
print("Count: " .. tostring(detail.count))
print("Max count: " .. tostring(detail.maxCount or "nil"))
print("NBT hash: " .. tostring(detail.nbt or "nil"))
print()

-- Try to find address-related fields
print("=== Searching for address fields ===")
local found = false
local function searchForAddress(tbl, path, depth)
  depth = depth or 0
  if depth > 8 then return end
  if type(tbl) ~= "table" then return end

  for k, v in pairs(tbl) do
    local keyLower = string.lower(tostring(k))
    local isAddressKey = string.find(keyLower, 'target') or
                        string.find(keyLower, 'address') or
                        string.find(keyLower, 'return') or
                        string.find(keyLower, 'sender') or
                        string.find(keyLower, 'name') or
                        string.find(keyLower, 'to') or
                        string.find(keyLower, 'from') or
                        string.find(keyLower, 'dest') or
                        string.find(keyLower, 'recv')

    if isAddressKey and type(v) ~= "table" then
      print("  " .. path .. "." .. tostring(k) .. " = " .. tostring(v))
      found = true
    end

    if type(v) == "table" then
      searchForAddress(v, path .. "." .. tostring(k), depth + 1)
    end
  end
end

searchForAddress(detail, "detail")

if not found then
  print("  No obvious address fields found in top-level NBT")
  print("  Check the full dump above for unusual field names")
end

print()
print("=== Done ===")
print()
print("Copy the output above and send it back so I can fix the filter!")
print("Pay special attention to Target/Return/Address/Name fields")
