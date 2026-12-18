-- Player-range monitor with persisted config (registered, blacklist, special, admin)

-- Files
local INFO_FILE = "player_config"
local LOG_FILE = "visit_log.txt"

-- Defaults
local DEFAULT_CONFIG = {
    range = 64,
    pollInterval = 1,
    leaveGrace = 1,
    registered = { "FFFawa" },
    blacklist = { "BadGuy" },
    special = { "VIP" },
    admin = { "FFFawa" },
    -- 3-char device identification code (set per-device)
    deviceCode = "",
}

print("Player Detector For SouthCoast Hall Version 3.0")
print("created by QiuYuan_")

local TITLE_JSON = '["",{"text":"\\u6765\\u81ea","italic":true,"color":"#00D3BB"},{"text":"\\u5357\\u6d77\\u5cb8\\u4e2d\\u592e\\u8ba1\\u7b97\\u673a","bold":true,"italic":true,"color":"#F55D8A"}]'
local MESSAGE_JSON_FMT = '{"text":"\\u8fdb\\u5165\\u8bbe\\u5b9a\\u76d1\\u6d4b\\u533a"}'



--GoldenTimeFactory 
--                  local titleJson = '["",{"text":"\\u6765\\u81ea","italic":true,"color":"dark_green"},{"text":"NEKO","color":"light_purple"},{"text":"\\u548c"},{"text":"\\u5c0f\\u9c7c","color":"gold"},{"text":"\\u7684"},{"text":"\\u9ec4\\u91d1\\u65f6\\u4ee3\\u5de5\\u5382","bold":true,"color":"yellow"}]'
--                  local messageJson = '{"text":"\\u8fdb\\u5165\\u8bbe\\u5b9a\\u76d1\\u6d4b\\u533a"}'

local DEFAULT_BRACKETS = "()"
local DEFAULT_BRACKET_COLOR = "&c&l"

