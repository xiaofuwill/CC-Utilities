--[[- SmartSorter v1.2.1

  A standalone, faster re-implementation of the A.E.G.I.S. "optimise storage"
  button (computer/20_storage/20_0_inventory.lua -> optStore).

  It does four things, in order:
    1. pack   - inside every chest, merge partial stacks of the same item
    2. group  - move every stack of an item into ONE home chest, so the same
                item is never scattered over the whole wall again. The home is
                picked in peripheral order: the same kind of peripheral first,
                and the smallest peripheral ID first (chest_0, chest_1, ...,
                chest_10 - the number is compared as a number, not as text).
                If that home is clogged with other items, they are moved out
                first, so the item can actually move in.
    3. huddle - pull whole item kinds into the first chests (default), so the
                wall fills up from chest_0 and the last chests end up empty. A
                kind only moves when all of it fits, so it is never split; an
                item too big for one chest is simply left where it is.
                (turn off with --no-huddle or huddle = false)
    4. tidy   - (optional) arrange each chest so one item occupies one
                contiguous block, blocks sorted alphabetically

  Compared with the original optStore this uses
    * ONE storage scan instead of two (optStore scans for packing, then again)
    * zero getItemDetail calls while moving (pushItems already reports how many
      items it took, so the model is updated from the return value)
    * a per-item capacity lookup instead of guessing 64
    * a plan that keeps chest capacity in mind, so moves do not silently fail
    * stable home chests (sort_homes.lua), so repeated runs do not shuffle
      items between chests that are equally good
    * stack sizes remembered in sort_homes.lua, so a repeat run needs no
      getItemDetail call at all
    * peripheral IDs are read (minecraft:chest_12 -> id 12): a wall fills from
      the smallest ID up, and one kind of peripheral is used before the next
    * eviction: when the home chest is full of other items, they are moved to
      their own homes (or any free slot) and the item moves in after them
    * huddle: whole item kinds are pulled into the smallest peripheral IDs,
      leaving the tail of the wall empty instead of one kind per chest
    * exemption chest: the container on the right side of the computer is read
      before every run; the item ids inside it are never moved
    * redstone control: 'sort watch' waits for a signal on the top side and
      then sorts, so a lever or button is all the operator needs
    * startup.lua: starts 'sort watch' when the computer boots, so a dedicated
      sorting computer comes back by itself after a reboot

  Usage (CraftOS shell):
    sort                 run the mode stored in sort_config.lua (default group)
    sort group           pack + group
    sort pack            pack only (fastest, no cross-chest moves)
    sort tidy            pack + group + huddle + tidy
    sort watch           wait for a redstone signal, then sort; repeats
    sort watch --once    wait once, sort once, exit
    sort scan            list the inventory peripherals found right now
    sort setup           rebuild sort_config.lua from the current devices
    sort --dry           plan only, move nothing
    sort --no-evict      never move other items out of a home to make room
    sort --yes           do not ask questions
    sort --verbose       print every move
    sort help

  Storage chests must be reachable as inventory peripherals: put a wired modem
  on every chest and connect them with networking cable to this computer, the
  same way A.E.G.I.S. does it. A chest glued directly to a side of the computer
  also works for same-chest packing.

  The exemption chest sits directly against the right side of the computer
  (change exempt_side in sort_config.lua). Drop an item into it and that item
  id is never moved again; empty it to clear the list. The chest itself is not
  part of the storage that gets sorted, so do not also put it on the wired
  network.

  Everything is idempotent: if you interrupt a run, just run it again.
]]

local VERSION = "1.2.1"

-- A single pack+group pass can leave room unused: a chest that was full of one
-- item gets a free slot the moment that item moves to its own home, and a chest
-- that received items can end up with two partial stacks again. Repeating the
-- pass until nothing moves makes the result stable (a second run over the same
-- wall then does absolutely nothing), and the extra passes cost no peripheral
-- calls until they actually find something to move.
local MAX_PASSES = 8

-- =========================================================================
-- compatibility helpers (CraftOS is Lua 5.1, tests may run on 5.4)
-- =========================================================================
local unpack = table.unpack or unpack

local function compileString(src, name)
  if loadstring then return loadstring(src, name) end
  return load(src, name)
end

local function nowMs()
  if os.epoch then
    local ok, t = pcall(os.epoch, "utc")
    if ok and type(t) == "number" then return t end
  end
  return math.floor(os.clock() * 1000)
end

local function fmtNum(n)
  n = math.floor(tonumber(n) or 0)
  local s = tostring(n)
  local sign = ""
  if s:sub(1, 1) == "-" then sign = "-"; s = s:sub(2) end
  local body = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  if body:sub(-1) == "," then body = body:sub(1, -2) end
  if body:sub(1, 1) == "," then body = body:sub(2) end
  return sign .. body
end

local function shortName(name)
  if type(name) ~= "string" then return "?" end
  return (name:match(":(.+)$")) or name
end

-- Peripheral names on a wired network look like "minecraft:chest_12": the
-- trailing number is the peripheral ID, the part before it is the device type.
-- The wall is sorted by (type, id, name), so chests fill from the smallest ID
-- up and barrels/chests/etc. never interleave with each other.
local function parsePeripheral(name)
  local base, num = name:match("^(.-)_(%d+)$")
  if base and base ~= "" then return base, tonumber(num) end
  return name, nil
end

local function peripheralRank(name)
  local kind, id = parsePeripheral(name)
  return { kind = kind, id = id or math.huge, name = name }
end

local function rankLess(a, b)
  if a.kind ~= b.kind then return a.kind < b.kind end
  if a.id ~= b.id then return a.id < b.id end
  return a.name < b.name
end

local function itemKey(item)
  return item.name .. "|" .. tostring(item.nbt or "")
end

-- Exempt items (whatever the exemption container holds) are invisible to every
-- movement phase: they are never packed, gathered, huddled, evicted or tidied.
local function isExempt(ctx, name)
  return ctx.exempt ~= nil and ctx.exempt[name] == true
end

