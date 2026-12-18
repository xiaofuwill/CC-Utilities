-- Player-range monitor with persisted config (registered,blacklist,admin)

-- Files
local INFO_FILE = "player_config"
local LOG_FILE = "visit_log.txt"
local VISITOR_LOG_FILE = "visitor_log.txt"

-- Defaults
local DEFAULT_CONFIG = {
    range = 64,
    pollInterval = 1,
    leaveGrace = 1,
    registered = { "FFFawa" },
    blacklist = { "BadGuy" },
    admin = { "FFFawa" },
    -- 3-char device identification code (set per-device)
    deviceCode = "",
}

print("Player Detector For SouthCoast Hall Version 3.0")
print("created by Trae AI")

-- ================= 可修改的文本配置 =================
-- Toast 弹窗标题 (JSON格式, \\uXXXX 为中文Unicode, 由MC客户端解析)
local TITLE_JSON = '["",{"text":"\\u6765\\u81ea","italic":true,"color":"#00D3BB"},{"text":"\\u5357\\u6d77\\u5cb8\\u4e2d\\u592e\\u8ba1\\u7b97\\u673a","bold":true,"italic":true,"color":"#F55D8A"}]'
-- Toast 弹窗消息内容 (JSON格式)
local MESSAGE_JSON_FMT = '{"text":"\\u6b22\\u8fce\\u6765\\u5230\\u5357\\u6d77\\u5cb8\\u5de5\\u4e1a\\u533a"}'
-- 聊天消息前缀 (显示在消息括号内, 中文)
local CHAT_PREFIX = "南海岸中央计算机"
-- 弹窗括号样式
local DEFAULT_BRACKETS = "()"
-- 弹窗括号颜色 (Minecraft颜色代码)
local DEFAULT_BRACKET_COLOR = "&c&l"
-- 显示屏标题前缀 (英文, monitor不支持中文; 日期会自动追加)
local MONITOR_TITLE = "SouthCoast Visitors"
-- ====================================================

-- runtime state
local presentCount = {}
local absentCount = {}
local lastSeenName = {}
local sendQueue = {}
local uiActive = false
local pulserQueue = {}
local visitorArriveTime = {}
local recentVisitors = {}
local monitor = peripheral.find("monitor")

-- peripheral helpers (detector/chatbox will be discovered dynamically)
local detector = peripheral.find("playerDetector")

-- load/save config
local function loadConfig()
    local ok, content = pcall(function()
        if fs.exists(INFO_FILE) then
            local fh = fs.open(INFO_FILE, "r")
            local txt = fh.readAll()
            fh.close()
            return txt
        end
        return nil
    end)
    local cfg = {}
    if ok and content then
        local ok2, t = pcall(function() return textutils.unserialize(content) end)
        if ok2 and type(t) == "table" then cfg = t end
    end
    -- merge defaults
    for k, v in pairs(DEFAULT_CONFIG) do if cfg[k] == nil then cfg[k] = v end end
    return cfg
end

local function saveConfig(cfg)
    local ok, err = pcall(function()
        local fh = fs.open(INFO_FILE, "w")
        fh.write(textutils.serialize(cfg))
        fh.close()
    end)
    if ok then
        pcall(function() appendLog("Configuration saved") end)
    else
        pcall(function() appendLog("Configuration save failed: " .. tostring(err)) end)
    end
    return ok, err
end

local function arrayToSet(arr)
    local s = {}
    if type(arr) ~= "table" then return s end
    for _, v in ipairs(arr) do
        if type(v) == "string" then s[v:lower()] = true end
    end
    return s
end

local function appendLog(line)
    local ok = pcall(function()
        local fh = fs.open(LOG_FILE, "a")
        local ts = os.date("!%Y-%m-%dT%H:%M:%SZ", os.time())
        -- assume local offset +8 like original environment is optional; keep UTC
        fh.write(string.format("[%s] %s\n", ts, tostring(line)))
        fh.close()
    end)
    return ok
end

-- 获取现实时间字符串 (使用服务器本地时区, 不额外加偏移)
local function realTimeStr()
    local sec = math.floor(os.epoch("utc") / 1000)
    return os.date("%Y-%m-%d %H:%M:%S", sec)
end

-- 获取现实时间简写 (仅 时:分)
local function realTimeShort()
    local sec = math.floor(os.epoch("utc") / 1000)
    return os.date("%H:%M", sec)
end