-- runtime state
local presentCount = {}
local absentCount = {}
local lastSeenName = {}
local sendQueue = {}
local uiActive = false
local pulserQueue = {}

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
                    -- try common simple send methods, record success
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
            sendChatToPlayer(an, string.format("[AdminNotice] %s: %s", tostring(actor), tostring(text)), cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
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
                        "3) special",
                        "4) admin",
                        "r) set range",
                        "q) quit",
                        "Examples: :edit 1 | :edit 1 add Name | :edit r 64",
                    }
                    sendChatToPlayer(username, table.concat(menu, "\n"), cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                    print(string.format("Admin %s authorized (device).", tostring(username)))
                    pcall(function() appendLog(string.format("Admin %s authorized (device)", tostring(username))) end)
                else
                    -- on mismatch: do not reply (silent)
                end
                goto continue
            end

            -- otherwise require existing authorization
            if not isAdminAuthorized(lname) then
                sendChatToPlayer(username, "Not authorized on this device. Send ':edit CODE' where CODE is the device 3-char code.", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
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
                    "3) special",
                    "4) admin",
                    "r) set range",
                    "q) quit",
                    "Examples: :edit 1 | :edit 1 add Name | :edit r 64",
                }
                sendChatToPlayer(username, table.concat(menu, "\n"), cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                chatSessions[lname] = session
                print(string.format("Admin %s opened editor menu.", tostring(username)))
                pcall(function() appendLog(string.format("Admin %s opened editor menu", tostring(username))) end)
                goto continue
            end

            -- numeric selection
            if rest:match("^%d+$") then
                local choice = tonumber(rest)
                local listName = (choice == 1) and "registered" or (choice == 2) and "blacklist" or (choice == 3) and "special" or (choice == 4) and "admin" or nil
                if listName then
                    session.editing = listName
                    chatSessions[lname] = session
                    sendChatToPlayer(username, ("Editing %s. Commands: add <name> | del <name> | show | back"):format(listName), cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                    print(string.format("Admin %s editing list %s", tostring(username), tostring(listName)))
                    pcall(function() appendLog(string.format("Admin %s editing list %s", tostring(username), tostring(listName))) end)
                else
                    sendChatToPlayer(username, "Invalid selection", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                end
                goto continue
            end

            -- verbs with args
            local verb, arg = rest:match("^(%S+)%s*(.*)$")
            verb = verb and verb:lower() or ""
            arg = arg or ""

            if verb == "add" then
                if not session.editing then sendChatToPlayer(username, "No list selected. Use :edit <number> to choose a list first.", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                    local nameToAdd = arg:gsub("^%s+",""):gsub("%s+$", "")
                    if nameToAdd == "" then sendChatToPlayer(username, "Empty name", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                        local cfg2 = loadConfig()
                        cfg2[session.editing] = cfg2[session.editing] or {}
                        local exists = false
                        for _, v in ipairs(cfg2[session.editing]) do if v == nameToAdd then exists = true; break end end
                        if exists then sendChatToPlayer(username, nameToAdd .. " already in " .. session.editing, cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                            local inOther = {}
                            for _, ln in ipairs({"registered","blacklist","special","admin"}) do
                                if ln ~= session.editing then
                                    for _, v in ipairs(cfg2[ln] or {}) do if v == nameToAdd then table.insert(inOther, ln); break end end
                                end
                            end
                            local msgs = {}
                            if #inOther > 0 then table.insert(msgs, "Warning: already in: " .. table.concat(inOther, ", ")) end
                            table.insert(cfg2[session.editing], nameToAdd)
                            saveConfig(cfg2)
                            table.insert(msgs, "Added " .. nameToAdd .. " to " .. session.editing)
                            sendChatToPlayer(username, table.concat(msgs, "\n"), cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                            print(string.format("Admin %s added %s to %s", tostring(username), tostring(nameToAdd), tostring(session.editing)))
                            pcall(function() appendLog(string.format("Admin %s added %s to %s", tostring(username), tostring(nameToAdd), tostring(session.editing))) end)
                            broadcastToAdmins(username, string.format("added %s to %s", tostring(nameToAdd), tostring(session.editing)))
                        end
                    end
                end
                goto continue
            elseif verb == "del" then
                if not session.editing then sendChatToPlayer(username, "No list selected.", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                    local nameToDel = arg:gsub("^%s+",""):gsub("%s+$", "")
                    if nameToDel == "" then sendChatToPlayer(username, "Empty name", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                        local cfg2 = loadConfig(); cfg2[session.editing] = cfg2[session.editing] or {}
                        local removed = false
                        for i = #cfg2[session.editing], 1, -1 do if cfg2[session.editing][i] == nameToDel then table.remove(cfg2[session.editing], i); removed = true end end
                        if removed then saveConfig(cfg2); sendChatToPlayer(username, "Removed " .. nameToDel, cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else sendChatToPlayer(username, nameToDel .. " not found", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) end
                        if removed then
                            print(string.format("Admin %s removed %s from %s", tostring(username), tostring(nameToDel), tostring(session.editing)))
                            pcall(function() appendLog(string.format("Admin %s removed %s from %s", tostring(username), tostring(nameToDel), tostring(session.editing))) end)
                            broadcastToAdmins(username, string.format("removed %s from %s", tostring(nameToDel), tostring(session.editing)))
                        end
                    end
                end
                goto continue
            elseif verb == "show" or verb == "list" then
                if not session.editing then sendChatToPlayer(username, "No list selected.", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else
                    local cfg2 = loadConfig(); local listt = cfg2[session.editing] or {}
                    local lines = { ("Contents of %s (%d):"):format(session.editing, #listt) }
                    for i, v in ipairs(listt) do table.insert(lines, string.format(" %d) %s", i, v)) end
                    sendChatToPlayer(username, table.concat(lines, "\n"), cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                    print(string.format("Admin %s requested show for %s", tostring(username), tostring(session.editing)))
                    pcall(function() appendLog(string.format("Admin %s show %s", tostring(username), tostring(session.editing))) end)
                end
                goto continue
            elseif verb == "back" then
                session.editing = nil; chatSessions[lname] = session; sendChatToPlayer(username, "Back to main menu", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                print(string.format("Admin %s back to main menu", tostring(username)))
                pcall(function() appendLog(string.format("Admin %s back to main menu", tostring(username))) end)
                goto continue
            elseif verb == "r" then
                local n = tonumber(arg)
                if n and n > 0 then local cfg2 = loadConfig(); cfg2.range = n; saveConfig(cfg2); sendChatToPlayer(username, "Range updated to " .. tostring(n), cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) else sendChatToPlayer(username, "Invalid range. Use :edit r <number>", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true) end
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
                sendChatToPlayer(username, "Exiting hidden editor", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                print(string.format("Admin %s exited editor", tostring(username)))
                pcall(function() appendLog(string.format("Admin %s exited editor", tostring(username))) end)
                goto continue
            else
                sendChatToPlayer(username, "Unknown edit command. Use :edit to show menu.", cfg.deviceCode, DEFAULT_BRACKETS, "&c", cfg.range or 64, true)
                print(string.format("Admin %s sent unknown edit command: %s", tostring(username), tostring(rest)))
                pcall(function() appendLog(string.format("Admin %s unknown edit command: %s", tostring(username), tostring(rest))) end)
                goto continue
            end
        end
        ::continue::
    end
end

-- Polling loop: detect players and notify registered/admins
local function pollLoop()
    while true do
        local config = loadConfig()
        local registeredSet = arrayToSet(config.registered)
        local blacklistSet = arrayToSet(config.blacklist)
        local specialSet = arrayToSet(config.special)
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

        for _, p in ipairs(players) do
            local lname = (type(p) == "string") and p:lower() or tostring(p)
            if presentCount[p] then
                presentCount[p] = presentCount[p] + 1
            else
                presentCount[p] = 1
                local msg = nil
                if blacklistSet[lname] then
                    msg = "Blacklisted player '" .. p .. "' entered range"
                elseif specialSet[lname] then
                    msg = "Welcome VIP '" .. p .. "'!"
                elseif registeredSet[lname] or adminSet[lname] then
                    msg = "Welcome back '" .. p .. "'"
                else
                    msg = "Unregistered visitor: '" .. p .. "'"
                end
                if not uiActive and msg then print(msg) end

                -- 为所有在线玩家发送弹窗信息
                local statusTag = ""
                if blacklistSet[lname] then statusTag = "[BLACKLIST] " elseif specialSet[lname] then statusTag = "[VIP] " elseif registeredSet[lname] or adminSet[lname] then statusTag = "[REGISTERED] " else statusTag = "[UNREGISTERED] " end
                local toastMsg = statusTag .. '"' .. tostring(p) .. '" visit'

                local okOnline, onlinePlayers = pcall(function() if detector and detector.getOnlinePlayers then return detector.getOnlinePlayers() end end)
                if okOnline and type(onlinePlayers) == "table" then
                    for _, playerName in ipairs(onlinePlayers) do
                        local formatted = nil
                        if anyChatboxHasMethod("sendFormattedToastToPlayer") then
                            local titleJson = TITLE_JSON
                            local messageJson = MESSAGE_JSON_FMT
                            formatted = {
                                titleJson = titleJson,
                                messageJson = messageJson,
                                -- put the detected player id into the bracket prefixed with &c so it's red
                                prefix = "&f" .. tostring(p),
                                brackets = DEFAULT_BRACKETS,
                                bracketColor = DEFAULT_BRACKET_COLOR,
                                range = config.range or 64,
                                utf8Support = true,
                            }
                        end
                        enqueueSend({ recipient = playerName, toastMsg = toastMsg, formatted = formatted })
                    end
                end

                if not blacklistSet[lname] and not specialSet[lname] and not (registeredSet[lname] or adminSet[lname]) then
                    requestPulse("bottom", 0.5)
                end
            end
            absentCount[p] = 0
            lastSeenName[p] = p
        end

        local toRemove = {}
        for name, _ in pairs(presentCount) do if not curSet[name] then absentCount[name] = (absentCount[name] or 0) + 1; if absentCount[name] >= (config.leaveGrace or 2) then table.insert(toRemove, name) end end end
        for _, name in ipairs(toRemove) do
            local lname = (type(name) == "string") and name:lower() or tostring(name)
            local status = (arrayToSet(config.blacklist)[lname] and "BLACKLIST") or ((arrayToSet(config.registered)[lname] or arrayToSet(config.admin)[lname]) and "REGISTERED") or "UNREGISTERED"
            local seen = lastSeenName[name] or name
            appendLog(string.format("%s left range (status=%s, lastSeen=%s)", name, status, seen))
            presentCount[name] = nil; absentCount[name] = nil; lastSeenName[name] = nil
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
                print('3) special')
                print('r) set range')
                print('q) quit editor')
                io.write('Choose: ')
                local ok, choice = pcall(read)
                if not ok or not choice then choice = '' end
                choice = tostring(choice)
                if choice == 'q' then running = false
                elseif choice == 'r' then io.write('Enter new range: '); local ok2, inpt = pcall(read); if ok2 and inpt and inpt ~= '' then local n = tonumber(inpt); if n and n > 0 then local cfg = loadConfig(); cfg.range = n; saveConfig(cfg); print('Range updated') else print('Invalid') end end
                elseif choice == '1' or choice == '2' or choice == '3' then
                    local listName = (choice == '1') and 'registered' or (choice == '2') and 'blacklist' or 'special'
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

-- startup: ensure device code exists (prompt local operator once)
ensureDeviceCode()

-- run loops
local parallel_api = rawget(_G, "parallel")
if parallel_api and parallel_api.waitForAny then
    parallel_api.waitForAny(pollLoop, uiLoop, pulserLoop, sendLoop, chatLoop)
else
    pollLoop()
end