local function readFile(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local data = f:read("*a")
  f:close()
  return data
end

local function writeFile(path, data)
  local f, err = io.open(path, "w")
  if not f then return false, err end
  f:write(data)
  f:close()
  return true
end

local function loadTableFile(path)
  local src = readFile(path)
  if not src then return nil end
  local fn, err = compileString(src, "@" .. path)
  if not fn then return nil, err end
  local ok, t = pcall(fn)
  if not ok then return nil, tostring(t) end
  if type(t) ~= "table" then return nil, "file did not return a table" end
  return t
end

local function quote(s)
  return string.format("%q", tostring(s))
end

local function today()
  local ok, s = pcall(os.date, "%Y-%m-%d %H:%M:%S")
  if ok and type(s) == "string" then return s end
  return "unknown date"
end

-- =========================================================================
-- module table
-- =========================================================================
local S = {}
S.VERSION = VERSION
S.CONFIG_FILE = "sort_config.lua"
S.STATE_FILE  = "sort_homes.lua"
S.REPORT_FILE = "sort_report.txt"
S.last = nil

-- =========================================================================
-- configuration
-- =========================================================================
local function defaultConfig()
  return {
    storages = {}, exclude = {}, mode = "group", evict = true,
    -- huddle: pull whole item kinds into the first chests (default on)
    huddle = true,
    -- exemption: the container on this side of the computer lists the item
    -- ids that must never be moved. false disables the exemption chest.
    exempt_side = "right",
    exempt = {},
    -- watch mode: the redstone side that starts a sorting run
    redstone_side = "top",
  }
end

local function normalizeConfig(t)
  local cfg = defaultConfig()
  if type(t.storages) == "table" then
    for _, v in ipairs(t.storages) do
      if type(v) == "string" and v ~= "" then cfg.storages[#cfg.storages + 1] = v end
    end
  end
  if type(t.exclude) == "table" then
    for _, v in ipairs(t.exclude) do
      if type(v) == "string" and v ~= "" then cfg.exclude[#cfg.exclude + 1] = v end
    end
  end
  if type(t.mode) == "string" then cfg.mode = t.mode end
  if t.evict == false then cfg.evict = false end
  if t.huddle == false then cfg.huddle = false end
  if type(t.exempt_side) == "string" and t.exempt_side ~= "" then
    cfg.exempt_side = t.exempt_side
  elseif t.exempt_side == false then
    cfg.exempt_side = false
  end
  if type(t.redstone_side) == "string" and t.redstone_side ~= "" then
    cfg.redstone_side = t.redstone_side
  end
  if type(t.exempt) == "table" then
    for _, v in ipairs(t.exempt) do
      if type(v) == "string" and v ~= "" then cfg.exempt[#cfg.exempt + 1] = v end
    end
  end
  return cfg
end

function S.loadConfig()
  if not readFile(S.CONFIG_FILE) then return nil end
  local t, err = loadTableFile(S.CONFIG_FILE)
  if not t then return nil, err end
  return normalizeConfig(t)
end

function S.saveConfig(cfg)
  local lines = {
    "-- SmartSorter configuration (" .. today() .. ")",
    "--",
    "-- storages: the chests that may be sorted. An empty list means",
    "--           auto-detect every inventory peripheral.",
    "-- exclude : devices that must never be touched (machines, train box...).",
    "-- mode    : default mode when you just type 'sort' (group, pack, tidy).",
    "return {",
    "  storages = {",
  }
  local names = {}
  for _, n in ipairs(cfg.storages or {}) do names[#names + 1] = n end
  table.sort(names)
  for _, n in ipairs(names) do lines[#lines + 1] = "    " .. quote(n) .. "," end
  lines[#lines + 1] = "  },"
  lines[#lines + 1] = "  exclude = {"
  local ex = {}
  for _, n in ipairs(cfg.exclude or {}) do ex[#ex + 1] = n end
  table.sort(ex)
  for _, n in ipairs(ex) do lines[#lines + 1] = "    " .. quote(n) .. "," end
  lines[#lines + 1] = "  },"
  lines[#lines + 1] = "  mode = " .. quote(cfg.mode or "group") .. ","
  lines[#lines + 1] = "  -- evict = false: never move other items out of a home chest."
  lines[#lines + 1] = "  evict = " .. tostring(cfg.evict ~= false) .. ","
  lines[#lines + 1] = "  -- huddle = false: never pull whole item kinds into the first chests."
  lines[#lines + 1] = "  huddle = " .. tostring(cfg.huddle ~= false) .. ","
  lines[#lines + 1] = "  -- exempt_side: the container on this side of the computer is read before"
  lines[#lines + 1] = "  -- every run. Whatever is inside it is never moved. false disables it."
  if cfg.exempt_side == false then
    lines[#lines + 1] = "  exempt_side = false,"
  else
    lines[#lines + 1] = "  exempt_side = " .. quote(cfg.exempt_side or "right") .. ","
  end
  lines[#lines + 1] = "  -- redstone_side: 'sort watch' waits for a signal on this side."
  lines[#lines + 1] = "  redstone_side = " .. quote(cfg.redstone_side or "top") .. ","
  lines[#lines + 1] = "  -- exempt: item ids that are never moved (auto-filled from the container)."
  lines[#lines + 1] = "  exempt = {"
  local ex2 = {}
  for _, n in ipairs(cfg.exempt or {}) do ex2[#ex2 + 1] = n end
  table.sort(ex2)
  for _, n in ipairs(ex2) do lines[#lines + 1] = "    " .. quote(n) .. "," end
  lines[#lines + 1] = "  },"
  lines[#lines + 1] = "}"
  return writeFile(S.CONFIG_FILE, table.concat(lines, "\n") .. "\n")
end

-- The state file remembers two things: which chest owns an item, and how many
-- items fit in one slot of it. Both are learned once, so a repeat run needs no
-- getItemDetail call at all. Deleting the file is always safe.
function S.loadState()
  local t = loadTableFile(S.STATE_FILE)
  local homes, caps = {}, {}
  if type(t) ~= "table" then return homes, caps end
  local function readMap(src, dst, check)
    if type(src) ~= "table" then return end
    for k, v in pairs(src) do
      if type(k) == "string" and check(v) then dst[k] = v end
    end
  end
  if type(t.homes) == "table" or type(t.caps) == "table" then
    readMap(t.homes, homes, function(v) return type(v) == "string" end)
    readMap(t.caps, caps, function(v) return type(v) == "number" and v >= 1 end)
  else
    -- state files written by SmartSorter 1.0 (flat key -> chest map)
    readMap(t, homes, function(v) return type(v) == "string" end)
  end
  return homes, caps
end

function S.saveState(homes, caps)
  local function sortedKeys(t)
    local keys = {}
    for k in pairs(t or {}) do keys[#keys + 1] = k end
    table.sort(keys)
    return keys
  end
  local lines = {
    "-- SmartSorter state (auto-generated, safe to delete).",
    "-- homes: the chest that owns an item.  caps: how many fit in one slot.",
    "return {",
    "  homes = {",
  }
  for _, k in ipairs(sortedKeys(homes)) do
    lines[#lines + 1] = "    [" .. quote(k) .. "] = " .. quote(homes[k]) .. ","
  end
  lines[#lines + 1] = "  },"
  lines[#lines + 1] = "  caps = {"
  for _, k in ipairs(sortedKeys(caps)) do
    lines[#lines + 1] = ("    [%s] = %d,"):format(quote(k), math.floor(caps[k]))
  end
  lines[#lines + 1] = "  },"
  lines[#lines + 1] = "}"
  return writeFile(S.STATE_FILE, table.concat(lines, "\n") .. "\n")
end

-- =========================================================================
-- progress output
-- =========================================================================
local function redrawLine()
  if term and term.clearLine and term.setCursorPos and term.getCursorPos then
    local ok, x, y = pcall(term.getCursorPos)
    if ok and type(y) == "number" then
      term.clearLine()
      term.setCursorPos(1, y)
      return true
    end
  end
  return false
end

function S.progress(ctx, text, force)
  if ctx.quiet then return end
  local now = nowMs()
  if not force and now - (ctx._lastDraw or -10000) < 150 then return end
  ctx._lastDraw = now
  if redrawLine() then
    write(text)
  elseif force then
    print(text)
  end
end

function S.progressDone(ctx, text)
  if ctx.quiet then return end
  redrawLine()
  print(text or "")
end

-- =========================================================================
-- peripheral discovery
-- =========================================================================
local function isStorage(p)
  return type(p) == "table"
    and type(p.list) == "function"
    and type(p.pushItems) == "function"
    and type(p.size) == "function"
end

function S.discover()
  local ok, names = pcall(peripheral.getNames)
  if not ok or type(names) ~= "table" then
    return {}, "peripheral.getNames() failed"
  end
  local sorted, ranks = {}, {}
  for _, n in ipairs(names) do
    sorted[#sorted + 1] = n
    ranks[n] = peripheralRank(n)
  end
  table.sort(sorted, function(a, b) return rankLess(ranks[a], ranks[b]) end)
  local devices = {}
  for _, name in ipairs(sorted) do
    local okWrap, p = pcall(peripheral.wrap, name)
    if okWrap and isStorage(p) then
      local kind = "inventory"
      local okType, ty = pcall(peripheral.getType, name)
      if okType and type(ty) == "string" then kind = ty end
      devices[#devices + 1] = { name = name, p = p, kind = kind, rank = ranks[name] }
    end
  end
  return devices
end

local function selectDevices(devices, cfg)
  local exclude, allow = {}, nil
  if cfg then
    for _, n in ipairs(cfg.exclude or {}) do exclude[n] = true end
    if cfg.storages and #cfg.storages > 0 then
      allow = {}
      for _, n in ipairs(cfg.storages) do allow[n] = true end
    end
  end
  local out, ignored, missing = {}, {}, {}
  local present = {}
  for _, d in ipairs(devices) do
    present[d.name] = true
    if exclude[d.name] then
      ignored[#ignored + 1] = d.name
    elseif allow and not allow[d.name] then
      ignored[#ignored + 1] = d.name
    else
      out[#out + 1] = d
    end
  end
  if allow then
    for n in pairs(allow) do
      if not present[n] then missing[#missing + 1] = n end
    end
    table.sort(missing)
  end
  table.sort(ignored)
  return out, ignored, missing
end

-- =========================================================================
-- exemption container
-- =========================================================================
-- The container directly on the chosen side of the computer is the "do not
-- touch" list. Whatever item ids are inside it are never moved, and the
-- container itself is not part of the storage wall. The list is a snapshot:
-- it is re-read on every run, so emptying the chest clears the list.
function S.readExemptContainer(side)
  if side == false or side == nil or side == "" then return nil, "disabled" end
  if type(peripheral) ~= "table" then return nil, "no peripheral API" end
  local okWrap, p = pcall(peripheral.wrap, side)
  if not okWrap then
    return nil, "cannot reach the " .. tostring(side) .. " side: " .. tostring(p)
  end
  if not p then return nil, "nothing attached on the " .. tostring(side) .. " side" end
  if not isStorage(p) then
    return nil, "the " .. tostring(side) .. " side is not an inventory"
  end
  local okList, items = pcall(p.list)
  if not okList or type(items) ~= "table" then
    return nil, "cannot read the " .. tostring(side) .. " container"
  end
  local names = {}
  for _, it in pairs(items) do
    if type(it) == "table" and type(it.name) == "string" then names[it.name] = true end
  end
  return names
end

local function sortedNames(set)
  local list = {}
  for n in pairs(set or {}) do list[#list + 1] = n end
  table.sort(list)
  return list
end

local function sameStrings(a, b)
  if #a ~= #b then return false end
  for i = 1, #a do
    if a[i] ~= b[i] then return false end
  end
  return true
end

-- Replace the list in the config with whatever the container holds now. The
-- list is kept when the container is not there, so a temporarily unloaded
-- chest does not silently drop every exemption.
function S.registerExempt(cfg, opts)
  opts = opts or {}
  local side = cfg.exempt_side
  if side == false then return nil end
  if type(side) ~= "string" or side == "" then side = "right" end
  local names, err = S.readExemptContainer(side)
  if not names then
    local have = #(cfg.exempt or {})
    if have > 0 then
      print(("Exemption: %s; keeping %d registered item id(s)."):format(err, have))
    elseif opts.verbose then
      print("Exemption: " .. err .. ".")
    end
    return nil
  end
  local list = sortedNames(names)
  local changed = not sameStrings(list, cfg.exempt or {})
  cfg.exempt = list
  if opts.dry then
    print(("Exemption (dry run): %d item id(s) would be registered from the %s container.")
      :format(#list, side))
  else
    if changed then
      local ok, werr = S.saveConfig(cfg)
      if not ok then
        print("Warning: could not write " .. S.CONFIG_FILE .. ": " .. tostring(werr))
      end
    end
    print(("Exemption: %d item id(s) registered from the %s container.")
      :format(#list, side))
  end
  return list
end

-- =========================================================================
-- redstone control (watch mode)
-- =========================================================================
-- One lever or button on the redstone side is enough to run the sorter: a
-- signal starts a run, releasing it back to low re-arms the trigger.
local function redstoneInput(side)
  if type(redstone) ~= "table" or type(redstone.getInput) ~= "function" then
    return nil, "the redstone API is not available"
  end
  local ok, v = pcall(redstone.getInput, side)
  if not ok then return nil, tostring(v) end
  return v and true or false
end

local function waitForRedstone(side)
  local v, err = redstoneInput(side)
  if v == nil then return false, err end
  if v then return true end
  while true do
    local ok, ev = pcall(os.pullEvent, "redstone")
    if not ok then return false, tostring(ev) end
    v = redstoneInput(side)
    if v == nil then return false, "redstone input disappeared" end
    if v then return true end
  end
end

local function waitForRedstoneLow(side)
  while true do
    local v = redstoneInput(side)
    if not v then return true end
    pcall(os.pullEvent, "redstone")
  end
end

-- =========================================================================
-- model
-- =========================================================================
function S.newContext(opts)
  opts = opts or {}
  local ctx = {
    dry = opts.dry and true or false,
    verbose = opts.verbose and true or false,
    quiet = opts.quiet and true or false,
    homes = opts.homes or {},
    caps = opts.caps or {},
    -- eviction: free room in a home chest by moving other items out first
    evict = opts.evict ~= false,
    evictBudget = opts.evictBudget,
    -- huddle: pull whole item kinds into the first chests (default on)
    huddle = opts.huddle ~= false,
    -- exempt item ids: never moved by any phase; built from a list of names
    exempt = {},
    exemptSide = opts.exemptSide,
    chests = {},
    byName = {},
    cap = {},
    stats = {
      moves = 0,
      items = 0,
      packMoves = 0,
      groupMoves = 0,
      tidyMoves = 0,
      pushCalls = 0,
      evicted = 0,
      evictStuck = 0,
      huddleMoves = 0,
      exemptChests = 0,
      partial = {},
      errors = {},
      tidyWarnings = {},
    },
  }
  -- Never forget a stack size that an earlier run already learned, even if that
  -- item is not in the storage right now: the state file is rewritten from
  -- ctx.cap at the end of every run.
  for k, v in pairs(ctx.caps) do ctx.cap[k] = v end
  if type(opts.exempt) == "table" then
    for _, name in ipairs(opts.exempt) do
      if type(name) == "string" and name ~= "" then ctx.exempt[name] = true end
    end
  end
  return ctx
end

function S.scanChest(chest)
  local okSize, size = pcall(chest.p.size)
  if not okSize or type(size) ~= "number" or size < 1 then
    return false, "cannot read size"
  end
  chest.size = math.floor(size)
  chest.slots = {}
  chest.used = 0
  local okList, items = pcall(chest.p.list)
  if not okList or type(items) ~= "table" then
    return false, "cannot read item list"
  end
  for slot, item in pairs(items) do
    if type(slot) == "number" and slot >= 1 and slot <= chest.size
       and type(item) == "table" and type(item.name) == "string"
       and type(item.count) == "number" and item.count > 0 then
      chest.slots[slot] = {
        name = item.name,
        nbt = item.nbt,
        count = math.floor(item.count),
        key = itemKey(item),
      }
      chest.used = chest.used + 1
    end
  end
  return true
end

function S.loadChests(ctx, devices)
  for _, dev in ipairs(devices) do
    local chest = {
      name = dev.name, p = dev.p, kind = dev.kind, size = 0, slots = {}, used = 0,
      rank = dev.rank or peripheralRank(dev.name),
    }
    local ok, err = S.scanChest(chest)
    if ok then
      chest.ci = #ctx.chests + 1
      ctx.chests[#ctx.chests + 1] = chest
      ctx.byName[chest.name] = chest
    else
      ctx.stats.errors[#ctx.stats.errors + 1] = "skipped " .. dev.name .. ": " .. tostring(err)
    end
    S.progress(ctx, "Scanning... " .. #ctx.chests .. "/" .. #devices)
  end
  S.progressDone(ctx, nil)
  return #ctx.chests
end

local function freeSlots(chest)
  local free = {}
  for s = 1, chest.size do
    if not chest.slots[s] then free[#free + 1] = s end
  end
  return free
end

-- How many items of this kind fit into one slot. getItemDetail().maxCount is
-- the stack size of the item; getItemLimit() is the fallback for older builds.
function S.capOf(ctx, key, chest, slot)
  local cached = ctx.cap[key] or ctx.caps[key]
  if cached then
    ctx.cap[key] = cached
    return cached
  end
  local cap = 64
  if chest and slot and chest.slots[slot] then
    local ok, det = pcall(chest.p.getItemDetail, slot)
    if ok and type(det) == "table" then
      if type(det.maxCount) == "number" and det.maxCount > 0 then
        cap = math.floor(det.maxCount)
      elseif type(chest.p.getItemLimit) == "function" then
        local ok2, lim = pcall(chest.p.getItemLimit, slot)
        if ok2 and type(lim) == "number" and lim > 0 then cap = math.floor(lim) end
      end
    end
    if cap < 1 then cap = 1 end
  end
  ctx.cap[key] = cap
  return cap
end

-- =========================================================================
-- moving items
-- =========================================================================
local function moveItem(ctx, src, fromSlot, amount, dst, toSlot)
  local it = src.slots[fromSlot]
  if not it then return 0 end
  if isExempt(ctx, it.name) then return 0 end
  if amount > it.count then amount = it.count end
  -- Never call pushItems when the destination slot has no room: on a real
  -- server every such call is a wasted game tick, and blindly pushing whole
  -- stacks is what made the original optStore leave items scattered.
  local cap = S.capOf(ctx, it.key, src, fromSlot)
  local dstNow = dst.slots[toSlot]
  local room = cap - (dstNow and dstNow.count or 0)
  if room <= 0 then return 0 end
  if amount > room then amount = room end
  local moved
  if ctx.dry then
    moved = amount
  else
    local ok, res = pcall(src.p.pushItems, dst.name, fromSlot, amount, toSlot)
    ctx.stats.pushCalls = ctx.stats.pushCalls + 1
    if not ok then
      ctx.stats.errors[#ctx.stats.errors + 1] =
        ("pushItems %s:%d -> %s:%s failed: %s"):format(
          src.name, fromSlot, dst.name, tostring(toSlot), tostring(res))
      return 0
    end
    moved = math.floor(tonumber(res) or 0)
    if moved < 0 then moved = 0 end
  end
  if moved <= 0 then return 0 end
  if moved > it.count then moved = it.count end

  it.count = it.count - moved
  if it.count <= 0 then
    src.slots[fromSlot] = nil
    src.used = src.used - 1
  end
  local d = dst.slots[toSlot]
  if d then
    d.count = d.count + moved
  else
    dst.slots[toSlot] = { name = it.name, nbt = it.nbt, key = it.key, count = moved }
    dst.used = dst.used + 1
  end
  ctx.stats.moves = ctx.stats.moves + 1
  ctx.stats.items = ctx.stats.items + moved
  S.progress(ctx, ("Moving... %d moves, %d items"):format(ctx.stats.moves, ctx.stats.items))
  if ctx.verbose then
    print(("  %5d x %-30s %s:%d -> %s:%d"):format(
      moved, shortName(it.name), shortName(src.name), fromSlot, shortName(dst.name), toSlot))
  end
  return moved
end
S.moveItem = moveItem

-- =========================================================================
-- phase 1: pack partial stacks inside every chest
-- =========================================================================
local function packChest(ctx, chest)
  local groups, keys = {}, {}
  for slot, it in pairs(chest.slots) do
    if not isExempt(ctx, it.name) then
      local g = groups[it.key]
      if not g then
        g = {}
        groups[it.key] = g
        keys[#keys + 1] = it.key
      end
      g[#g + 1] = slot
    end
  end
  table.sort(keys)
  local moved = 0
  for _, key in ipairs(keys) do
    local slots = groups[key]
    if #slots > 1 then
      local first = chest.slots[slots[1]]
      local cap = S.capOf(ctx, key, chest, first and slots[1])
      -- Start from the fullest stack that still has room, so a second run over
      -- an already packed chest does no pushes at all: every merge that can
      -- happen happens, and the fullest stack is the first target.
      local function fullestWithRoom(skip)
        local best
        for _, slot in ipairs(slots) do
          local it = chest.slots[slot]
          if it and slot ~= skip and it.count < cap then
            if not best or it.count > chest.slots[best].count then best = slot end
          end
        end
        return best
      end
      local progress = true
      while progress do
        progress = false
        local target = fullestWithRoom(nil)
        if not target then break end
        for _, src in ipairs(slots) do
          local it = chest.slots[src]
          if it and src ~= target and it.count < cap then
            local cur = chest.slots[target]
            if not cur or cur.count >= cap then break end
            local n = moveItem(ctx, chest, src, it.count, chest, target)
            if n > 0 then
              moved = moved + n
              progress = true
            end
          end
        end
        -- if the target filled up, the loop starts again with a fresh target
      end
    end
  end
  return moved
end

function S.compact(ctx)
  local before = ctx.stats.moves
  for i = 1, #ctx.chests do
    local chest = ctx.chests[i]
    packChest(ctx, chest)
    S.progress(ctx, ("Packing chest %d/%d..."):format(i, #ctx.chests))
  end
  S.progressDone(ctx, nil)
  return ctx.stats.moves - before
end

-- =========================================================================
-- phase 2: gather every stack of an item into one home chest
-- =========================================================================
local function buildIndex(ctx)
  local byKey = {}
  for ci, chest in ipairs(ctx.chests) do
    for slot, it in pairs(chest.slots) do
      if not isExempt(ctx, it.name) then
      local e = byKey[it.key]
      if not e then
        e = { key = it.key, name = it.name, nbt = it.nbt, total = 0, locs = {}, byChest = {} }
        byKey[it.key] = e
      end
      e.total = e.total + it.count
      e.locs[#e.locs + 1] = { ci = ci, slot = slot }
      local c = e.byChest[ci]
      if not c then
        c = { count = 0, slots = {} }
        e.byChest[ci] = c
      end
      c.count = c.count + it.count
      c.slots[#c.slots + 1] = slot
      end
    end
  end
  return byKey
end

-- Where can a stack of this item move when it has to leave 'from'? Preference:
-- the item's own home chest, then any chest that already holds that item and
-- has room, then any chest with a free slot. Peripheral order breaks ties, so
-- the stack lands as close to its home as possible.
local function relocationFor(ctx, from, it, cap)
  -- Only a slot that can absorb the WHOLE stack is a valid destination: a
  -- partial move would leave the source slot occupied, so the home chest would
  -- still be clogged and the eviction would have achieved nothing.
  local function absorbIn(chest)
    local best, bestCount
    for slot, other in pairs(chest.slots) do
      if other.key == it.key and other.count < cap then
        local room = cap - other.count
        if room >= it.count and (not best or other.count < bestCount) then
          best, bestCount = slot, other.count
        end
      end
    end
    return best
  end
  local homeName = ctx.homes[it.key]
  if homeName and homeName ~= from.name then
    local hc = ctx.byName[homeName]
    if hc then
      local slot = absorbIn(hc)
      if slot then return hc, slot end
      local free = freeSlots(hc)
      if free[1] then return hc, free[1] end
    end
  end
  for _, chest in ipairs(ctx.chests) do
    if chest ~= from then
      local slot = absorbIn(chest)
      if slot then return chest, slot end
    end
  end
  for _, chest in ipairs(ctx.chests) do
    if chest ~= from then
      local free = freeSlots(chest)
      if free[1] then return chest, free[1] end
    end
  end
  return nil
end

-- Move one stack of some other item out of this chest to free a slot there.
-- Stacks of the item being gathered never move, and neither does an item whose
-- home is this chest: it would only come back on the next pass.
local function evictOne(ctx, chest, keepKey)
  local cands = {}
  for slot, it in pairs(chest.slots) do
    local homeName = ctx.homes[it.key]
    if it.key ~= keepKey and homeName ~= chest.name
       and not isExempt(ctx, it.name) then
      cands[#cands + 1] = { slot = slot, it = it, known = homeName ~= nil }
    end
  end
  table.sort(cands, function(a, b)
    if a.known ~= b.known then return a.known end
    return a.slot < b.slot
  end)
  for _, c in ipairs(cands) do
    local cap = S.capOf(ctx, c.it.key, chest, c.slot)
    local dst, toSlot = relocationFor(ctx, chest, c.it, cap)
    if dst then
      local moved = moveItem(ctx, chest, c.slot, c.it.count, dst, toSlot)
      -- success means the slot is actually free now; a partial move would not
      -- make room, so keep looking at the other candidates
      if moved > 0 and chest.slots[c.slot] == nil then
        ctx.stats.evicted = (ctx.stats.evicted or 0) + 1
        if ctx.verbose then
          print(("  evict %s x%d: %s -> %s")
            :format(shortName(c.it.name), moved, shortName(chest.name), shortName(dst.name)))
        end
        return true
      end
    end
  end
  return false
end

local function mergeOne(ctx, e)
  local cands = {}
  for ci, c in pairs(e.byChest) do
    local chest = ctx.chests[ci]
    local cap = S.capOf(ctx, e.key, chest, c.slots[1])
    if cap < 1 then cap = 1 end
    local need = math.ceil(e.total / cap)
    local free = #freeSlots(chest)
    local have = #c.slots + free
    cands[#cands + 1] = { ci = ci, cap = cap, free = free, need = need, fits = have >= need }
  end
  if #cands == 0 then return end

  -- Peripheral order decides the home: a chest that can swallow the whole item
  -- wins, and among those the smallest peripheral ID wins. When no chest can
  -- hold it whole, the smallest ID is filled first anyway, evicting other items
  -- if that is allowed - exactly the "clear the landing spot" behaviour.
  table.sort(cands, function(a, b)
    if a.fits ~= b.fits then return a.fits end
    return a.ci < b.ci
  end)
  local home = cands[1]
  local homeChest = ctx.chests[home.ci]
  local cap = home.cap

  local function targetsOf()
    local targets = {}
    local existing = {}
    for slot, it in pairs(homeChest.slots) do
      if it.key == e.key and it.count < cap then existing[#existing + 1] = slot end
    end
    table.sort(existing, function(a, b)
      local ca = homeChest.slots[a] and homeChest.slots[a].count or 0
      local cb = homeChest.slots[b] and homeChest.slots[b].count or 0
      if ca ~= cb then return ca < cb end
      return a < b
    end)
    for _, slot in ipairs(existing) do targets[#targets + 1] = slot end
    for _, slot in ipairs(freeSlots(homeChest)) do targets[#targets + 1] = slot end
    return targets
  end

  local sources = {}
  for ci, c in pairs(e.byChest) do
    if ci ~= home.ci then
      for _, slot in ipairs(c.slots) do
        sources[#sources + 1] = { ci = ci, slot = slot }
      end
    end
  end
  table.sort(sources, function(a, b)
    if a.ci ~= b.ci then return a.ci < b.ci end
    return a.slot < b.slot
  end)

  local targets = targetsOf()
  local ti = 1
  local left = 0
  for _, loc in ipairs(sources) do
    local srcChest = ctx.chests[loc.ci]
    while srcChest.slots[loc.slot] do
      if ti > #targets then
        -- The landing chest is clogged. Move other items out of it and try
        -- again, but only when eviction is allowed and the budget is not spent.
        -- Only bother when the whole item could fit in this chest at all:
        -- an item that is larger than a chest can never be gathered, so
        -- evicting for it would just shuffle the wall every pass.
        local canEvict = ctx.evict
          and home.need <= homeChest.size
          and ctx.stats.evicted < (ctx.evictBudget or math.huge)
        if canEvict and evictOne(ctx, homeChest, e.key) then
          targets = targetsOf()
          ti = 1
        else
          if ctx.evict then
            ctx.stats.evictStuck = (ctx.stats.evictStuck or 0) + 1
          end
          break
        end
      end
      local it = srcChest.slots[loc.slot]
      local n = moveItem(ctx, srcChest, loc.slot, it.count, homeChest, targets[ti])
      if n == 0 or srcChest.slots[loc.slot] then ti = ti + 1 end
    end
    if srcChest.slots[loc.slot] then left = left + 1 end
  end
  if left > 0 then
    local chests = 0
    for _ in pairs(e.byChest) do chests = chests + 1 end
    ctx.stats.partial[#ctx.stats.partial + 1] = {
      name = e.name, total = e.total, chests = chests, left = left,
    }
  end
end

function S.group(ctx)
  local before = ctx.stats.moves
  local byKey = buildIndex(ctx)
  local work = {}
  for _, e in pairs(byKey) do
    local n = 0
    for _ in pairs(e.byChest) do n = n + 1 end
    e.chestCount = n
    if n > 1 then work[#work + 1] = e end
  end
  table.sort(work, function(a, b)
    if a.chestCount ~= b.chestCount then return a.chestCount > b.chestCount end
    if a.total ~= b.total then return a.total > b.total end
    return a.key < b.key
  end)
  ctx.stats.itemsToGroup = #work
  for i, e in ipairs(work) do
    mergeOne(ctx, e)
    S.progress(ctx, ("Grouping item %d/%d..."):format(i, #work))
  end
  S.progressDone(ctx, nil)
  return ctx.stats.moves - before
end

-- =========================================================================
-- phase 3: huddle - pull whole item kinds into the first chests
-- =========================================================================
-- Grouping gives every item one home chest, but it only moves items that are
-- already spread over several chests. When every item already lives in exactly
-- one chest, grouping has nothing to do and the wall stays "one kind per
-- chest". Huddling fills the wall from chest_0: a whole kind is moved into the
-- earliest chest that has room for all of it, so the tail of the wall ends up
-- empty. A kind only moves when it fits completely - it never becomes split -
-- and moves always go to an earlier chest, so the wall cannot oscillate and a
-- second run has nothing to do. Items larger than one chest are left alone.
local MAX_HUDDLE_PASSES = 8

local function kindStacks(ctx, e)
  local out = {}
  for ci, c in pairs(e.byChest) do
    for _, slot in ipairs(c.slots) do
      local it = ctx.chests[ci].slots[slot]
      if it then out[#out + 1] = { ci = ci, slot = slot, count = it.count } end
    end
  end
  table.sort(out, function(a, b)
    if a.ci ~= b.ci then return a.ci < b.ci end
    return a.slot < b.slot
  end)
  return out
end

function S.huddle(ctx)
  local before = ctx.stats.moves
  for _ = 1, MAX_HUDDLE_PASSES do
    local byKey = buildIndex(ctx)
    local todo = {}
    for _, e in pairs(byKey) do
      local stacks = kindStacks(ctx, e)
      if #stacks > 0 then
        local minCi, maxCi = stacks[1].ci, stacks[#stacks].ci
        -- Every kind that still has a stack beyond chest_0 is a candidate: the
        -- whole kind may simply live in a later chest. Kinds already in chest_0
        -- stay put, and split kinds were merged by group before this phase.
        if maxCi > 1 then
          todo[#todo + 1] = { e = e, stacks = stacks, minCi = minCi, maxCi = maxCi }
        end
      end
    end
    -- first-fit decreasing: big kinds claim room first, so the wall packs
    -- tightly. The key breaks ties, so two runs make the same choices.
    table.sort(todo, function(a, b)
      if a.e.total ~= b.e.total then return a.e.total > b.e.total end
      return a.e.key < b.e.key
    end)
    local movedAny = false
    for _, job in ipairs(todo) do
      local e, stacks = job.e, job.stacks
      local target, targetChest
      for ci = 1, job.minCi do
        local chest = ctx.chests[ci]
        local inTarget = 0
        for _, s in ipairs(stacks) do
          if s.ci == ci then inTarget = inTarget + 1 end
        end
        local movable = #stacks - inTarget
        if movable > 0 and #freeSlots(chest) >= movable then
          target, targetChest = ci, chest
          break
        end
      end
      -- no earlier chest can swallow the whole kind: leave it where it is
      if target and target < job.maxCi then
        local free = freeSlots(targetChest)
        local fi = 1
        local ok = true
        for _, s in ipairs(stacks) do
          if s.ci ~= target then
            local src = ctx.chests[s.ci]
            local it = src.slots[s.slot]
            if it then
              local want = it.count
              local dstSlot = free[fi]
              if not dstSlot then ok = false; break end
              local n = moveItem(ctx, src, s.slot, want, targetChest, dstSlot)
              if n ~= want or src.slots[s.slot] ~= nil then ok = false; break end
              fi = fi + 1
            end
          end
        end
        if ok then
          movedAny = true
        else
          -- very unlikely (pushItems may refuse); stop huddling and report it
          ctx.stats.errors[#ctx.stats.errors + 1] =
            ("huddle stopped at %s"):format(shortName(e.name))
          break
        end
      end
    end
    if not movedAny then break end
  end
  ctx.stats.huddleMoves = (ctx.stats.huddleMoves or 0) + (ctx.stats.moves - before)
  return ctx.stats.moves - before
end

-- =========================================================================
-- phase 4: tidy one chest (item blocks contiguous, alphabetical)
-- =========================================================================
local function tidyChest(ctx, chest)
  local used = {}
  for slot in pairs(chest.slots) do used[#used + 1] = slot end
  local k = #used
  if k < 1 then return 0 end
  table.sort(used)
  -- already arranged: slots 1..k occupied, keys ascending, full stacks first
  local function arranged()
    for pos = 1, k do
      local it = chest.slots[pos]
      if not it then return false end
      if pos > 1 then
        local prev = chest.slots[pos - 1]
        if it.key == prev.key then
          if prev.count < it.count then return false end
        elseif it.key < prev.key then
          return false
        end
      end
    end
    return true
  end
  if arranged() then return 0 end
  -- rearranging needs one empty slot as scratch; a completely full chest
  -- cannot be reordered without deleting items, so leave it alone
  if k >= chest.size then return 0, "chest is full" end

  local tokens = {}
  for i = 1, k do
    local it = chest.slots[used[i]]
    tokens[i] = { id = i, key = it.key, count = it.count, name = it.name, nbt = it.nbt }
  end
  table.sort(tokens, function(a, b)
    if a.key ~= b.key then return a.key < b.key end
    return a.count > b.count
  end)

  local targetOf, loc = {}, {}
  for pos = 1, k do targetOf[tokens[pos].id] = pos end
  for id = 1, k do loc[id] = used[id] end

  local function tokenAt()
    local at = {}
    for id = 1, k do if loc[id] then at[loc[id]] = id end end
    return at
  end
  local function findFree()
    for s = 1, chest.size do
      if not chest.slots[s] then return s end
    end
    return nil
  end
  local function allPlaced()
    for id = 1, k do
      if loc[id] ~= targetOf[id] then return false end
    end
    return true
  end

  local before = ctx.stats.moves
  local guard, limit = 0, 8 * k + 32
  while not allPlaced() do
    guard = guard + 1
    if guard > limit then return ctx.stats.moves - before, "arrangement gave up" end
    local at = tokenAt()
    local placed = false
    for id = 1, k do
      if loc[id] ~= targetOf[id] and chest.slots[targetOf[id]] == nil then
        local from = loc[id]
        local cnt = chest.slots[from].count
        local n = moveItem(ctx, chest, from, cnt, chest, targetOf[id])
        if n ~= cnt then return ctx.stats.moves - before, "arrangement move failed" end
        loc[id] = targetOf[id]
        placed = true
        break
      end
    end
    if not placed then
      local stuck
      for id = 1, k do
        if loc[id] ~= targetOf[id] then stuck = id; break end
      end
      if not stuck then break end
      local blocker = at[targetOf[stuck]]
      local hole = findFree()
      if not blocker or not hole then return ctx.stats.moves - before, "no free slot" end
      local cnt = chest.slots[targetOf[stuck]].count
      local n = moveItem(ctx, chest, targetOf[stuck], cnt, chest, hole)
      if n ~= cnt then return ctx.stats.moves - before, "arrangement move failed" end
      loc[blocker] = hole
    end
  end
  return ctx.stats.moves - before
end

function S.tidy(ctx)
  local before = ctx.stats.moves
  for i = 1, #ctx.chests do
    local chest = ctx.chests[i]
    -- A chest that holds even one exempt item is left alone as a whole: tidying
    -- it would move the exempt item, and the exemption container is the rule.
    local blocked = false
    for _, it in pairs(chest.slots) do
      if isExempt(ctx, it.name) then blocked = true; break end
    end
    if blocked then
      ctx.stats.exemptChests = (ctx.stats.exemptChests or 0) + 1
    else
      local moved, warning = tidyChest(ctx, chest)
      if warning then
        ctx.stats.tidyWarnings[#ctx.stats.tidyWarnings + 1] =
          ("%s: %s"):format(chest.name, warning)
      end
    end
    S.progress(ctx, ("Tidying chest %d/%d..."):format(i, #ctx.chests))
  end
  S.progressDone(ctx, nil)
  return ctx.stats.moves - before
end

-- =========================================================================
-- full pipeline
-- =========================================================================
function S.run(ctx, mode)
  local t0 = nowMs()
  if ctx.evict and not ctx.evictBudget then
    local slots = 0
    for _, chest in ipairs(ctx.chests) do slots = slots + chest.size end
    ctx.evictBudget = math.max(32, slots * 2)
  end
  local packTotal, groupTotal, huddleTotal, passes = 0, 0, 0, 0
  if mode == "pack" then
    S.compact(ctx)
  else
    repeat
      passes = passes + 1
      local passStart = ctx.stats.moves
      ctx.stats.partial = {}
      local m1 = ctx.stats.moves
      S.compact(ctx)
      packTotal = packTotal + (ctx.stats.moves - m1)
      local m2 = ctx.stats.moves
      S.group(ctx)
      groupTotal = groupTotal + (ctx.stats.moves - m2)
      local m3 = ctx.stats.moves
      if ctx.huddle then S.huddle(ctx) end
      huddleTotal = huddleTotal + (ctx.stats.moves - m3)
      -- Learn the homes from where the items really are now, so the next pass
      -- (and a later run that loads the state file) makes the same decisions.
      ctx.homes = S.buildHomes(ctx)
    until ctx.stats.moves == passStart or passes >= MAX_PASSES
  end
  ctx.passes = passes
  ctx.stats.packMoves = packTotal
  ctx.stats.groupMoves = groupTotal
  ctx.stats.huddleMoves = huddleTotal
  local t1 = nowMs()
  local m3 = ctx.stats.moves
  if mode == "tidy" then S.tidy(ctx) end
  ctx.stats.tidyMoves = ctx.stats.moves - m3
  local t3 = nowMs()
  ctx.timing = {
    sort = t1 - t0,
    tidy = t3 - t1,
    total = t3 - t0,
  }
end

-- =========================================================================
-- metrics / summary
-- =========================================================================
function S.metrics(ctx)
  local m = {
    chests = #ctx.chests,
    slots = 0,
    used = 0,
    items = 0,
    kinds = 0,
    split = 0,
    splitItems = {},
    exempt = 0,
    exemptItems = 0,
  }
  local byKey = {}
  local exemptKeys = {}
  for _, chest in ipairs(ctx.chests) do
    m.slots = m.slots + chest.size
    m.used = m.used + chest.used
    for _, it in pairs(chest.slots) do
      if isExempt(ctx, it.name) then
        m.exemptItems = m.exemptItems + it.count
        exemptKeys[it.name] = true
      else
        m.items = m.items + it.count
        local e = byKey[it.key]
        if not e then
          e = { name = it.name, nbt = it.nbt, total = 0, chests = {} }
          byKey[it.key] = e
        end
        e.total = e.total + it.count
        e.chests[chest.name] = true
      end
    end
  end
  for _ in pairs(exemptKeys) do m.exempt = m.exempt + 1 end
  for _, e in pairs(byKey) do
    m.kinds = m.kinds + 1
    local n = 0
    for _ in pairs(e.chests) do n = n + 1 end
    if n > 1 then
      m.split = m.split + 1
      m.splitItems[#m.splitItems + 1] = { name = e.name, total = e.total, chests = n }
    end
  end
  table.sort(m.splitItems, function(a, b)
    if a.chests ~= b.chests then return a.chests > b.chests end
    if a.total ~= b.total then return a.total > b.total end
    return a.name < b.name
  end)
  m.free = m.slots - m.used
  return m
end

function S.buildHomes(ctx)
  local perChest = {}
  for _, chest in ipairs(ctx.chests) do
    for _, it in pairs(chest.slots) do
      if not isExempt(ctx, it.name) then
        local t = perChest[it.key]
        if not t then t = {}; perChest[it.key] = t end
        t[chest.name] = (t[chest.name] or 0) + it.count
      end
    end
  end
  local rankOf = {}
  for _, chest in ipairs(ctx.chests) do
    rankOf[chest.name] = chest.rank or peripheralRank(chest.name)
  end
  local homes = {}
  for key, t in pairs(perChest) do
    local names = {}
    for name in pairs(t) do names[#names + 1] = name end
    -- the biggest pile wins; a tie goes to the smallest peripheral ID
    table.sort(names, function(a, b)
      if t[a] ~= t[b] then return t[a] > t[b] end
      return rankLess(rankOf[a] or peripheralRank(a), rankOf[b] or peripheralRank(b))
    end)
    if names[1] then homes[key] = names[1] end
  end
  return homes
end

local function seconds(ms)
  return ("%.2fs"):format(ms / 1000)
end

function S.printSummary(ctx, before, after, mode)
  local st = ctx.stats
  print("")
  print("--------------------------------------------------")
  if st.moves == 0 then
    print("Already sorted: nothing to move.")
  else
    print(("Sorted: %d move(s), %d item(s), %s"):format(st.moves, st.items, seconds(ctx.timing.total)))
    print(("  pack %d / group %d / huddle %d / tidy %d move(s)%s"):format(
      st.packMoves, st.groupMoves, st.huddleMoves or 0, st.tidyMoves,
      (ctx.passes and ctx.passes > 1) and (", " .. ctx.passes .. " passes") or ""))
  end
  print(("Chests %d  |  slots %d  |  free %d -> %d"):format(after.chests, after.slots, before.free, after.free))
  print(("Items  %d kind(s)  |  split over >1 chest: %d -> %d"):format(after.kinds, before.split, after.split))
  if (after.exempt or 0) > 0 then
    print(("Exempt   %d kind(s) / %s item(s) are never moved."):format(after.exempt, fmtNum(after.exemptItems)))
  end
  if (st.exemptChests or 0) > 0 then
    print(("%d chest(s) hold exempt items and were not tidied."):format(st.exemptChests))
  end
  if (st.evicted or 0) > 0 then
    print(("Evicted %d stack(s) of other items to make room."):format(st.evicted))
  end
  if #st.partial > 0 then
    print(("Items that cannot be fully gathered (%d):"):format(#st.partial))
    local shown = 0
    for _, p in ipairs(st.partial) do
      if shown >= 10 then
        print(("  ... see %s"):format(S.REPORT_FILE))
        break
      end
      print(("  %-34s %8s items / %d chest(s)"):format(shortName(p.name), fmtNum(p.total), p.chests))
      shown = shown + 1
    end
  end
  if #st.tidyWarnings > 0 then
    print(("%d chest(s) could not be tidied (see report)."):format(#st.tidyWarnings))
  end
  if #st.errors > 0 then
    print(("%d warning(s), see %s."):format(#st.errors, S.REPORT_FILE))
  end
  print("--------------------------------------------------")
end

function S.writeReport(ctx, before, after, mode, opts)
  local st = ctx.stats
  local lines = {
    ("SmartSorter v%s report (%s)"):format(VERSION, today()),
    ("mode=%s dry=%s chests=%d"):format(mode, tostring(ctx.dry), after.chests),
    "",
    ("moves      : %d pushes / %d items"):format(st.moves, st.items),
    ("phases     : pack %d, group %d, huddle %d, tidy %d, passes %d"):format(
      st.packMoves, st.groupMoves, st.huddleMoves or 0, st.tidyMoves, ctx.passes or 0),
    ("evictions  : %d stack(s) of other items moved out of the way"):format(st.evicted or 0),
    ("evict off  : %s"):format(tostring(ctx.evict == false)),
    ("huddle off : %s"):format(tostring(ctx.huddle == false)),
    ("exempt     : %d kind(s) / %d item(s) never moved"):format(after.exempt or 0, after.exemptItems or 0),
    ("time       : %s"):format(seconds(ctx.timing and ctx.timing.total or 0)),
    ("slots      : %d total, %d used, %d free (before: %d free)"):format(after.slots, after.used, after.free, before.free),
    ("item kinds : %d (before: %d)"):format(after.kinds, before.kinds),
    ("split items: %d (before: %d)"):format(after.split, before.split),
    "",
    "Still split over more than one chest:",
  }
  if #after.splitItems == 0 then
    lines[#lines + 1] = "  (none)"
  else
    for _, e in ipairs(after.splitItems) do
      lines[#lines + 1] = ("  %-40s %9d items in %d chest(s)"):format(shortName(e.name), e.total, e.chests)
    end
  end
  if #st.partial > 0 then
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Gathering stopped early (no room left in the home chest):"
    for _, p in ipairs(st.partial) do
      lines[#lines + 1] = ("  %-40s %9d items, %d chest(s), %d stack(s) left behind")
        :format(shortName(p.name), p.total, p.chests, p.left)
    end
  end
  if #st.tidyWarnings > 0 then
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Tidy warnings:"
    for _, w in ipairs(st.tidyWarnings) do lines[#lines + 1] = "  " .. w end
  end
  if #st.errors > 0 then
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Errors / skipped devices:"
    for _, w in ipairs(st.errors) do lines[#lines + 1] = "  " .. w end
  end
  return writeFile(S.REPORT_FILE, table.concat(lines, "\n") .. "\n")
end

-- =========================================================================
-- commands
-- =========================================================================
local MODES = {
  scan = true, setup = true, pack = true, group = true, tidy = true,
  watch = true, help = true,
}

-- The exemption container sits directly on this side of the computer. A nil
-- setting means the default side; false disables the exemption container.
local function exemptSideOf(cfg)
  local side = cfg and cfg.exempt_side
  if side == nil then return "right" end
  return side
end

function S.parseArgs(args)
  local opts = { dry = false, yes = false, verbose = false, quiet = false }
  for i = 1, #(args or {}) do
    local a = tostring(args[i])
    if a == "--dry" then opts.dry = true
    elseif a == "--yes" or a == "-y" then opts.yes = true
    elseif a == "--verbose" or a == "-v" then opts.verbose = true
    elseif a == "--quiet" or a == "-q" then opts.quiet = true
    elseif a == "--no-evict" then opts.evict = false
    elseif a == "--no-huddle" then opts.huddle = false
    elseif a == "--once" then opts.once = true
    elseif a == "--help" or a == "-h" then opts.mode = "help"
    elseif a:sub(1, 2) == "--" then opts.unknown = a
    elseif MODES[a] then opts.mode = a
    else opts.unknown = a end
  end
  return opts
end

function S.printHelp()
  print("SmartSorter v" .. VERSION .. " - gather identical items in your storage")
  print("")
  print("Usage: sort [mode] [options]")
  print("")
  print("Modes:")
  print("  group    pack stacks, gather each item into one chest, then huddle (default)")
  print("  pack     only pack stacks inside every chest (fastest, no cross-chest moves)")
  print("  tidy     group + arrange each chest so each item sits in one block")
  print("  watch    wait for a redstone signal, then sort; repeat until stopped")
  print("  scan     list the inventory peripherals that are reachable right now")
  print("  setup    rebuild " .. S.CONFIG_FILE .. " from the current devices")
  print("  help     show this text")
  print("")
  print("Options:")
  print("  --dry        plan the whole run, move nothing")
  print("  --no-evict   never move other items out of a home chest to make room")
  print("  --no-huddle  never pull whole item kinds into the first chests")
  print("  --once       with watch: wait for one signal, sort once, exit")
  print("  --yes        do not ask for confirmation")
  print("  --verbose    print every single move")
  print("  --quiet      hide the progress line")
  print("")
  print("Homes follow peripheral order: same kind of peripheral first, smallest ID")
  print("first (chest_0 before chest_1 ... before chest_10). A whole item kind is")
  print("then huddled into the first chest that can hold all of it, so the tail of")
  print("the wall empties out. When the best home is full of other items, they are")
  print("moved out first, so the item can move in (turn that off with --no-evict or")
  print("evict = false).")
  print("")
  print("Exemption container: the container on the " .. tostring(exemptSideOf(nil)) ..
    " side of the")
  print("computer is read before every run. Whatever item ids are inside it are")
  print("never moved, and the chest itself is not sorted. Empty it to clear the")
  print("list. Change exempt_side in " .. S.CONFIG_FILE .. " (false disables it).")
  print("")
  print("Redstone: 'sort watch' waits for a signal on the redstone_side of the")
  print("computer (default top), sorts once, then waits for the signal to drop.")
  print("")
  print("Files: " .. S.CONFIG_FILE .. " (selection), " .. S.STATE_FILE .. " (state), " .. S.REPORT_FILE)
end


function S.cmdScan(devices, cfg, opts)
  local ctx = S.newContext({ quiet = true })
  print(("Reachable inventories: %d"):format(#devices))
  print("")
  print(("  %-3s %-28s %-22s %5s %5s %5s"):format("#", "name", "type", "slots", "used", "free"))
  local totalSlots, totalUsed = 0, 0
  for i, d in ipairs(devices) do
    local chest = { name = d.name, p = d.p, kind = d.kind }
    local ok = S.scanChest(chest)
    if ok then
      local free = chest.size - chest.used
      totalSlots = totalSlots + chest.size
      totalUsed = totalUsed + chest.used
      print(("  %-3d %-28s %-22s %5d %5d %5d"):format(i, d.name, d.kind, chest.size, chest.used, free))
    else
      print(("  %-28s %-22s  (unreadable)"):format(d.name, d.kind))
    end
  end
  print("")
  print(("  total: %d slots, %d used, %d free"):format(totalSlots, totalUsed, totalSlots - totalUsed))
  print("")
  print("  # is the gather order: same kind of peripheral first, smallest ID first.")
  local exemptSide = exemptSideOf(cfg)
  if exemptSide ~= false then
    for _, d in ipairs(devices) do
      if d.name == exemptSide then
        print(("  %s is the exemption container: its items are never sorted."):format(exemptSide))
        break
      end
    end
  end
  if cfg then
    local _, ignored, missing = selectDevices(devices, cfg)
    if #ignored > 0 then
      print(("  ignored by %s: %s"):format(S.CONFIG_FILE, table.concat(ignored, ", ")))
    end
    if #missing > 0 then
      print(("  missing (listed but not reachable): %s"):format(table.concat(missing, ", ")))
    end
  end
end

function S.cmdSetup(opts, cfg)
  local devices = S.discover()
  if #devices == 0 then
    print("No inventory peripherals found.")
    return
  end
  print(("Found %d inventory peripheral(s):"):format(#devices))
  for _, d in ipairs(devices) do print(("  %-28s %s"):format(d.name, d.kind)) end
  local storages = {}
  local exemptSide = exemptSideOf(cfg)
  local skipped = 0
  for _, d in ipairs(devices) do
    if exemptSide ~= false and d.name == exemptSide then
      skipped = skipped + 1
    else
      storages[#storages + 1] = d.name
    end
  end
  if skipped > 0 then
    print(("The %s container is the exemption chest, so it is not in storages."):format(tostring(exemptSide)))
  end
  local newCfg = {
    storages = storages,
    exclude = (cfg and cfg.exclude) or {},
    mode = (cfg and cfg.mode) or "group",
    evict = cfg and cfg.evict,
    huddle = cfg and cfg.huddle,
    exempt_side = exemptSide,
    exempt = (cfg and cfg.exempt) or {},
    redstone_side = (cfg and cfg.redstone_side) or "top",
  }
  local ok, err = S.saveConfig(newCfg)
  if not ok then
    print("Could not write " .. S.CONFIG_FILE .. ": " .. tostring(err))
    return
  end
  print("")
  print(("Wrote %s with %d storage device(s)."):format(S.CONFIG_FILE, #storages))
  print("If any device above is a machine (furnace, turtle, train box...),")
  print("move its name to the exclude list in the file, then run 'sort'.")
end

-- =========================================================================
-- main
-- =========================================================================
function S.main(args)
  local opts = S.parseArgs(args)
  if opts.mode == "help" then S.printHelp(); return end
  if opts.unknown then
    print("Unknown argument: " .. tostring(opts.unknown))
    S.printHelp()
    return
  end

  local cfg, cfgErr = S.loadConfig()
  if cfgErr then print("Warning: could not read " .. S.CONFIG_FILE .. ": " .. tostring(cfgErr)) end
  local mode = opts.mode or (cfg and cfg.mode) or "group"
  if not MODES[mode] then mode = "group" end

  print(("SmartSorter v%s"):format(VERSION))

  if mode == "setup" then S.cmdSetup(opts, cfg); return end
  if mode == "scan" then
    local found = S.discover()
    if #found == 0 then
      print("No inventory peripherals found.")
      print("Put a wired modem on every chest and connect them to this computer,")
      print("or attach a chest directly to one side.")
      return
    end
    S.cmdScan(found, cfg, opts)
    return
  end

  -- One complete sort cycle. In watch mode this runs again after every
  -- redstone signal, and cfg is an upvalue because the exemption container can
  -- change the registered list between runs.
  local function sortOnce()
    local devices = S.discover()
    if #devices == 0 then
      print("No inventory peripherals found.")
      print("Put a wired modem on every chest and connect them to this computer,")
      print("or attach a chest directly to one side.")
      return
    end

    -- The exemption container is read on every run and its items are handed to
    -- every phase as "never move". The container itself is not part of the wall.
    local exemptSide = exemptSideOf(cfg)
    local exemptDevice
    if exemptSide ~= false then
      for _, d in ipairs(devices) do
        if d.name == exemptSide then exemptDevice = d; break end
      end
    end

    local selected, ignored, missing = selectDevices(devices, cfg)
    if exemptDevice then
      local keep = {}
      for _, d in ipairs(selected) do
        if d ~= exemptDevice then keep[#keep + 1] = d end
      end
      selected = keep
      print(("%s is the exemption container; its items are never sorted.")
        :format(tostring(exemptSide)))
    end
    if #ignored > 0 then
      print(("%d peripheral(s) ignored because they are not listed in %s")
        :format(#ignored, S.CONFIG_FILE))
    end
    if #missing > 0 then
      print(("Warning: %d listed chest(s) are not reachable: %s")
        :format(#missing, table.concat(missing, ", ")))
    end
    if #selected == 0 then
      print("No storage selected. Run 'sort setup' to rebuild " .. S.CONFIG_FILE .. ".")
      return
    end

    -- In watch mode the config may set the pipeline (pack/group/tidy); watch
    -- itself is the trigger, never the stored pipeline mode.
    local pmode = mode
    if pmode == "watch" then
      pmode = (cfg and cfg.mode) or "group"
      if pmode ~= "pack" and pmode ~= "group" and pmode ~= "tidy" then pmode = "group" end
    end

    if not cfg and not opts.yes then
      print(("Found %d inventory peripheral(s):"):format(#selected))
      for _, d in ipairs(selected) do print("  " .. d.name) end
      print("")
      print("Use all of them as storage? [Y/n]")
      write("> ")
      local answer = ""
      if read then
        local ok, a = pcall(read)
        if ok and type(a) == "string" then answer = a:lower() end
      end
      if answer ~= "" and answer ~= "y" and answer ~= "yes" then
        print("Aborted. Run 'sort setup' or edit " .. S.CONFIG_FILE .. ".")
        return
      end
    end

    local created = false
    if not cfg then
      cfg = { storages = {}, exclude = {}, mode = pmode }
      for _, d in ipairs(selected) do cfg.storages[#cfg.storages + 1] = d.name end
      created = true
    end
    -- Replace the exemption list with whatever the container holds right now,
    -- then sort. The registration also writes the config when the list changed.
    S.registerExempt(cfg, opts)
    if created and not opts.dry then
      S.saveConfig(cfg)
      print(("Created %s (edit it to exclude machines)."):format(S.CONFIG_FILE))
    end

    local evict = opts.evict
    if evict == nil then evict = not (cfg.evict == false) end
    local huddle = opts.huddle
    if huddle == nil then huddle = not (cfg.huddle == false) end
    local homes, caps = S.loadState()
    local ctx = S.newContext({
      dry = opts.dry,
      verbose = opts.verbose,
      quiet = opts.quiet,
      evict = evict,
      huddle = huddle,
      exempt = cfg.exempt or {},
      exemptSide = exemptSide,
      homes = homes,
      caps = caps,
    })
    local n = S.loadChests(ctx, selected)
    if n == 0 then
      print("No readable inventories.")
      return
    end

    local before = S.metrics(ctx)
    print(("%d chest(s), %d slot(s), %d used, %d kind(s) of items")
      :format(before.chests, before.slots, before.used, before.kinds))
    if before.exempt and before.exempt > 0 then
      print(("Exempt: %d kind(s) are never moved."):format(before.exempt))
    end
    if opts.dry then print("Dry run: nothing will be moved.") end
    print("")

    S.run(ctx, pmode)

    local after = S.metrics(ctx)
    S.printSummary(ctx, before, after, pmode)

    if not opts.dry then
      S.saveState(S.buildHomes(ctx), ctx.cap)
      S.writeReport(ctx, before, after, pmode, opts)
    end
    S.last = ctx
  end

  if mode == "watch" then
    while true do
      local side = (cfg and cfg.redstone_side) or "top"
      if type(side) ~= "string" or side == "" then side = "top" end
      print(("Waiting for a redstone signal on the %s side..."):format(side))
      local ok, err = waitForRedstone(side)
      if not ok then
        print("Cannot watch redstone: " .. tostring(err))
        print("Attach a lever or button to the " .. side .. " side, or run 'sort' directly.")
        return
      end
      print("Signal received: sorting.")
      sortOnce()
      if opts.once then return end
      waitForRedstoneLow(side)
      print("Signal released: ready for the next run.")
    end
  end

  sortOnce()
end

-- allow the test harness to load this file as a module
if _G.SORT_NO_MAIN then
  return S
end
S.main({ ... })