-- 获取今日日期 (MM-DD)
local function todayDateStr()
    local sec = math.floor(os.epoch("utc") / 1000)
    return os.date("%m-%d", sec)
end

-- 机制2: 记录非白名单访客的完整访问(到达-离开)到日志文件, 一行
local function logVisit(playerName, arriveStr, leaveStr)
    local ok = pcall(function()
        local fh = fs.open(VISITOR_LOG_FILE, "a")
        fh.write(string.format("[%s - %s] %s\n", arriveStr, leaveStr, tostring(playerName)))
        fh.close()
    end)
    return ok
end

-- 启动时从日志文件加载历史访客记录
local function loadVisitorLog()
    local ok, content = pcall(function()
        if fs.exists(VISITOR_LOG_FILE) then
            local fh = fs.open(VISITOR_LOG_FILE, "r")
            local txt = fh.readAll()
            fh.close()
            return txt
        end
        return nil
    end)
    if not ok or not content then return end
    for line in content:gmatch("[^\n]+") do
        -- 格式: [2026-08-25 14:30:15 - 2026-08-25 14:35:22] Hong_Tea_
        local arriveFull, leaveFull, name = line:match("%[(%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d) %- (%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d)%] (.+)")
        if arriveFull and leaveFull and name then
            name = name:gsub("^%s+", ""):gsub("%s+$", "")
            local arriveShort = arriveFull:match("%d%d:%d%d")
            local leaveShort = leaveFull:match("%d%d:%d%d")
            table.insert(recentVisitors, {
                name = name,
                arriveStr = arriveFull,
                arriveShort = arriveShort,
                leaveStr = leaveFull,
                leaveShort = leaveShort
            })
        end
    end
end

-- 刷新显示屏：显示访客记录 (新在上, 旧在下)
local function refreshMonitor()
    if not monitor then return end
    pcall(function()
        monitor.clear()
        monitor.setCursorPos(1, 1)
        monitor.write("=== " .. MONITOR_TITLE .. " " .. todayDateStr() .. " ===")
        local _, h = monitor.getSize()
        local n = #recentVisitors
        if n == 0 then return end
        -- 从新到旧, 新的在第2行(标题下方), 旧的往下排
        local maxRows = h - 1
        local startIdx = math.max(1, n - maxRows + 1)
        local displayIdx = 0
        for i = n, startIdx, -1 do
            displayIdx = displayIdx + 1
            local y = displayIdx + 1
            if y > h then break end
            monitor.setCursorPos(1, y)
            local v = recentVisitors[i]
            if v.leaveShort then
                monitor.write(string.format("%s  %s-%s", v.name, v.arriveShort, v.leaveShort))
            else
                monitor.write(string.format("%s  %s-", v.name, v.arriveShort))
            end
        end
    end)
end

-- Simple pulser: queue pulses to run in pulserLoop
local function requestPulse(side, duration)
    table.insert(pulserQueue, { side = side or "bottom", duration = tonumber(duration) or 0.5 })
end

local function pulserLoop()
    while true do
        if #pulserQueue > 0 then
            local job = table.remove(pulserQueue, 1)
            pcall(function()
                -- try redstone API if available
                if type(redstone) == "table" and type(redstone.setOutput) == "function" then
                    redstone.setOutput(job.side, true)
                    os.sleep(job.duration)
                    redstone.setOutput(job.side, false)
                end
            end)
        else
            os.sleep(0.2)
        end
    end
end

-- Chatbox discovery and safe invocation
local chatboxes = {}
local chatboxIndex = 0
local lastChatboxRefresh = 0
local CHATBOX_REFRESH_INTERVAL = 30

local function refreshChatboxes()
    local now = os.time()
    if lastChatboxRefresh + CHATBOX_REFRESH_INTERVAL > now and #chatboxes > 0 then return end
    lastChatboxRefresh = now
    local ok, names = pcall(function() return peripheral.getNames() end)
    if not ok or type(names) ~= "table" then chatboxes = {} return end
    local new = {}
    for _, n in ipairs(names) do
        local ok2, t = pcall(function() return peripheral.getType(n) end)
        if ok2 and t == "chatBox" then
            local ok3, w = pcall(peripheral.wrap, n)
            if ok3 and w then table.insert(new, w) end
        end
    end
    chatboxes = new
    chatboxIndex = 0
end

