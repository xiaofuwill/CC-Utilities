--[[
AEGIS Schematic Remote - Monitor UI Edition v2.1.0
===================================================
Full monitor-based UI with:
  - Multi-AEGIS system discovery and selection
  - Container selection with pagination
  - Material list with stock analysis and pagination
  - Live craft queue monitor (like AEGIS)
  - Failed/no-recipe items listing
  - Collection queue with per-item progress
  - Touch screen support (monitor_touch events)
  - Double-buffer rendering (AEGIS-style)

Requirements:
  - Advanced Peripherals (blockReader)
  - Create mod (Material Checklist clipboard)
  - Modem (wired or wireless) for rednet
  - Monitor (2+ blocks wide, 2+ tall) for display
  - AEGIS main computer(s) on the same network

Setup:
  1. Place monitor next to this computer
  2. Place block reader next to this computer
  3. Connect modem (wireless recommended)
  4. Place a chest/barrel for collection (optional)
  5. Run: schematic_ui
--]]

local VERSION = "2.2.0"
local PROTOCOL = "aegis_remote"
local CONFIG_FILE = "schematic_config.json"

-- ============================================================
-- AEGIS-style Color Scheme
-- ============================================================
local C = {
    bg     = colors.black,
    fg     = colors.white,
    muted  = colors.gray,
    soft   = colors.lightGray,
    accent = colors.lime,
    danger = colors.red,
    warn   = colors.orange,
    info   = colors.cyan,
    hi     = colors.yellow,
    rowBg  = colors.gray,
}

local S = {
    ok     = {fg = colors.black,  bg = colors.lime},
    danger = {fg = colors.white,  bg = colors.red},
    warn   = {fg = colors.black,  bg = colors.orange},
    cool   = {fg = colors.black,  bg = colors.cyan},
    mute   = {fg = colors.white,  bg = colors.gray},
    soft   = {fg = colors.black,  bg = colors.lightGray},
    tabon  = {fg = colors.black,  bg = colors.lime},
    taboff = {fg = colors.lightGray, bg = colors.gray},
    hi     = {fg = colors.black,  bg = colors.yellow},
}

-- Color blit map
local BLIT = {
    [colors.white]     = "0", [colors.orange]   = "1",
    [colors.magenta]   = "2", [colors.lightBlue]= "3",
    [colors.yellow]    = "4", [colors.lime]     = "5",
    [colors.pink]      = "6", [colors.gray]     = "7",
    [colors.lightGray] = "8", [colors.cyan]     = "9",
    [colors.purple]    = "a", [colors.blue]     = "b",
    [colors.brown]     = "c", [colors.green]    = "d",
    [colors.red]       = "e", [colors.black]    = "f",
}

-- ============================================================
-- Double Buffer (AEGIS-style)
-- ============================================================
local _fb = {}
local _fbLast = {}
local _fbW, _fbH = 0, 0
local Screen = nil

local function bufInit(w, h)
    _fbW, _fbH = w, h
    _fb = {}
    for y = 1, h do
        local t, f, b = {}, {}, {}
        for x = 1, w do t[x] = " "; f[x] = "0"; b[x] = "f" end
        _fb[y] = {t = t, f = f, b = b}
    end
end

local function bufWrite(x, y, text, fg, bg)
    local row = _fb[y]
    if not row then return end
    local fh = BLIT[fg] or "0"
    local bh = BLIT[bg] or "f"
    for i = 1, #text do
        local col = x + i - 1
        if col >= 1 and col <= _fbW then
            row.t[col] = text:sub(i, i)
            row.f[col] = fh
            row.b[col] = bh
        end
    end
end

local function bufFillRect(x, y, rw, rh, bg)
    local row = string.rep(" ", rw)
    for dy = 0, rh - 1 do bufWrite(x, y + dy, row, colors.white, bg) end
end

local function bufFlush()
    for y = 1, _fbH do
        local row = _fb[y]
        local ts = table.concat(row.t)
        local fs = table.concat(row.f)
        local bs = table.concat(row.b)
        local prev = _fbLast[y]
        if not prev or prev[1] ~= ts or prev[2] ~= fs or prev[3] ~= bs then
            Screen.setCursorPos(1, y)
            Screen.blit(ts, fs, bs)
            _fbLast[y] = {ts, fs, bs}
        end
    end
end

-- ============================================================
-- Drawing Primitives
-- ============================================================

local function drawText(x, y, text, fg, bg)
    bufWrite(x, y, text, fg or C.fg, bg or C.bg)
end

local function drawCenter(y, w, text, fg, bg)
    local x = math.floor((w - #text) / 2) + 1
    drawText(x, y, text, fg or C.fg, bg or C.bg)
end

local function drawRule(y, w, ch, fg)
    drawText(1, y, string.rep(ch or "-", w), fg or C.muted)
end

local function drawClear(bg)
    bufFillRect(1, 1, _fbW, _fbH, bg or C.bg)
end

-- ============================================================
-- Touch Zones
-- ============================================================
local Zones = {}

local function zone(id, arg, x, y, w)
    Zones[#Zones + 1] = {id = id, arg = arg, x1 = x, x2 = x + w - 1, y = y}
end

local function clearZones()
    Zones = {}
end

local function btn(x, y, label, style, id, arg)
    local s = S[style] or S.mute
    drawText(x, y, label, s.fg, s.bg)
    zone(id, arg, x, y, #label)
    return x + #label
end

local function btnR(x2, y, label, style, id, arg)
    local x = x2 - #label + 1
    btn(x, y, label, style, id, arg)
    return x
end

local function tabBtn(x, y, label, id, active, arg)
    drawText(x, y, label, active and S.tabon.fg or S.taboff.fg, active and S.tabon.bg or S.taboff.bg)
    if active then drawText(x, y + 1, string.rep("-", #label), C.accent, C.bg) end
    zone(id, arg, x, y, #label)
    return x + #label
end

local function pager(y, page, total, prevId, nextId)
    drawRule(y - 1, _fbW)
    local prevStr = " [ PREV ] "
    local nextStr = " [ NEXT ] "
    local pageStr = string.format(" PAGE %d OF %d ", page, math.max(1, total))
    local totalW = #prevStr + #pageStr + #nextStr + 4
    local startX = math.floor((_fbW - totalW) / 2)
    local prevFg = page > 1 and C.fg or C.soft
    local nextFg = page < total and C.fg or C.soft
    drawText(startX, y, prevStr, prevFg, C.rowBg)
    drawText(startX + #prevStr + 2, y, pageStr, C.accent, C.bg)
    local nextX = startX + #prevStr + #pageStr + 4
    drawText(nextX, y, nextStr, nextFg, C.rowBg)
    if page > 1 then zone(prevId, nil, startX, y, #prevStr) end
    if page < total then zone(nextId, nil, nextX, y, #nextStr) end
end

local function zebraBg(idx)
    return (idx % 2 == 0) and C.rowBg or C.bg
end

-- ============================================================
-- State
-- ============================================================
local State = {
    -- AEGIS connection
    aegisSystems = {},
    aegisId = nil,
    aegisName = "",

    -- Clipboard
    materials = {},
    analysis = nil,

    -- UI
    tab = "home",
    page = 1,
    message = "",
    msgColor = C.muted,
    msgTimer = nil,

    -- Config
    targetChest = nil,
    autoCraft = true,
    autoCollect = true,
    skipChecked = true,
    readMode = "auto",

    -- Crafting
    craftQueue = {},         -- items queued for crafting: {name=, need=, status="pending|running|done|failed"}
    craftMonitor = false,
    craftDone = false,
    craftFailed = {},        -- items that failed (no recipe, insufficient materials)
    craftStatus = nil,       -- last raw status from AEGIS
    lastResultId = 0,        -- last AEGIS resultId already consumed by the monitor

    -- Collection
    collectQueue = {},       -- {name=, total=, moved=, done=false}
    collectDone = false,
    collectTotalMoved = 0,

    -- Containers
    containers = {},
}

-- ============================================================
-- Config Save / Load
-- ============================================================
local function saveConfig()
    local cfg = {
        aegisId = State.aegisId,
        targetChest = State.targetChest,
        autoCraft = State.autoCraft,
        autoCollect = State.autoCollect,
        skipChecked = State.skipChecked,
        readMode = State.readMode,
    }
    local f = fs.open(CONFIG_FILE, "w")
    if f then
        f.write(textutils.serializeJSON(cfg))
        f.close()
        return true
    end
    return false
end

local function loadConfig()
    if not fs.exists(CONFIG_FILE) then return false end
    local f = fs.open(CONFIG_FILE, "r")
    if not f then return false end
    local data = f.readAll()
    f.close()
    local ok, cfg = pcall(textutils.unserializeJSON, data)
    if not ok or type(cfg) ~= "table" then return false end
    if cfg.aegisId then State.aegisId = cfg.aegisId end
    if cfg.targetChest then State.targetChest = cfg.targetChest end
    if cfg.autoCraft ~= nil then State.autoCraft = cfg.autoCraft end
    if cfg.autoCollect ~= nil then State.autoCollect = cfg.autoCollect end
    if cfg.skipChecked ~= nil then State.skipChecked = cfg.skipChecked end
    if cfg.readMode then State.readMode = cfg.readMode end
    return true
end

-- ============================================================
-- Utility
-- ============================================================
local function shortName(name)
    return name:match(":(.+)$") or name
end

local function setMessage(msg, color, duration)
    State.message = msg
    State.msgColor = color or C.muted
    State.msgTimer = os.startTimer(duration or 4)
end

-- ============================================================
-- Modem / Rednet
-- ============================================================
local function openModem()
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "modem" then
            rednet.open(name)
            return name
        end
    end
    return nil
end

local function discoverAegisSystems()
    openModem()
    local found = {}
    local seen = {}
    local timeout = os.startTimer(3)

    -- AEGIS acknowledges presence by answering remote_pull with a remote_snap
    rednet.broadcast({ cmd = "remote_pull" }, PROTOCOL)

    while true do
        local evt, p1, p2, p3 = os.pullEvent()
        if evt == "rednet_message" then
            local sid, msg, proto = p1, p2, p3
            if proto == PROTOCOL and type(msg) == "table" and msg.cmd == "remote_snap" then
                if not seen[sid] then
                    seen[sid] = true
                    local note = msg.note
                    local name = "AEGIS #" .. sid
                    if type(note) == "string" and note ~= "" then
                        name = "AEGIS #" .. sid .. " (" .. note .. ")"
                    elseif msg.busy then
                        name = "AEGIS #" .. sid .. " (busy)"
                    end
                    table.insert(found, { id = sid, name = name })
                end
            end
        elseif evt == "timer" and p1 == timeout then
            break
        end
    end

    return found
end

-- List recipes/outputs whose short name matches q (q = item short name).
-- AEGIS answers with { cmd="remote_found", results={ {name, have, fl?}, ... } }.
local function remoteSearch(q)
    if not State.aegisId then return nil end
    rednet.send(State.aegisId, { cmd = "remote_search", q = q }, PROTOCOL)
    local timeout = os.startTimer(10)
    while true do
        local evt, p1, p2, p3 = os.pullEvent()
        if evt == "rednet_message" and p1 == State.aegisId and p3 == PROTOCOL then
            if type(p2) == "table" and p2.cmd == "remote_found" then return p2 end
        elseif evt == "timer" and p1 == timeout then
            return nil
        end
    end
end

-- AEGIS answers with { cmd="remote_maxr", name=..., max=craftable, have=stock }.
local function remoteMax(name)
    if not State.aegisId then return nil end
    rednet.send(State.aegisId, { cmd = "remote_max", name = name }, PROTOCOL)
    local timeout = os.startTimer(10)
    while true do
        local evt, p1, p2, p3 = os.pullEvent()
        if evt == "rednet_message" and p1 == State.aegisId and p3 == PROTOCOL then
            if type(p2) == "table" and p2.cmd == "remote_maxr" then return p2 end
        elseif evt == "timer" and p1 == timeout then
            return nil
        end
    end
end

-- Queue a craft and VERIFY it actually entered the AEGIS queue.
-- Returns { queue=, busy=, queued=bool } or nil on timeout.
local function remoteCraft(name, count, import)
    if not State.aegisId then return nil end
    rednet.send(State.aegisId, { cmd = "remote_craft", name = name, count = count, now = false, import = (import == true) }, PROTOCOL)
    local timeout = os.startTimer(10)
    while true do
        local evt, p1, p2, p3 = os.pullEvent()
        if evt == "rednet_message" and p1 == State.aegisId and p3 == PROTOCOL then
            if type(p2) == "table" and p2.cmd == "remote_snap" then
                for _, aq in ipairs(p2.queue or {}) do
                    if (aq.name or aq.item) == name then
                        return { queue = p2.queue, busy = p2.busy == true, queued = true }
                    end
                end
                return { queue = p2.queue or {}, busy = p2.busy == true, queued = false }
            end
        elseif evt == "timer" and p1 == timeout then
            return nil
        end
    end
end

local function remoteStatus()
    if not State.aegisId then return { busy = false, queue = {} } end
    rednet.send(State.aegisId, { cmd = "remote_pull" }, PROTOCOL)
    local timeout = os.startTimer(5)
    while true do
        local evt, p1, p2, p3 = os.pullEvent()
        if evt == "rednet_message" and p1 == State.aegisId and p3 == PROTOCOL then
            if type(p2) == "table" and p2.cmd == "remote_snap" then return p2 end
        elseif evt == "timer" and p1 == timeout then
            return { busy = false, queue = {} }
        end
    end
end

local function remoteRunAll()
    if not State.aegisId then return end
    rednet.send(State.aegisId, { cmd = "remote_do", id = "runall" }, PROTOCOL)
    -- drain the acknowledgement so a stale remote_snap is not consumed by a later call
    local timeout = os.startTimer(5)
    while true do
        local evt, p1, p2, p3 = os.pullEvent()
        if evt == "rednet_message" and p1 == State.aegisId and p3 == PROTOCOL then
            if type(p2) == "table" and p2.cmd == "remote_snap" then return end
        elseif evt == "timer" and p1 == timeout then return end
    end
end

-- ============================================================
-- Block Reader
-- ============================================================
local Reader = nil

local function findReader()
    for _, name in ipairs({"blockReader", "block_reader"}) do
        local p = peripheral.find(name)
        if p then Reader = p; return true end
    end
    return false
end

-- ============================================================
-- NBT Helpers
-- ============================================================
local function findPages(tbl, visited, depth)
    depth = depth or 0
    visited = visited or {}
    if depth > 12 or type(tbl) ~= "table" or visited[tbl] then return nil end
    visited[tbl] = true
    if tbl.Pages and type(tbl.Pages) == "table" then
        for _, p in ipairs(tbl.Pages) do
            if p.Entries and type(p.Entries) == "table" then return tbl.Pages end
        end
    end
    for k, v in pairs(tbl) do
        if type(v) == "table" then
            local r = findPages(v, visited, depth + 1)
            if r then return r end
        end
    end
    return nil
end

local function extractIdFromText(textStr)
    if not textStr or type(textStr) ~= "string" then return nil end
    local id = textStr:match('"id":"([%w_:%-]+)"')
    if id then return id end
    return textStr:match('contents":%{[^}]*"id":"([%w_:%-]+)"')
end

local function extractAmountFromText(textStr)
    if not textStr or type(textStr) ~= "string" then return nil end
    local amt = textStr:match(" x(%d+)")
    if amt then return tonumber(amt) end
    amt = textStr:match("%+(%d+)")
    if amt then return tonumber(amt) end
    return nil
end

local function getEntryAmount(entry)
    for _, key in ipairs({"ItemAmount", "itemAmount", "itemamount", "amount", "Amount", "count", "Count"}) do
        local v = entry[key]
        if v ~= nil then
            local n = tonumber(v)
            if n and n > 0 then return n end
        end
    end
    for k, v in pairs(entry) do
        if type(k) == "string" and (k:lower():find("amount") or k:lower():find("count")) then
            local n = tonumber(v)
            if n and n > 0 then return n end
        end
    end
    return nil
end

local function parseClipboardPages(pages)
    if not pages or type(pages) ~= "table" then return nil, "Invalid pages" end
    local materials = {}
    local seen = {}
    for _, page in ipairs(pages) do
        local entries = page.Entries or page.entries or {}
        for _, entry in ipairs(entries) do
            local checked = entry.Checked == true or entry.Checked == 1
            local icon = entry.Icon or entry.icon
            local textStr = entry.Text or entry.text
            local amount = getEntryAmount(entry)
            local itemName = nil
            if icon and type(icon) == "table" then itemName = icon.id or icon.name end
            if not itemName and textStr then itemName = extractIdFromText(textStr) end
            if not amount or amount == 0 then
                if textStr then amount = extractAmountFromText(textStr) end
            end
            if (not amount or amount == 0) and icon and icon.Count then
                amount = tonumber(icon.Count) or 0
            end
            local isSep = false
            if textStr and type(textStr) == "string" then
                local stripped = textStr:gsub('[%{%}"]', '')
                if stripped:match(">>>") then isSep = true end
            end
            if not isSep and (not State.skipChecked or not checked) then
                local count = tonumber(amount) or 0
                if itemName and itemName ~= "minecraft:air" and count > 0 then
                    if seen[itemName] then
                        materials[seen[itemName]].amount = materials[seen[itemName]].amount + count
                    else
                        table.insert(materials, { name = itemName, amount = count, checked = checked })
                        seen[itemName] = #materials
                    end
                end
            end
        end
    end
    if #materials == 0 then return nil, "No materials found" end
    table.sort(materials, function(a, b) return a.name < b.name end)
    return materials
end

local function readMaterials()
    if not Reader then findReader() end
    if not Reader then return nil, "No block reader" end
    local data = Reader.getBlockData()
    if not data then return nil, "Cannot read NBT" end
    local pages = nil
    if data.Pages then pages = data.Pages
    elseif data.Item then
        local tag = data.Item.tag or data.Item.Tag or data.Item.components or data.Item
        pages = findPages(tag)
    end
    if not pages then pages = findPages(data) end
    if not pages then return nil, "No Pages found" end
    return parseClipboardPages(pages)
end

-- ============================================================
-- Container Discovery
-- ============================================================
local function findContainers()
    local chests = {}
    for _, name in ipairs(peripheral.getNames()) do
        local ptype = peripheral.getType(name)
        local skip = {
            ["blockReader"]=true, ["block_reader"]=true,
            ["modem"]=true, ["monitor"]=true,
            ["printer"]=true, ["speaker"]=true,
            ["drive"]=true, ["computer"]=true, ["turtle"]=true,
            ["energyDetector"]=true, ["environmentScanner"]=true,
            ["geoScanner"]=true, ["playerDetector"]=true,
            ["chat_box"]=true, ["chatBox"]=true,
            ["nbtStorage"]=true, ["nbt_storage"]=true,
            ["redstoneIntegrator"]=true, ["meBridge"]=true, ["rsBridge"]=true,
        }
        if not skip[ptype] and not skip[name] then
            local ok, isInv = pcall(function()
                local p = peripheral.wrap(name)
                return p and type(p.list) == "function"
                    and type(p.pushItems) == "function"
                    and type(p.size) == "function"
            end)
            if ok and isInv then
                local used, total = 0, 0
                local p = peripheral.wrap(name)
                if p then
                    local ok2, list = pcall(function() return p.list() end)
                    if ok2 and list then
                        for slot, item in pairs(list) do
                            if item and item.name then used = used + 1 end
                        end
                    end
                    local ok3, sz = pcall(function() return p.size() end)
                    if ok3 and sz then total = sz end
                end
                table.insert(chests, { name = name, type = ptype, used = used, total = total })
            end
        end
    end
    table.sort(chests, function(a, b)
        if a.type ~= b.type then return a.type < b.type end
        return a.name < b.name
    end)
    return chests
end

-- ============================================================
-- Stock Analysis
-- ============================================================
local function analyzeMaterials(materials)
    local result = { ready = {}, needCraft = {}, noRecipe = {}, total = #materials }
    for _, mat in ipairs(materials) do
        local have = 0
        local hasRecipe = false
        if State.aegisId then
            -- AEGIS knows a recipe (or fluid output) for the item if remote_search
            -- returns the exact full name; that same entry also carries current stock.
            local rs = remoteSearch(shortName(mat.name))
            if rs and type(rs.results) == "table" then
                for _, res in ipairs(rs.results) do
                    if res.name == mat.name then
                        hasRecipe = true
                        have = tonumber(res.have) or 0
                        break
                    end
                end
            end
            -- pure stock items (no recipe) are not listed by remote_search, so ask
            -- remote_max just for the on-hand count to decide "ready".
            if not hasRecipe then
                local rm = remoteMax(mat.name)
                if rm and rm.have ~= nil then have = tonumber(rm.have) or 0 end
            end
        end
        local need = mat.amount - have
        if need <= 0 then
            table.insert(result.ready, { name = mat.name, amount = mat.amount, have = have, need = 0 })
        elseif hasRecipe then
            table.insert(result.needCraft, { name = mat.name, amount = mat.amount, have = have, need = need, canCraft = true })
        else
            table.insert(result.noRecipe, { name = mat.name, amount = mat.amount, have = have, need = need, canCraft = false })
        end
    end
    return result
end

-- ============================================================
-- Collection
-- ============================================================
local function getStorageNames()
    local storages = {}
    for _, name in ipairs(peripheral.getNames()) do
        local ptype = peripheral.getType(name)
        local skip = {
            ["blockReader"]=true, ["block_reader"]=true,
            ["modem"]=true, ["monitor"]=true, ["printer"]=true,
            ["speaker"]=true, ["drive"]=true, ["computer"]=true,
            ["turtle"]=true, ["nbtStorage"]=true, ["nbt_storage"]=true,
        }
        if not skip[ptype] and not skip[name] and name ~= State.targetChest then
            local ok, isInv = pcall(function()
                local p = peripheral.wrap(name)
                return p and type(p.list) == "function"
                    and type(p.pushItems) == "function"
                    and type(p.size) == "function"
            end)
            if ok and isInv then
                table.insert(storages, name)
            end
        end
    end
    return storages
end

local function collectItem(itemName, amount, targetChest)
    local moved = 0
    local stoNames = getStorageNames()
    local target = peripheral.wrap(targetChest)
    if not target then return 0, "Target not found" end
    for _, stoName in ipairs(stoNames) do
        if moved >= amount then break end
        local sto = peripheral.wrap(stoName)
        if sto then
            local ok, list = pcall(function() return sto.list() end)
            if ok and list then
                for slot, item in pairs(list) do
                    if moved >= amount then break end
                    if item and item.name == itemName then
                        local toMove = math.min(amount - moved, item.count)
                        if toMove > 0 then
                            local ok2, mv = pcall(function() return sto.pushItems(targetChest, slot, toMove) end)
                            if ok2 and mv then moved = moved + mv end
                        end
                    end
                end
            end
        end
    end
    return moved, nil
end

-- ============================================================
-- UI: Header / Footer
-- ============================================================
local function drawHeader()
    drawText(1, 1, " AEGIS Schematic Remote v" .. VERSION .. " ", C.bg, C.accent)
    drawText(1, 2, string.rep("-", _fbW), C.muted)

    local aegisStr = State.aegisId
        and ("AEGIS: #" .. State.aegisId)
        or "AEGIS: not connected"
    drawText(_fbW - #aegisStr, 1, aegisStr, C.bg, State.aegisId and C.accent or C.danger)
end

local function drawFooter()
    local y = _fbH
    drawText(1, y, string.rep("-", _fbW), C.muted)
    if State.message and State.message ~= "" then
        drawText(2, y, State.message:sub(1, _fbW - 2), State.msgColor, C.bg)
    end
end

-- ============================================================
-- UI: Tabs
-- ============================================================
local TABS = {"home", "aegis", "containers", "materials", "craft", "collect"}

local function drawTabs()
    local y = 3
    local x = 2
    for _, tab in ipairs(TABS) do
        local label = " " .. tab:upper() .. " "
        if #label < 6 then label = label .. " " end
        label = " [" .. tab:upper() .. "] "
        local active = State.tab == tab
        x = tabBtn(x, y, label, "tab_" .. tab, active) + 1
    end
    drawText(1, y + 1, string.rep("-", _fbW), C.muted)
end

-- ============================================================
-- UI: Home Tab
-- ============================================================
local function drawHome()
    drawClear()
    drawHeader()
    drawTabs()

    local y = 6
    drawCenter(y, _fbW, "Schematic Material Auto-Crafter", C.hi, C.bg); y = y + 2

    local lines = {
        {label = "AEGIS System", value = State.aegisId and ("#" .. State.aegisId) or "Not connected", color = State.aegisId and C.accent or C.danger},
        {label = "Materials", value = tostring(#State.materials), color = #State.materials > 0 and C.fg or C.muted},
        {label = "Target Container", value = State.targetChest or "Not set", color = State.targetChest and C.info or C.muted},
        {label = "Craft Queue", value = tostring(#State.craftQueue), color = #State.craftQueue > 0 and C.warn or C.muted},
        {label = "Collect Queue", value = tostring(#State.collectQueue), color = #State.collectQueue > 0 and C.info or C.muted},
    }

    for _, line in ipairs(lines) do
        drawText(4, y, line.label .. ":", C.soft, C.bg)
        drawText(4 + #line.label + 2, y, line.value, line.color, C.bg)
        y = y + 1
    end

    y = y + 1
    local bw = 20
    local bx = math.floor((_fbW - (bw * 2 + 4)) / 2) + 1
    btn(bx, y, " [ READ CLIPBOARD ] ", "cool", "read_clip", nil); y = y + 2
    btn(bx, y, " [ SCAN AEGIS ]    ", "mute", "scan_aegis", nil)
    btn(bx + bw + 2, y, " [ REFRESH CONT ] ", "mute", "refresh_cont", nil); y = y + 2
    btn(bx, y, " [ START CRAFT ]   ", "ok", "start_craft", nil)
    btn(bx + bw + 2, y, " [ COLLECT ALL ]  ", "warn", "do_collect", nil)

    drawFooter()
end

-- ============================================================
-- UI: AEGIS Selection Tab
-- ============================================================
local function drawAegis()
    drawClear()
    drawHeader()
    drawTabs()

    local y = 6
    drawCenter(y, _fbW, "AEGIS System Selection", C.hi, C.bg); y = y + 2

    if #State.aegisSystems == 0 then
        drawCenter(y, _fbW, "No AEGIS systems found", C.danger, C.bg); y = y + 1
        drawCenter(y, _fbW, "Make sure AEGIS is running with a modem", C.muted, C.bg); y = y + 2
        btn(math.floor((_fbW - 24) / 2) + 1, y, " [ SCAN NETWORK ] ", "cool", "scan_aegis", nil)
    else
        local perPage = _fbH - y - 4
        local total = #State.aegisSystems
        local pages = math.ceil(total / perPage)
        if pages < 1 then pages = 1 end
        if State.page > pages then State.page = pages end
        if State.page < 1 then State.page = 1 end

        local startIdx = (State.page - 1) * perPage + 1
        local endIdx = math.min(startIdx + perPage - 1, total)

        for i = startIdx, endIdx do
            local sys = State.aegisSystems[i]
            local active = State.aegisId == sys.id
            local bg = zebraBg(i - startIdx + 1)
            local label = string.format(" #%d ", sys.id)
            local name = sys.name:sub(1, _fbW - 20)

            drawText(2, y, label, active and C.bg or C.fg, active and C.accent or bg)
            drawText(2 + #label + 1, y, name, active and C.bg or C.soft, active and C.accent or bg)

            if not active then
                btnR(_fbW - 2, y, " [ SELECT ] ", "mute", "sel_aegis", sys.id)
            else
                drawText(_fbW - 12, y, "  ACTIVE  ", C.bg, C.accent)
            end
            y = y + 1
        end

        if pages > 1 then
            pager(_fbH - 2, State.page, pages, "aegis_prev", "aegis_next")
        end
    end

    drawFooter()
end

-- ============================================================
-- UI: Containers Tab
-- ============================================================
local function drawContainers()
    drawClear()
    drawHeader()
    drawTabs()

    local y = 6
    drawCenter(y, _fbW, "Container Selection", C.hi, C.bg); y = y + 1
    drawCenter(y, _fbW, "Select target container for material collection", C.muted, C.bg); y = y + 2

    if #State.containers == 0 then
        drawCenter(y, _fbW, "No inventory peripherals found", C.danger, C.bg); y = y + 1
        drawCenter(y, _fbW, "Place chests/barrels next to this computer", C.muted, C.bg); y = y + 2
        btn(math.floor((_fbW - 24) / 2) + 1, y, " [ REFRESH ] ", "cool", "refresh_cont", nil)
    else
        local perPage = _fbH - y - 4
        local total = #State.containers
        local pages = math.ceil(total / perPage)
        if pages < 1 then pages = 1 end
        if State.page > pages then State.page = pages end
        if State.page < 1 then State.page = 1 end

        local startIdx = (State.page - 1) * perPage + 1
        local endIdx = math.min(startIdx + perPage - 1, total)

        for i = startIdx, endIdx do
            local cont = State.containers[i]
            local active = State.targetChest == cont.name
            local bg = zebraBg(i - startIdx + 1)

            local slot = string.format("%2d.", i)
            drawText(2, y, slot, C.muted, bg)

            local nameStr = cont.name:sub(1, math.max(10, _fbW - 35))
            drawText(2 + #slot + 1, y, nameStr, active and C.bg or C.fg, active and C.accent or bg)

            local slotsStr = string.format("%d/%d", cont.used, cont.total)
            drawText(_fbW - #slotsStr - 14, y, slotsStr, active and C.bg or C.soft, active and C.accent or bg)
            drawText(_fbW - #cont.type - 2, y, cont.type:sub(1, 12), active and C.bg or C.info, active and C.accent or bg)

            if not active then
                btnR(_fbW - 2, y, " [SET] ", "mute", "sel_cont", cont.name)
            else
                drawText(_fbW - 7, y, " ACTIVE", C.bg, C.accent)
            end
            y = y + 1
        end

        if pages > 1 then
            pager(_fbH - 2, State.page, pages, "cont_prev", "cont_next")
        end
    end

    drawFooter()
end

-- ============================================================
-- UI: Materials Tab (enhanced with Need/Have/Craftable)
-- ============================================================
local function drawMaterials()
    drawClear()
    drawHeader()
    drawTabs()

    local y = 6
    drawCenter(y, _fbW, "Material Checklist", C.hi, C.bg); y = y + 1

    if #State.materials == 0 then
        drawCenter(y, _fbW, "No materials loaded", C.muted, C.bg); y = y + 1
        drawCenter(y, _fbW, "Place a clipboard and press [ READ CLIPBOARD ]", C.muted, C.bg); y = y + 2
        btn(math.floor((_fbW - 24) / 2) + 1, y, " [ READ CLIPBOARD ] ", "cool", "read_clip", nil)
        drawFooter()
        return
    end

    -- Summary bar
    local summary
    if State.analysis then
        local a = State.analysis
        summary = string.format("Total:%d  OK:%d  Craft:%d  NoRecipe:%d",
            a.total, #a.ready, #a.needCraft, #a.noRecipe)
    else
        summary = string.format("%d materials (not analyzed)", #State.materials)
    end
    drawText(2, y, summary, C.info, C.bg); y = y + 2

    -- Column headers: # | Item | Need | Have | Craft?
    drawText(2, y, "#", C.muted, C.bg)
    drawText(6, y, "Item", C.muted, C.bg)
    local colNeed = _fbW - 26
    local colHave = _fbW - 17
    local colCraft = _fbW - 8
    drawText(colNeed, y, "Need", C.muted, C.bg)
    drawText(colHave, y, "Have", C.muted, C.bg)
    drawText(colCraft, y, "Craft?", C.muted, C.bg)
    y = y + 1
    drawRule(y, _fbW); y = y + 1

    -- Build display list
    local allItems = {}
    if State.analysis then
        for _, m in ipairs(State.analysis.needCraft) do
            table.insert(allItems, {name=m.name, need=m.need, have=m.have, stat="CRAFT", color=C.warn, craftable="YES"})
        end
        for _, m in ipairs(State.analysis.noRecipe) do
            table.insert(allItems, {name=m.name, need=m.need, have=m.have, stat="NONE", color=C.danger, craftable="NO"})
        end
        for _, m in ipairs(State.analysis.ready) do
            table.insert(allItems, {name=m.name, need=0, have=m.have, stat="OK", color=C.accent, craftable="-"})
        end
    else
        for _, m in ipairs(State.materials) do
            table.insert(allItems, {name=m.name, need=m.amount, have=0, stat="?", color=C.muted, craftable="?"})
        end
    end

    local perPage = _fbH - y - 3
    local total = #allItems
    local pages = math.ceil(total / perPage)
    if pages < 1 then pages = 1 end
    if State.page > pages then State.page = pages end
    if State.page < 1 then State.page = 1 end

    local startIdx = (State.page - 1) * perPage + 1
    local endIdx = math.min(startIdx + perPage - 1, total)

    for i = startIdx, endIdx do
        local item = allItems[i]
        local bg = zebraBg(i - startIdx + 1)
        local num = string.format("%2d", i)
        drawText(2, y, num, C.muted, bg)

        local maxName = colNeed - 7
        local nameStr = shortName(item.name):sub(1, maxName)
        drawText(6, y, nameStr, C.fg, bg)

        local needStr = string.format("%d", item.need)
        drawText(colNeed, y, needStr, item.need > 0 and C.warn or C.soft, bg)

        local haveStr = string.format("%d", item.have)
        drawText(colHave, y, haveStr, C.fg, bg)

        local craftStr = item.craftable
        local craftColor = C.muted
        if item.craftable == "YES" then craftColor = C.accent
        elseif item.craftable == "NO" then craftColor = C.danger
        elseif item.craftable == "-" then craftColor = C.soft end
        drawText(colCraft, y, craftStr, craftColor, bg)
        y = y + 1
    end

    if pages > 1 then
        pager(_fbH - 1, State.page, pages, "mat_prev", "mat_next")
    end

    -- Bottom action buttons
    if State.aegisId and #State.materials > 0 then
        btn(2, _fbH - 2, " [ ANALYZE ] ", "cool", "analyze", nil)
        if State.analysis and #State.analysis.needCraft > 0 then
            btn(16, _fbH - 2, " [ START CRAFT ] ", "ok", "start_craft", nil)
        end
        if State.targetChest then
            btnR(_fbW - 1, _fbH - 2, " [ COLLECT ] ", "warn", "start_collect", nil)
        end
    end

    drawFooter()
end

-- ============================================================
-- UI: Craft Tab (live queue + failed items)
-- ============================================================
local function drawCraft()
    drawClear()
    drawHeader()
    drawTabs()

    local y = 6
    drawCenter(y, _fbW, "Craft Queue Monitor", C.hi, C.bg); y = y + 1

    if #State.craftQueue == 0 then
        drawCenter(y, _fbW, "No items queued for crafting", C.muted, C.bg); y = y + 2
        if State.analysis and #State.analysis.needCraft > 0 then
            drawCenter(y, _fbW, "Ready to craft " .. #State.analysis.needCraft .. " items", C.info, C.bg); y = y + 2
            btn(math.floor((_fbW - 22) / 2) + 1, y, " [ START CRAFT ] ", "ok", "start_craft", nil)
        else
            drawCenter(y, _fbW, "Read clipboard and analyze first", C.muted, C.bg); y = y + 2
            btn(math.floor((_fbW - 22) / 2) + 1, y, " [ READ CLIPBOARD ] ", "cool", "read_clip", nil)
        end
        drawFooter()
        return
    end

    -- Status bar
    local aegisBusy = State.craftStatus and State.craftStatus.busy
    local queueSize = State.craftStatus and State.craftStatus.queue and #State.craftStatus.queue or #State.craftQueue
    local statusStr
    if State.craftDone then
        statusStr = "STATUS: COMPLETE"
        drawText(2, y, statusStr, C.accent, C.bg)
    elseif aegisBusy then
        statusStr = "STATUS: CRAFTING..."
        drawText(2, y, statusStr, C.warn, C.bg)
    else
        statusStr = "STATUS: QUEUED"
        drawText(2, y, statusStr, C.info, C.bg)
    end
    drawText(2 + #statusStr + 2, y, string.format("Queue: %d items", queueSize), C.soft, C.bg)
    y = y + 2

    -- Current item being crafted (if running)
    if aegisBusy and State.craftStatus.queue and #State.craftStatus.queue > 0 then
        local cur = State.craftStatus.queue[1]
        drawText(2, y, "Now crafting:", C.hi, C.bg)
        local curName = shortName(cur.name or cur.item or "?"):sub(1, _fbW - 20)
        drawText(16, y, curName, C.fg, C.bg)
        if cur.count or cur.amount then
            drawText(_fbW - 8, y, string.format("x%d", cur.count or cur.amount or 0), C.warn, C.bg)
        end
        y = y + 2
    end

    -- Queue list
    drawText(2, y, "Queue:", C.muted, C.bg); y = y + 1
    drawRule(y, _fbW); y = y + 1

    -- Column headers
    drawText(2, y, "#", C.muted, C.bg)
    drawText(6, y, "Item", C.muted, C.bg)
    drawText(_fbW - 18, y, "Need", C.muted, C.bg)
    drawText(_fbW - 8, y, "Status", C.muted, C.bg)
    y = y + 1
    drawRule(y, _fbW); y = y + 1

    -- Build display items from craftQueue
    local displayItems = {}
    for i, item in ipairs(State.craftQueue) do
        table.insert(displayItems, {
            idx = i,
            name = item.name,
            need = item.need,
            status = item.status or "pending",
        })
    end

    local perPage = _fbH - y - 6
    local total = #displayItems
    local pages = math.ceil(total / perPage)
    if pages < 1 then pages = 1 end
    if State.page > pages then State.page = pages end
    if State.page < 1 then State.page = 1 end

    local startIdx = (State.page - 1) * perPage + 1
    local endIdx = math.min(startIdx + perPage - 1, total)

    for i = startIdx, endIdx do
        local item = displayItems[i]
        local bg = zebraBg(i - startIdx + 1)
        local num = string.format("%2d", i)
        drawText(2, y, num, C.muted, bg)

        local nameStr = shortName(item.name):sub(1, _fbW - 24)
        drawText(6, y, nameStr, C.fg, bg)

        local needStr = string.format("%d", item.need)
        drawText(_fbW - 18, y, needStr, C.warn, bg)

        -- Status with color
        local statColor = C.muted
        local statStr = item.status:upper()
        if item.status == "done" then statColor = C.accent; statStr = "DONE"
        elseif item.status == "running" then statColor = C.warn; statStr = "RUNNING"
        elseif item.status == "failed" then statColor = C.danger; statStr = "FAILED"
        elseif item.status == "pending" then statColor = C.info; statStr = "PENDING"
        end
        drawText(_fbW - 8, y, statStr, statColor, bg)
        y = y + 1
    end

    if pages > 1 then
        pager(_fbH - 4, State.page, pages, "craft_prev", "craft_next")
    end

    -- Failed items section
    y = _fbH - 3
    drawRule(y, _fbW); y = y + 1
    if #State.craftFailed > 0 then
        drawText(2, y, string.format("FAILED: %d items (no recipe / insufficient)", #State.craftFailed), C.danger, C.bg)
        for i, f in ipairs(State.craftFailed) do
            if i > 0 and y < _fbH - 1 then y = y + 1 end
            if y >= _fbH then break end
            local fStr = string.format("  %s  need:%d  have:%d", shortName(f.name):sub(1, _fbW - 30), f.need, f.have)
            drawText(2, y, fStr, C.danger, C.bg)
        end
    else
        if State.craftDone then
            drawText(2, y, "All items crafted successfully!", C.accent, C.bg)
        else
            drawText(2, y, "Waiting for craft results...", C.muted, C.bg)
        end
    end

    drawFooter()
end

-- ============================================================
-- UI: Collect Tab (per-item progress queue)
-- ============================================================
local function drawCollect()
    drawClear()
    drawHeader()
    drawTabs()

    local y = 6
    drawCenter(y, _fbW, "Material Collection", C.hi, C.bg); y = y + 2

    if not State.targetChest then
        drawCenter(y, _fbW, "No target container selected", C.danger, C.bg); y = y + 1
        drawCenter(y, _fbW, "Go to Containers tab to select one", C.muted, C.bg); y = y + 2
        btn(math.floor((_fbW - 20) / 2) + 1, y, " [ GO TO CONT ] ", "mute", "goto_cont", nil)
        drawFooter()
        return
    end

    drawText(4, y, "Target:", C.soft, C.bg)
    drawText(12, y, State.targetChest, C.info, C.bg); y = y + 1

    local stos = getStorageNames()
    drawText(4, y, "Storages:", C.soft, C.bg)
    drawText(14, y, tostring(#stos), C.fg, C.bg); y = y + 2

    if #State.materials == 0 then
        drawCenter(y, _fbW, "No materials loaded", C.muted, C.bg); y = y + 2
        btn(math.floor((_fbW - 24) / 2) + 1, y, " [ READ CLIPBOARD ] ", "cool", "read_clip", nil)
        drawFooter()
        return
    end

    -- Collect queue display
    if #State.collectQueue > 0 then
        -- Progress bar
        local totalDone = 0
        local totalNeeded = 0
        for _, item in ipairs(State.collectQueue) do
            totalDone = totalDone + item.moved
            totalNeeded = totalNeeded + item.total
        end
        local pct = totalNeeded > 0 and math.floor(totalDone / totalNeeded * 100) or 0
        drawText(2, y, string.format("Progress: %d/%d (%d%%)", totalDone, totalNeeded, pct), C.hi, C.bg)
        y = y + 1

        -- Progress bar visual
        local barW = _fbW - 4
        local filled = math.floor(barW * pct / 100)
        local barStr = string.rep("=", math.max(0, filled)) .. string.rep("-", math.max(0, barW - filled))
        drawText(2, y, "[" .. barStr .. "]", C.accent, C.bg)
        y = y + 2

        -- Column headers
        drawText(2, y, "#", C.muted, C.bg)
        drawText(6, y, "Item", C.muted, C.bg)
        drawText(_fbW - 20, y, "Moved", C.muted, C.bg)
        drawText(_fbW - 10, y, "Status", C.muted, C.bg)
        y = y + 1
        drawRule(y, _fbW); y = y + 1

        -- Per-item list with pagination
        local perPage = _fbH - y - 3
        local total = #State.collectQueue
        local pages = math.ceil(total / perPage)
        if pages < 1 then pages = 1 end
        if State.page > pages then State.page = pages end
        if State.page < 1 then State.page = 1 end

        local startIdx = (State.page - 1) * perPage + 1
        local endIdx = math.min(startIdx + perPage - 1, total)

        for i = startIdx, endIdx do
            local item = State.collectQueue[i]
            local bg = zebraBg(i - startIdx + 1)
            local num = string.format("%2d", i)
            drawText(2, y, num, C.muted, bg)

            local nameStr = shortName(item.name):sub(1, _fbW - 26)
            drawText(6, y, nameStr, C.fg, bg)

            local mvStr = string.format("%d/%d", item.moved, item.total)
            drawText(_fbW - 20, y, mvStr, item.moved >= item.total and C.accent or C.warn, bg)

            local statStr, statColor
            if item.done then
                if item.moved >= item.total then
                    statStr, statColor = "DONE", C.accent
                else
                    statStr, statColor = "PART", C.warn
                end
            else
                statStr, statColor = "...", C.info
            end
            drawText(_fbW - 10, y, statStr, statColor, bg)
            y = y + 1
        end

        if pages > 1 then
            pager(_fbH - 1, State.page, pages, "col_prev", "col_next")
        end

        if State.collectDone then
            btn(2, _fbH - 2, " [ RE-COLLECT ] ", "warn", "do_collect", nil)
        end
    else
        -- No collection started yet
        drawCenter(y, _fbW, string.format("Ready to collect %d materials", #State.materials), C.info, C.bg); y = y + 2

        -- Preview summary
        if State.analysis then
            local a = State.analysis
            drawText(4, y, string.format("OK:%d  Craft:%d  NoRecipe:%d", #a.ready, #a.needCraft, #a.noRecipe), C.soft, C.bg)
            y = y + 2
        end

        btn(math.floor((_fbW - 22) / 2) + 1, y, " [ COLLECT ALL ] ", "warn", "do_collect", nil)
    end

    drawFooter()
end

-- ============================================================
-- Render Dispatcher
-- ============================================================
local function render()
    clearZones()
    if State.tab == "home" then drawHome()
    elseif State.tab == "aegis" then drawAegis()
    elseif State.tab == "containers" then drawContainers()
    elseif State.tab == "materials" then drawMaterials()
    elseif State.tab == "craft" then drawCraft()
    elseif State.tab == "collect" then drawCollect()
    end
    bufFlush()
end

-- ============================================================
-- Start Crafting (builds craftQueue, sends to AEGIS)
-- ============================================================
local function startCrafting()
    if not State.aegisId then
        setMessage("Connect to AEGIS first!", C.danger, 4)
        return
    end
    if not State.analysis or #State.analysis.needCraft == 0 then
        setMessage("Nothing to craft!", C.muted, 4)
        return
    end

    -- Build craft queue
    State.craftQueue = {}
    State.craftFailed = {}
    State.craftDone = false
    State.craftMonitor = true

    for _, mat in ipairs(State.analysis.needCraft) do
        table.insert(State.craftQueue, {
            name = mat.name,
            need = mat.need,
            status = "pending",
        })
    end
    -- No-recipe items: send with import=true so AEGIS can pull a turtle
    -- recipe from the GitHub index. They get their own queue entries.
    for _, mat in ipairs(State.analysis.noRecipe) do
        table.insert(State.craftQueue, {
            name = mat.name,
            need = mat.need,
            status = "pending",
            import = true,
        })
    end

    -- Queue items to AEGIS
    setMessage("Queuing " .. #State.craftQueue .. " items to AEGIS...", C.info, 5)
    render()
    local queued = 0
    for _, item in ipairs(State.craftQueue) do
        local status = remoteCraft(item.name, item.need, item.import)
        if status and status.queued then
            item.status = "queued"
            queued = queued + 1
        else
            item.status = "failed"
            table.insert(State.craftFailed, {
                name = item.name,
                need = item.need,
                have = (status and status.have) or 0,
                reason = item.import and "No recipe (auto-import refused)" or "Queue failed / no recipe on AEGIS",
            })
        end
    end
    remoteRunAll()
    setMessage("Queued " .. queued .. " items, crafting started", C.accent, 5)
    State.tab = "craft"
    State.page = 1
end

-- ============================================================
-- Start Collection (builds collectQueue, collects items)
-- ============================================================
local function startCollection()
    if not State.targetChest then
        setMessage("Select target container first!", C.danger, 4)
        return
    end
    if #State.materials == 0 then
        setMessage("No materials loaded!", C.danger, 4)
        return
    end

    -- Build collect queue
    State.collectQueue = {}
    State.collectDone = false
    State.collectTotalMoved = 0

    for _, mat in ipairs(State.materials) do
        table.insert(State.collectQueue, {
            name = mat.name,
            total = mat.amount,
            moved = 0,
            done = false,
        })
    end

    setMessage("Collecting " .. #State.collectQueue .. " items...", C.info, 10)
    State.tab = "collect"
    State.page = 1
    render()

    -- Collect each item
    for i, item in ipairs(State.collectQueue) do
        render()
        local got = collectItem(item.name, item.total, State.targetChest)
        item.moved = got
        item.done = true
        State.collectTotalMoved = State.collectTotalMoved + got
    end

    State.collectDone = true
    setMessage("Collection complete: " .. State.collectTotalMoved .. " items moved", C.accent, 6)
end

-- ============================================================
-- Touch Handler
-- ============================================================
local function handleTouch(x, y)
    for _, z in ipairs(Zones) do
        if y == z.y and x >= z.x1 and x <= z.x2 then
            local id = z.id
            local arg = z.arg

            -- Tab switching
            for _, tab in ipairs(TABS) do
                if id == "tab_" .. tab then
                    State.tab = tab
                    State.page = 1
                    return true
                end
            end

            -- Home actions
            if id == "read_clip" then
                setMessage("Reading clipboard...", C.info, 3)
                render()
                local mats, err = readMaterials()
                if mats then
                    State.materials = mats
                    State.analysis = nil
                    State.craftQueue = {}
                    State.collectQueue = {}
                    State.craftFailed = {}
                    State.tab = "materials"
                    State.page = 1
                    setMessage("Read " .. #mats .. " materials", C.accent)
                    -- Auto-analyze if AEGIS is connected
                    if State.aegisId then
                        render()
                        setMessage("Analyzing stock...", C.info, 3)
                        render()
                        State.analysis = analyzeMaterials(State.materials)
                        setMessage("Read " .. #mats .. " materials, analyzed", C.accent)
                    end
                else
                    setMessage("Read failed: " .. (err or "?"), C.danger, 6)
                end
                return true
            end

            if id == "scan_aegis" then
                setMessage("Scanning network...", C.info, 3)
                render()
                State.aegisSystems = discoverAegisSystems()
                if #State.aegisSystems > 0 then
                    setMessage("Found " .. #State.aegisSystems .. " AEGIS system(s)", C.accent)
                    if #State.aegisSystems == 1 then
                        State.aegisId = State.aegisSystems[1].id
                        saveConfig()
                        setMessage("Auto-connected to AEGIS #" .. State.aegisId, C.accent)
                    end
                else
                    setMessage("No AEGIS found", C.danger, 5)
                end
                return true
            end

            if id == "refresh_cont" then
                setMessage("Scanning containers...", C.info, 3)
                render()
                State.containers = findContainers()
                setMessage("Found " .. #State.containers .. " container(s)", C.accent)
                State.tab = "containers"
                State.page = 1
                return true
            end

            if id == "sel_aegis" then
                State.aegisId = arg
                saveConfig()
                setMessage("Connected to AEGIS #" .. arg, C.accent)
                return true
            end

            if id == "sel_cont" then
                State.targetChest = arg
                saveConfig()
                setMessage("Target: " .. arg, C.info)
                return true
            end

            -- Pagination
            if id:match("_prev$") then
                State.page = math.max(1, State.page - 1)
                return true
            end
            if id:match("_next$") then
                State.page = State.page + 1
                return true
            end

            -- Analyze
            if id == "analyze" then
                if not State.aegisId then
                    setMessage("Connect to AEGIS first!", C.danger, 4)
                    return true
                end
                setMessage("Analyzing stock...", C.info, 3)
                render()
                State.analysis = analyzeMaterials(State.materials)
                setMessage("Analysis complete", C.accent)
                return true
            end

            -- Start craft
            if id == "start_craft" then
                startCrafting()
                return true
            end

            -- Collect
            if id == "start_collect" or id == "do_collect" then
                startCollection()
                return true
            end

            if id == "goto_cont" then
                State.tab = "containers"
                State.page = 1
                return true
            end

            return true
        end
    end
    return false
end

local function addToCraftFailed(name, need, have, reason)
    for _, f in ipairs(State.craftFailed) do
        if f.name == name then return end
    end
    table.insert(State.craftFailed, { name = name, need = need, have = have or 0, reason = reason })
end

-- ============================================================
-- Craft Monitor (background poll)
-- ============================================================
local function pollCraftStatus()
    if not State.craftMonitor or not State.aegisId then return end
    State.craftStatus = remoteStatus()
    local snap = State.craftStatus
    if not snap or snap.cmd ~= "remote_snap" then return end
    local q = snap.queue or {}
    local busy = snap.busy == true

    -- Consume the latest per-craft result reported by AEGIS (set when it finishes an item).
    local res
    local rid = tonumber(snap.resultId)
    if rid and rid ~= (State.lastResultId or 0) then
        State.lastResultId = rid
        res = snap.result
    end

    for _, cq in ipairs(State.craftQueue) do
        if cq.status ~= "failed" then
            local inQueue = false
            for _, aq in ipairs(q) do
                if (aq.name or aq.item) == cq.name then inQueue = true break end
            end
            if res and res.name == cq.name then
                -- authoritative per-item outcome directly from AEGIS
                if res.ok then
                    cq.status = "done"
                else
                    cq.status = "failed"
                    addToCraftFailed(cq.name, cq.need, 0, res.err or "craft failed")
                end
            elseif inQueue then
                cq.status = busy and "running" or "queued"
            else
                -- no longer in the live queue => AEGIS removed it, i.e. crafted OK.
                -- (startCrafting only leaves items here that were verified as queued,
                --  and AEGIS only removes queued items after a successful craft)
                cq.status = "done"
            end
        end
    end

    -- Finished only when AEGIS is idle AND its queue is drained.
    if busy or #q > 0 then return end
    for _, cq in ipairs(State.craftQueue) do
        if cq.status == "pending" or cq.status == "queued" or cq.status == "running" then
            cq.status = "failed"
            addToCraftFailed(cq.name, cq.need, 0, "Not completed")
        end
    end
    State.craftMonitor = false
    State.craftDone = true
    local newAnalysis = analyzeMaterials(State.materials)
    if newAnalysis then State.analysis = newAnalysis end
    setMessage("Crafting finished. " .. #State.craftFailed .. " item(s) failed.",
        #State.craftFailed > 0 and C.warn or C.accent, 6)
end

-- ============================================================
-- Main
-- ============================================================
local function initScreen()
    local mon = peripheral.find("monitor")
    if mon then
        mon.setTextScale(0.5)
        Screen = mon
    else
        Screen = term.current()
    end

    local w, h = Screen.getSize()
    bufInit(w, h)

    if w < 30 then
        drawClear()
        drawText(1, 1, "Screen too small!", C.danger, C.bg)
        drawText(1, 2, "Need at least 30 wide", C.muted, C.bg)
        bufFlush()
        return false
    end

    return true
end

local function main()
    if not initScreen() then return end
    findReader()
    openModem()
    loadConfig()
    if State.aegisId or State.targetChest then
        local parts = {}
        if State.aegisId then table.insert(parts, "AEGIS #" .. State.aegisId) end
        if State.targetChest then table.insert(parts, "Chest: " .. State.targetChest) end
        setMessage("Config loaded: " .. table.concat(parts, ", "), C.info, 5)
    end
    render()

    local pollTimer = os.startTimer(5)

    while true do
        local evt, p1, p2, p3 = os.pullEvent()

        if evt == "monitor_touch" or (evt == "mouse_click" and Screen == term.current()) then
            local tx, ty = p2, p3
            handleTouch(tx, ty)
            render()

        elseif evt == "timer" then
            if p1 == pollTimer then
                pollCraftStatus()
                render()
                pollTimer = os.startTimer(5)
            elseif p1 == State.msgTimer then
                State.message = ""
                State.msgTimer = nil
                render()
            end

        elseif evt == "key" and p1 == keys.q then
            break
        end
    end

    drawClear()
    drawCenter(math.floor(_fbH / 2), _fbW, "Goodbye!", C.hi, C.bg)
    bufFlush()
end

main()