local function safeInvoke(cb, name, ...)
    if not cb or type(name) ~= "string" then return false end
    local fn = cb[name]
    if type(fn) ~= "function" then return false end
    local args = { ... }
    local ok = pcall(function() fn(table.unpack(args)) end)
    if ok then return true end
    ok = pcall(function() fn(cb, table.unpack(args)) end)
    return ok
end

local function safeInvokeErr(cb, name, ...)
    if not cb or type(name) ~= "string" then return false, "invalid parameters" end
    local fn = cb[name]
    if type(fn) ~= "function" then return false, "method not found" end
    local args = { ... }
    local ok, res = pcall(function() return fn(table.unpack(args)) end)
    if ok then return true, nil end
    local ok2, res2 = pcall(function() return fn(cb, table.unpack(args)) end)
    if ok2 then return true, nil end
    return false, tostring(res2 or res)
end

local function anyChatboxHasMethod(name)
    for _, cb in ipairs(chatboxes) do if type(cb[name]) == "function" then return true end end
    return false
end

-- send queue + helpers
local function enqueueSend(item)
    table.insert(sendQueue, 1, item) -- keep simple FIFO via insert at head, pop from tail
end

-- Maximum number of retries for sending a message before dropping it
local SEND_MAX_RETRIES = 3

local function sendLoop()
    while true do
        refreshChatboxes()
        local item = table.remove(sendQueue) -- removes from tail
        if item then
            -- helper to log send failures
            local function logFailure(reason)
                local msg = string.format("Send failure to %s: %s", tostring(item.recipient), tostring(reason))
                print(msg)
                pcall(function() appendLog(msg) end)
            end

            if #chatboxes > 0 then
                chatboxIndex = (chatboxIndex % #chatboxes) + 1
                local cb = chatboxes[chatboxIndex]
                local success = false
                local errReason = nil

                if item.formatted and anyChatboxHasMethod("sendFormattedToastToPlayer") then
                    -- try the formatted toast with safeInvokeErr to capture error message
                    local ok, err = safeInvokeErr(cb, "sendFormattedToastToPlayer", item.formatted.messageJson, item.formatted.titleJson, item.recipient, item.formatted.prefix, item.formatted.brackets, item.formatted.bracketColor, item.formatted.range, item.formatted.utf8Support)
                    if ok then success = true else errReason = err or "unknown error from formatted send" end
                else
                    -- try sendMessageToPlayer with prefix first (if item carries prefix info)
                    if item.prefix then
                        if safeInvoke(cb, "sendMessageToPlayer", item.toastMsg, item.recipient, item.prefix, item.brackets or DEFAULT_BRACKETS, item.bracketColor or DEFAULT_BRACKET_COLOR, item.range or 64, true) then
                            success = true
                        end
                    end
                    -- try common simple send methods, record success
                    if not success then
                        if safeInvoke(cb, "sendToastToPlayer", item.toastMsg, "INFO", item.recipient) then
                            success = true
                        else
                            local candidates = { "sendMessageToPlayer", "sendMessage", "sendToPlayer", "ssendMessageToPlayer" }
                            for _, cname in ipairs(candidates) do
                                if safeInvoke(cb, cname, item.toastMsg, item.recipient) then
                                    success = true
                                    break
                                end
                            end
                        end
                    end
                    if not success then errReason = "no supported send method succeeded" end
                end

                if success then
                    local out = item.toastMsg or "(formatted message)"
                    local ok = pcall(function() appendLog(string.format("Sent to %s: %s", tostring(item.recipient), tostring(out))) end)
                    print("Message sent to " .. tostring(item.recipient) .. ": " .. tostring(out))
                else
                    item._retries = (item._retries or 0) + 1
                    logFailure((errReason or "unknown") .. string.format(" (retry %d)", item._retries))
                    if item._retries < SEND_MAX_RETRIES then
                        -- requeue at head for retry
                        table.insert(sendQueue, 1, item)
                    else
                        local dropMsg = string.format("Dropping message to %s after %d retries", tostring(item.recipient), item._retries)
                        print(dropMsg)
                        pcall(function() appendLog(dropMsg) end)
                    end
                end
            else
                -- no chatboxes available: requeue with retry count and backoff
                item._retries = (item._retries or 0) + 1
                local reason = "no chatboxes available"
                print(string.format("%s; requeueing to %s (retry %d)", reason, tostring(item.recipient), item._retries))
                pcall(function() appendLog(string.format("%s; requeueing to %s (retry %d)", reason, tostring(item.recipient), item._retries)) end)
                if item._retries < SEND_MAX_RETRIES then
                    table.insert(sendQueue, 1, item)
                else
                    local dropMsg = string.format("Dropping message to %s after %d retries (no chatboxes)", tostring(item.recipient), item._retries)
                    print(dropMsg)
                    pcall(function() appendLog(dropMsg) end)
                end
            end

            os.sleep(1)
        else
            os.sleep(0.5)
        end
    end
end

-- helper to send a chat reply to a player (tries direct first, fallback to enqueue)
local function sendChatToPlayer(player, msg, prefix, brackets, bracketColor, range, utf8Support)
    if not player or not msg then return end
    refreshChatboxes()
    -- compress msg into single send (merge lines)
    local out = tostring(msg)
    if #chatboxes > 0 then
        for _, cb in ipairs(chatboxes) do
            -- Prefer player-targeted methods only. Do NOT call broadcast-style sendMessage which may deliver to all players.
            if prefix and brackets and bracketColor then
                -- try formatted send aimed at this player
                if safeInvoke(cb, "sendMessageToPlayer", out, player, prefix, brackets, bracketColor, range or 64, utf8Support or true) then return true end
                if safeInvoke(cb, "sendFormattedToastToPlayer", out, nil, player, prefix, brackets, bracketColor, range or 64, utf8Support or true) then return true end
            else
                local targetedCandidates = { "sendToastToPlayer", "sendMessageToPlayer", "sendToPlayer", "ssendMessageToPlayer" }
                for _, cname in ipairs(targetedCandidates) do
                    if safeInvoke(cb, cname, out, player) then return true end
                end
            end
            -- if none of the player-targeted methods worked for this chatbox, continue to next chatbox
        end
    end
    -- fallback: enqueue as a toast
    print(string.format("sendChatToPlayer: no player-targeted method available; enqueuing message to %s: %s", tostring(player), tostring(out)))
    pcall(function() appendLog(string.format("Enqueue send to %s: %s", tostring(player), tostring(out))) end)
    enqueueSend({ recipient = player, toastMsg = out })
    return false
end

-- Broadcast a short notification to other admins (by name). Does not reveal device code.
local function broadcastToAdmins(actor, text)
    if not actor or not text then return end
    local cfg = loadConfig()
    local adminList = cfg.admin or {}
    for _, an in ipairs(adminList) do
        if an and an:lower() ~= tostring(actor):lower() then
            -- send a direct chat/notification to other admins
            sendChatToPlayer(an, string.format("[AdminNotice] %s: %s", tostring(actor), tostring(text)), CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
            print(string.format("Broadcast to admin %s: %s -- by %s", tostring(an), tostring(text), tostring(actor)))
            pcall(function() appendLog(string.format("Broadcast to admin %s: %s -- by %s", tostring(an), tostring(text), tostring(actor))) end)
        end
    end
end

-- Authorization stack: lowername -> expiry timestamp
local authStack = {}
local AUTH_TTL = 300 -- seconds

local function authorizeAdminOnce(lname)
    if not lname then return end
    authStack[lname] = os.time() + AUTH_TTL
end

local function isAdminAuthorized(lname)
    if not lname then return false end
    local exp = authStack[lname]
    if not exp then return false end
    if os.time() > exp then authStack[lname] = nil; return false end
    return true
end

-- Ensure device code present in config; prompt local operator if missing
local function ensureDeviceCode()
    local cfg = loadConfig()
    if not cfg.deviceCode or tostring(cfg.deviceCode) == "" then
        -- try to prompt on local terminal
        if term then
            print("Device 3-char code not set. Enter a 3-character code (alnum):")
            local ok, code = pcall(read)
            if ok and code then
                code = tostring(code):gsub("%s+", ""):upper()
                if code:match("^%w%w%w$") then
                    cfg.deviceCode = code
                    saveConfig(cfg)
                    print("Device code saved: " .. code)
                else
                    print("Invalid code; using empty. Re-run to set.")
                end
            end
        end
    end
end

-- Chat-driven hidden editor that requires :edit CODE to authorize per-device
local chatSessions = {} -- lname -> session state { editing = listName }

local function chatLoop()
    while true do
        local ev, pname, message = os.pullEvent("chat")
        if not pname or not message then goto continue end
        local username = tostring(pname)
        local lname = username:lower()
        local cfg = loadConfig()
        local adminSet = arrayToSet(cfg.admin)

        -- only admins may attempt to use the editor
        if not adminSet[lname] then goto continue end

        -- message parse
        local msg = tostring(message)
        if msg:sub(1,5) == ":edit" then
            local rest = msg:sub(6) or ""
            rest = rest:gsub("^%s+", ""):gsub("%s+$", "")

            -- if user supplies exactly a 3-char code directly after :edit -> authorize
            if rest:match("^%w%w%w$") then
                local code = rest:upper()
                if code == (cfg.deviceCode or "") then
                    local wasAuth = isAdminAuthorized(lname)
                    -- refresh or set authorization (reset TTL)
                    authorizeAdminOnce(lname)
                    -- send menu immediately after successful auth (or refresh)
                    local menu = {
                        (wasAuth and "Authorization refreshed." or "Authorized for editing."),
                        "Hidden Editor:",
                        "1) registered",
                        "2) blacklist",
                        "3) admin",
                        "r) set range",
                        "q) quit",
                        "Examples: :edit 1 | :edit 1 add Name | :edit r 64",
                    }
                    sendChatToPlayer(username, table.concat(menu, "\n"), CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                    print(string.format("Admin %s authorized (device).", tostring(username)))
                    pcall(function() appendLog(string.format("Admin %s authorized (device)", tostring(username))) end)
                else
                    -- on mismatch: do not reply (silent)
                end
                goto continue
            end

            -- otherwise require existing authorization
            if not isAdminAuthorized(lname) then
                sendChatToPlayer(username, "Not authorized on this device. Send ':edit CODE' where CODE is the device 3-char code.", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                print(string.format("Admin %s attempted to use editor but is not authorized.", tostring(username)))
                pcall(function() appendLog(string.format("Unauthorized edit attempt by %s", tostring(username))) end)
                goto continue
            end

            -- now process editor commands for authorized admin
            local session = chatSessions[lname] or { editing = nil }

            if rest == "" then
                -- show main menu (single message)
                local menu = {
                    "Hidden Editor:",
                    "1) registered",
                    "2) blacklist",
                    "3) admin",
                    "r) set range",
                    "q) quit",
                    "Examples: :edit 1 | :edit 1 add Name | :edit r 64",
                }
                sendChatToPlayer(username, table.concat(menu, "\n"), CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                chatSessions[lname] = session
                print(string.format("Admin %s opened editor menu.", tostring(username)))
                pcall(function() appendLog(string.format("Admin %s opened editor menu", tostring(username))) end)
                goto continue
            end

            -- numeric selection
            if rest:match("^%d+$") then
                local choice = tonumber(rest)
                local listName = (choice == 1) and "registered" or (choice == 2) and "blacklist" or (choice == 3) and "admin" or nil
                if listName then
                    session.editing = listName
                    chatSessions[lname] = session
                    sendChatToPlayer(username, ("Editing %s. Commands: add <name> | del <name> | show | back"):format(listName), CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                    print(string.format("Admin %s editing list %s", tostring(username), tostring(listName)))
                    pcall(function() appendLog(string.format("Admin %s editing list %s", tostring(username), tostring(listName))) end)
                else
                    sendChatToPlayer(username, "Invalid selection", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                end
                goto continue
            end

            -- verbs with args
            local verb, arg = rest:match("^(%S+)%s*(.*)$")
            verb = verb and verb:lower() or ""
            arg = arg or ""

            if verb == "add" then
                if not session.editing then sendChatToPlayer(username, "No list selected. Use :edit <number> to choose a list first.", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                    local nameToAdd = arg:gsub("^%s+",""):gsub("%s+$", "")
                    if nameToAdd == "" then sendChatToPlayer(username, "Empty name", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                        local cfg2 = loadConfig()
                        cfg2[session.editing] = cfg2[session.editing] or {}
                        local exists = false
                        for _, v in ipairs(cfg2[session.editing]) do if v == nameToAdd then exists = true; break end end
                        if exists then sendChatToPlayer(username, nameToAdd .. " already in " .. session.editing, CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                            local inOther = {}
                            for _, ln in ipairs({"registered","blacklist","admin"}) do
                                if ln ~= session.editing then
                                    for _, v in ipairs(cfg2[ln] or {}) do if v == nameToAdd then table.insert(inOther, ln); break end end
                                end
                            end
                            local msgs = {}
                            if #inOther > 0 then table.insert(msgs, "Warning: already in: " .. table.concat(inOther, ", ")) end
                            table.insert(cfg2[session.editing], nameToAdd)
                            saveConfig(cfg2)
                            table.insert(msgs, "Added " .. nameToAdd .. " to " .. session.editing)
                            sendChatToPlayer(username, table.concat(msgs, "\n"), CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                            print(string.format("Admin %s added %s to %s", tostring(username), tostring(nameToAdd), tostring(session.editing)))
                            pcall(function() appendLog(string.format("Admin %s added %s to %s", tostring(username), tostring(nameToAdd), tostring(session.editing))) end)
                            broadcastToAdmins(username, string.format("added %s to %s", tostring(nameToAdd), tostring(session.editing)))
                        end
                    end
                end
                goto continue
            elseif verb == "del" then
                if not session.editing then sendChatToPlayer(username, "No list selected.", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                    local nameToDel = arg:gsub("^%s+",""):gsub("%s+$", "")
                    if nameToDel == "" then sendChatToPlayer(username, "Empty name", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                        local cfg2 = loadConfig(); cfg2[session.editing] = cfg2[session.editing] or {}
                        local removed = false
                        for i = #cfg2[session.editing], 1, -1 do if cfg2[session.editing][i] == nameToDel then table.remove(cfg2[session.editing], i); removed = true end end
                        if removed then saveConfig(cfg2); sendChatToPlayer(username, "Removed " .. nameToDel, CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else sendChatToPlayer(username, nameToDel .. " not found", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) end
                        if removed then
                            print(string.format("Admin %s removed %s from %s", tostring(username), tostring(nameToDel), tostring(session.editing)))
                            pcall(function() appendLog(string.format("Admin %s removed %s from %s", tostring(username), tostring(nameToDel), tostring(session.editing))) end)
                            broadcastToAdmins(username, string.format("removed %s from %s", tostring(nameToDel), tostring(session.editing)))
                        end
                    end
                end
                goto continue
            elseif verb == "show" or verb == "list" then
                if not session.editing then sendChatToPlayer(username, "No list selected.", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                    local cfg2 = loadConfig(); local listt = cfg2[session.editing] or {}
                    local lines = { ("Contents of %s (%d):"):format(session.editing, #listt) }
                    for i, v in ipairs(listt) do table.insert(lines, string.format(" %d) %s", i, v)) end
                    sendChatToPlayer(username, table.concat(lines, "\n"), CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                    print(string.format("Admin %s requested show for %s", tostring(username), tostring(session.editing)))
                    pcall(function() appendLog(string.format("Admin %s show %s", tostring(username), tostring(session.editing))) end)
                end
                goto continue
            elseif verb == "back" then
                session.editing = nil; chatSessions[lname] = session; sendChatToPlayer(username, "Back to main menu", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                print(string.format("Admin %s back to main menu", tostring(username)))
                pcall(function() appendLog(string.format("Admin %s back to main menu", tostring(username))) end)
                goto continue
            elseif verb == "r" then
                local n = tonumber(arg)
                if n and n > 0 then local cfg2 = loadConfig(); cfg2.range = n; saveConfig(cfg2); sendChatToPlayer(username, "Range updated to " .. tostring(n), CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else sendChatToPlayer(username, "Invalid range. Use :edit r <number>", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) end
                if n and n > 0 then
                    print(string.format("Admin %s set range to %s", tostring(username), tostring(n)))
                    pcall(function() appendLog(string.format("Admin %s set range to %s", tostring(username), tostring(n))) end)
                    broadcastToAdmins(username, string.format("set range to %s", tostring(n)))
                end
                goto continue
            elseif verb == "q" or verb == "quit" then
                chatSessions[lname] = nil
                -- if admin was authorized in authStack, revoke their authorization on quit
                if isAdminAuthorized(lname) then authStack[lname] = nil end
                sendChatToPlayer(username, "Exiting hidden editor", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                print(string.format("Admin %s exited editor", tostring(username)))
                pcall(function() appendLog(string.format("Admin %s exited editor", tostring(username))) end)
                goto continue
            else
                sendChatToPlayer(username, "Unknown edit command. Use :edit to show menu.", CHAT_PREFIX, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                print(string.format("Admin %s sent unknown edit command: %s", tostring(username), tostring(rest)))
                pcall(function() appendLog(string.format("Admin %s unknown edit command: %s", tostring(username), tostring(rest))) end)
                goto continue
            end
        end
        ::continue::
    end
end

-- Polling loop: 机制1+2+3
local function pollLoop()
    while true do
        local config = loadConfig()
        local registeredSet = arrayToSet(config.registered)
        local blacklistSet = arrayToSet(config.blacklist)
        local adminSet = arrayToSet(config.admin)

        local ok, players = pcall(function()
            if detector and type(detector.getPlayersInRange) == "function" then
                return detector.getPlayersInRange(config.range or 64)
            end
            return {}
        end)

        players = (ok and players) or {}
        local curSet = {}
        for _, p in ipairs(players) do curSet[p] = true end

        -- 找出当前在范围内的白名单玩家(registered + admin)
        local whitelistInRange = {}
        for _, p in ipairs(players) do
            local lname = (type(p) == "string") and p:lower() or tostring(p)
            if registeredSet[lname] or adminSet[lname] then
                table.insert(whitelistInRange, p)
            end
        end

        for _, p in ipairs(players) do
            local lname = (type(p) == "string") and p:lower() or tostring(p)
            if presentCount[p] then
                presentCount[p] = presentCount[p] + 1
            else
                -- 新玩家进入
                presentCount[p] = 1

                -- 机制1: 向该玩家发送"欢迎来到南海岸"弹窗(格式与之前一致)
                local formatted = nil
                if anyChatboxHasMethod("sendFormattedToastToPlayer") then
                    formatted = {
                        titleJson = TITLE_JSON,
                        messageJson = MESSAGE_JSON_FMT,
                        prefix = "&f" .. tostring(p),
                        brackets = DEFAULT_BRACKETS,
                        bracketColor = DEFAULT_BRACKET_COLOR,
                        range = config.range or 64,
                        utf8Support = true,
                    }
                end
                enqueueSend({ recipient = tostring(p), toastMsg = "Welcome to SouthCoast", formatted = formatted })
                if not uiActive then print("[Welcome] " .. tostring(p) .. " entered range") end

                -- 判断是否白名单
                local isWhitelist = registeredSet[lname] or adminSet[lname]

                if not isWhitelist then
                    -- 机制2: 记录非白名单访客到达时间(不写入日志, 离开时才写)
                    local arriveStr = realTimeStr()
                    local arriveShort = realTimeShort()
                    visitorArriveTime[p] = { str = arriveStr, short = arriveShort }
                    table.insert(recentVisitors, { name = tostring(p), arriveStr = arriveStr, arriveShort = arriveShort })
                    refreshMonitor()
                    if not uiActive then print(string.format("[Visitor] %s arrived %s", tostring(p), arriveStr)) end
                    pcall(function() appendLog(string.format("Visitor %s arrived %s", tostring(p), arriveStr)) end)

                    -- 机制3: 向范围内的白名单玩家发送通知(入队, 避免频率限制丢消息)
                    if #whitelistInRange > 0 then
                        local notifyMsg = tostring(p) .. " 玩家进入侦测区"
                        for _, wplayer in ipairs(whitelistInRange) do
                            local wlname = (type(wplayer) == "string") and wplayer:lower() or tostring(wplayer)
                            if wlname ~= lname then
                                enqueueSend({
                                    recipient = tostring(wplayer),
                                    toastMsg = notifyMsg,
                                    prefix = CHAT_PREFIX,
                                    brackets = DEFAULT_BRACKETS,
                                    bracketColor = DEFAULT_BRACKET_COLOR,
                                    range = config.range or 64,
                                })
                            end
                        end
                    end

                    -- 红石脉冲(非黑名单、非VIP)
                    if not blacklistSet[lname] then
                        requestPulse("bottom", 0.5)
                    end
                end
            end
            absentCount[p] = 0
            lastSeenName[p] = p
        end

        -- 清理离开的玩家
        local toRemove = {}
        for name, _ in pairs(presentCount) do
            if not curSet[name] then
                absentCount[name] = (absentCount[name] or 0) + 1
                if absentCount[name] >= (config.leaveGrace or 2) then
                    table.insert(toRemove, name)
                end
            end
        end
        for _, name in ipairs(toRemove) do
            local lname = (type(name) == "string") and name:lower() or tostring(name)
            local status = (blacklistSet[lname] and "BLACKLIST") or ((registeredSet[lname] or adminSet[lname]) and "WHITELIST") or "VISITOR"
            local seen = lastSeenName[name] or name

            -- 非白名单访客离开: 写入完整访问记录(到达-离开, 一行)
            local arriveInfo = visitorArriveTime[name]
            if arriveInfo then
                local leaveStr = realTimeStr()
                local leaveShort = realTimeShort()
                logVisit(name, arriveInfo.str, leaveStr)
                -- 更新 recentVisitors 对应条目
                for _, v in ipairs(recentVisitors) do
                    if v.name == tostring(name) and not v.leaveStr then
                        v.leaveStr = leaveStr
                        v.leaveShort = leaveShort
                        break
                    end
                end
                refreshMonitor()
                if not uiActive then print(string.format("[Visitor] %s left %s", tostring(name), leaveStr)) end
                pcall(function() appendLog(string.format("Visitor %s left %s", tostring(name), leaveStr)) end)
                visitorArriveTime[name] = nil
            else
                appendLog(string.format("%s left range (status=%s, lastSeen=%s)", name, status, seen))
            end

            presentCount[name] = nil
            absentCount[name] = nil
            lastSeenName[name] = nil
        end

        os.sleep((config.pollInterval or 5))
    end
end

-- Local hidden UI (terminal) — keep simple
local function uiLoop()
    local ktab = rawget(_G, "keys")
    while true do
        local ev, key = os.pullEvent("key")
        local keyName = nil
        if ktab and ktab.getName then keyName = ktab.getName(key) else keyName = tostring(key) end
        if keyName and tostring(keyName):lower() == "p" then
            uiActive = true
            local running = true
            while running do
                print('\n-- Hidden List Editor --')
                print('1) registered')
                print('2) blacklist')
                print('r) set range')
                print('q) quit editor')
                io.write('Choose: ')
                local ok, choice = pcall(read)
                if not ok or not choice then choice = '' end
                choice = tostring(choice)
                if choice == 'q' then running = false
                elseif choice == 'r' then io.write('Enter new range: '); local ok2, inpt = pcall(read); if ok2 and inpt and inpt ~= '' then local n = tonumber(inpt); if n and n > 0 then local cfg = loadConfig(); cfg.range = n; saveConfig(cfg); print('Range updated') else print('Invalid') end end
                elseif choice == '1' or choice == '2' or choice == '3' then
                    local listName = (choice == '1') and 'registered' or (choice == '2') and 'blacklist' or (choice == '3') and 'admin' or nil
                    local editing = true
                    while editing do
                        print('\nEditing: ' .. listName)
                        print('Commands: add <name> | del <name> | show | back')
                        io.write('> ')
                        local ok2, line = pcall(read)
                        if not ok2 or not line then line = '' end
                        local cmd, arg = line:match('^(%S+)%s*(%S*)')
                        cmd = cmd and cmd:lower() or ''
                        arg = arg or ''
                        if cmd == 'add' and arg ~= '' then
                            local cfg2 = loadConfig(); cfg2[listName] = cfg2[listName] or {}
                            local exists = false; for _, v in ipairs(cfg2[listName]) do if v == arg then exists = true; break end end
                            if not exists then table.insert(cfg2[listName], arg); saveConfig(cfg2); print('Added') else print('Exists') end
                        elseif cmd == 'del' and arg ~= '' then local cfg2 = loadConfig(); cfg2[listName] = cfg2[listName] or {}; local removed = false; for i = #cfg2[listName], 1, -1 do if cfg2[listName][i] == arg then table.remove(cfg2[listName], i); removed = true end end; if removed then saveConfig(cfg2); print('Removed') else print('Not found') end
                        elseif cmd == 'show' or cmd == 'list' then local cfg2 = loadConfig(); local listt = cfg2[listName] or {}; print('Contents: ' .. tostring(#listt)); for i, v in ipairs(listt) do print(string.format(' %d) %s', i, v)) end
                        elseif cmd == 'back' then editing = false
                        else print('Unknown') end
                    end
                else print('Unknown option') end
            end
            uiActive = false
            print('Exiting hidden editor')
        end
    end
end

-- startup: load visitor history, ensure device code, refresh monitor
loadVisitorLog()
refreshMonitor()
ensureDeviceCode()

-- run loops
local parallel_api = rawget(_G, "parallel")
if parallel_api and parallel_api.waitForAny then
    parallel_api.waitForAny(pollLoop, uiLoop, pulserLoop, sendLoop, chatLoop)
else
    pollLoop()
end
