--[[
  CC Git Uploader  v1.0.0
  =======================
  Browse the files inside a ComputerCraft / CC:Tweaked computer and upload
  any chosen file (or several marked files) straight into a GitHub repo.
  Same idea as the AEGIS "EXPORT TO GITHUB" button, but for arbitrary files.

  WHY
  ---
  AEGIS can only export its own recipe JSON. This tool uploads ANY file you
  pick: scripts, configs, logs, data files.

  REQUIREMENTS
  ------------
  - CC:Tweaked with the HTTP API enabled
  - A GitHub token that can write to the target repo
    (classic: scope "repo" / fine-grained: Contents = Read and write)
  - Optional: a monitor next to the computer (advanced monitor for colours)
    and a touch-capable setup

  USAGE
  -----
    git_upload                   interactive browser
    git_upload <local> [remote]  upload one file directly, no UI
    git_upload cfg               print the saved configuration

  KEYS
  ----
    Up / Down / PgUp / PgDn      move cursor
    Enter                        open folder  /  pick file
    Backspace                    go to the parent folder
    Space                        mark / unmark a file (multi upload)
    U                            upload marked files (or the one under cursor)
    S                            settings (repo / token / branch / prefix)
    B                            browse what is already on the repo
    R  refresh                   H  toggle hidden files        Q  quit

  NOTES
  -----
  - Files are read in binary mode, so any file type works.
  - GitHub's Contents API takes files up to 1 MB. Larger files are pushed
    through the Git Data API (blob -> tree -> commit -> ref), so big files
    work too.
  - The token is saved as plain text in git_upload_cfg.json. Keep that file
    private and never commit it to a public repo.
]]

local VERSION  = "1.0.0"
local CFG_FILE = "git_upload_cfg.json"

-- Trim spaces/tabs/newlines off both ends (pattern free on purpose).
-- A pasted GitHub token often carries a trailing space or newline, which
-- makes the API answer 401 - so every stored string goes through this.
local function trim(s)
    s = tostring(s or "")
    local ws = { [" "] = true, ["\t"] = true, ["\n"] = true, ["\r"] = true }
    while #s > 0 and ws[s:sub(1, 1)] do s = s:sub(2) end
    while #s > 0 and ws[s:sub(-1)] do s = s:sub(1, -2) end
    return s
end

-- ============================================================
-- Config
-- ============================================================
local Cfg = {
    repo          = "",      -- "owner/repo"
    token         = "",      -- "ghp_..." / "github_pat_..."
    branch        = "",      -- "" = use the repo default branch
    prefix        = "",      -- remote folder, e.g. "cc/"  ("" = repo root)
    startDir      = "/",     -- local folder to open first
    useMonitor    = true,    -- draw on a monitor when one is attached
    keepStructure = false,   -- true = mirror the local folder tree on the repo
    gitDataApi    = true,    -- allow the Git Data API fallback (files > 1 MB)
}

local function loadCfg()
    if fs.exists(CFG_FILE) then
        local f = fs.open(CFG_FILE, "r")
        if f then
            local raw = f.readAll()
            f:close()
            local ok, data = pcall(textutils.unserializeJSON, raw)
            if ok and type(data) == "table" then
                for k, v in pairs(data) do
                    if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then
                        if type(v) == "string" then v = trim(v) end
                        Cfg[k] = v
                    end
                end
            end
        end
    end
end

local function saveCfg()
    local f = fs.open(CFG_FILE, "w")
    if not f then return false end
    f.write(textutils.serializeJSON(Cfg))
    f:close()
    return true
end

-- ============================================================
-- Small utilities
-- ============================================================
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function b64enc(data)
    local out = {}
    local n = #data
    local i = 1
    while i <= n do
        local a = string.byte(data, i) or 0
        local b = string.byte(data, i + 1) or 0
        local c = string.byte(data, i + 2) or 0
        local v = a * 65536 + b * 256 + c
        local rem = n - i + 1
        out[#out + 1] = B64:sub(math.floor(v / 262144) % 64 + 1, math.floor(v / 262144) % 64 + 1)
        out[#out + 1] = B64:sub(math.floor(v / 4096) % 64 + 1, math.floor(v / 4096) % 64 + 1)
        if rem >= 2 then
            out[#out + 1] = B64:sub(math.floor(v / 64) % 64 + 1, math.floor(v / 64) % 64 + 1)
        else
            out[#out + 1] = "="
        end
        if rem >= 3 then
            out[#out + 1] = B64:sub(v % 64 + 1, v % 64 + 1)
        else
            out[#out + 1] = "="
        end
        i = i + 3
    end
    return table.concat(out)
end

local function humanSize(n)
    n = tonumber(n) or 0
    if n < 1024 then return n .. " B" end
    if n < 1024 * 1024 then return string.format("%.1f KB", n / 1024) end
    return string.format("%.2f MB", n / 1048576)
end

local function clip(s, maxw)
    s = tostring(s or "")
    if maxw <= 0 then return "" end
    if #s <= maxw then return s end
    if maxw <= 3 then return s:sub(1, maxw) end
    return s:sub(1, maxw - 3) .. "..."
end

local function padRight(s, w)
    s = tostring(s or "")
    if #s >= w then return s:sub(1, w) end
    return s .. string.rep(" ", w - #s)
end

local function safeSize(path)
    local ok, v = pcall(fs.getSize, path)
    if ok and tonumber(v) then return tonumber(v) end
    return 0
end

local function jsonDecode(raw)
    if type(raw) ~= "string" or raw == "" then return nil end
    local ok, data = pcall(textutils.unserializeJSON, raw)
    if ok and type(data) == "table" then return data end
    return nil
end

local function sortNames(list)
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
end

-- ============================================================
-- Terminal / monitor
-- ============================================================
local COLOR   = true
local W, H    = 80, 25
local MonName = nil

local function C_(c)
    if COLOR then return c end
    return colors.white
end
local function B_(c)
    if COLOR then return c end
    return colors.black
end

local function setupScreen()
    if Cfg.useMonitor then
        local mon, name = peripheral.find("monitor")
        if mon then
            MonName = name
            pcall(function() mon.setTextScale(0.5) end)
            term.redirect(mon)
        end
    end
    if term.isColour then COLOR = term.isColour() end
    W, H = term.getSize()
end

local function at(x, y, text, fg, bg)
    if y < 1 or y > H or x > W then return end
    if x < 1 then x = 1 end
    term.setBackgroundColor(B_(bg or colors.black))
    term.setTextColor(C_(fg or colors.white))
    term.setCursorPos(x, y)
    write(clip(text, W - x + 1))
end

local function rule(y, ch)
    at(1, y, string.rep(ch or "-", W), C_(colors.gray), colors.black)
end

local function clearAll()
    term.setBackgroundColor(B_(colors.black))
    term.clear()
    term.setCursorPos(1, 1)
end

-- ============================================================
-- HTTP
-- ============================================================
local function httpReady()
    return http ~= nil and type(http.request) == "function"
end

-- Returns: code (number|nil), body (string|nil), err (string|nil)
local function httpRequest(method, url, headers, body, timeoutSec)
    if not httpReady() then return nil, nil, "HTTP API is not enabled" end
    local ok, rerr = pcall(function()
        http.request({ url = url, method = method, headers = headers, body = body })
    end)
    if not ok then return nil, nil, "request failed: " .. tostring(rerr) end

    local tm = os.startTimer(timeoutSec or 30)
    while true do
        local ev, a, b, c = os.pullEvent()
        if ev == "http_success" and a == url then
            local code = 200
            if b and b.getResponseCode then
                local okc, v = pcall(function() return b.getResponseCode() end)
                if okc and tonumber(v) then code = tonumber(v) end
            end
            local data = nil
            if b then
                local okr, v = pcall(function() return b.readAll() end)
                if okr then data = v end
                pcall(function() b.close() end)
            end
            os.cancelTimer(tm)
            return code, data
        elseif ev == "http_failure" and a == url then
            os.cancelTimer(tm)
            local msg  = (type(b) == "string") and b or "request failed"
            local code = nil
            if type(c) == "table" and c.getResponseCode then
                local okc, v = pcall(function() return c.getResponseCode() end)
                if okc and tonumber(v) then code = tonumber(v) end
                pcall(function() c.close() end)
            end
            return code, nil, msg
        elseif ev == "timer" and a == tm then
            return nil, nil, "timeout"
        end
    end
end

-- ============================================================
-- GitHub
-- ============================================================
local function ghOwnerRepo()
    local owner, repo = trim(Cfg.repo):match("^([^/]+)/([^/]+)$")
    if not owner then return nil, nil end
    return owner, repo
end

local function apiBase()
    local owner, repo = ghOwnerRepo()
    if not owner then return nil end
    return "https://api.github.com/repos/" .. owner .. "/" .. repo
end

local function urlEnc(s)
    s = tostring(s or "")
    return (s:gsub("[^%w%-%._~/]", function(ch)
        return string.format("%%%02X", string.byte(ch))
    end))
end

local function cleanRemote(path)
    path = tostring(path or ""):gsub("\\", "/")
    path = path:gsub("//+", "/")
    path = path:gsub("^/+", "")
    return path
end

local function ghHeaders()
    return {
        ["Authorization"] = "token " .. trim(Cfg.token),
        ["Accept"]        = "application/vnd.github.v3+json",
        ["User-Agent"]    = "CC-Git-Uploader",
        ["Content-Type"]  = "application/json",
    }
end

local function refQuery()
    if Cfg.branch and Cfg.branch ~= "" then
        return "?ref=" .. urlEnc(Cfg.branch)
    end
    return ""
end

local function ghError(code, body, err)
    local msg = nil
    local obj = jsonDecode(body)
    if type(obj) == "table" and type(obj.message) == "string" then msg = obj.message end
    if msg then return "HTTP " .. tostring(code) .. " - " .. msg end
    if code then return "HTTP " .. tostring(code) end
    return err or "request failed"
end

local function ghGetSha(remotePath)
    local base = apiBase()
    if not base then return nil, "Repo not set (use owner/repo)" end
    local url = base .. "/contents/" .. urlEnc(remotePath) .. refQuery()
    local code, body, err = httpRequest("GET", url, ghHeaders(), nil, 25)
    if code == 200 then
        local obj = jsonDecode(body)
        if type(obj) == "table" and type(obj.sha) == "string" then return obj.sha end
        return nil, "could not read sha"
    end
    if code == 404 then return nil end
    return nil, ghError(code, body, err)
end

-- Contents API upload (files <= 1 MB)
local function uploadContents(remotePath, data, message)
    local base = apiBase()
    if not base then return false, "Repo not set (use owner/repo)" end
    local url = base .. "/contents/" .. urlEnc(remotePath)

    local sha, serr = ghGetSha(remotePath)
    if serr then return false, "check existing: " .. serr end

    local payload = { message = message, content = b64enc(data) }
    if Cfg.branch ~= "" then payload.branch = Cfg.branch end
    if sha then payload.sha = sha end

    local code, body, err = httpRequest("PUT", url, ghHeaders(), textutils.serializeJSON(payload), 60)
    if code == 200 or code == 201 then
        local action = sha and "updated" or "created"
        local obj = jsonDecode(body)
        local link = nil
        if type(obj) == "table" then
            if type(obj.content) == "table" and obj.content.html_url then link = obj.content.html_url
            elseif type(obj.commit) == "table" and obj.commit.html_url then link = obj.commit.html_url end
        end
        return true, action, link
    end

    -- sha went stale (someone else pushed) -> refresh once and retry
    if code == 409 or code == 422 then
        local sha2 = ghGetSha(remotePath)
        if sha2 and sha2 ~= sha then
            payload.sha = sha2
            local c2, b2, e2 = httpRequest("PUT", url, ghHeaders(), textutils.serializeJSON(payload), 60)
            if c2 == 200 or c2 == 201 then return true, "updated (retry)" end
            return false, ghError(c2, b2, e2)
        end
        return false, ghError(code, body, err)
    end
    return false, ghError(code, body, err)
end

local function resolveBranch()
    if Cfg.branch ~= "" then return Cfg.branch end
    local base = apiBase()
    if not base then return nil, "Repo not set (use owner/repo)" end
    local code, body, err = httpRequest("GET", base, ghHeaders(), nil, 25)
    if code ~= 200 then return nil, ghError(code, body, err) end
    local obj = jsonDecode(body)
    if type(obj) == "table" and type(obj.default_branch) == "string" then
        return obj.default_branch
    end
    return nil, "could not resolve the default branch"
end

-- Git Data API upload (any size): blob -> tree -> commit -> ref
local function uploadGitData(remotePath, data, message)
    local base = apiBase()
    if not base then return false, "Repo not set (use owner/repo)" end

    local branch, berr = resolveBranch()
    if not branch then return false, berr end

    local code, body, err = httpRequest("GET", base .. "/git/ref/heads/" .. urlEnc(branch), ghHeaders(), nil, 25)
    if code ~= 200 then return false, "read branch: " .. ghError(code, body, err) end
    local obj  = jsonDecode(body)
    local head = (type(obj) == "table" and type(obj.object) == "table") and obj.object.sha or nil
    if not head then return false, "could not read the branch head" end

    code, body, err = httpRequest("GET", base .. "/git/commits/" .. head, ghHeaders(), nil, 25)
    if code ~= 200 then return false, "read commit: " .. ghError(code, body, err) end
    obj = jsonDecode(body)
    local baseTree = (type(obj) == "table" and type(obj.tree) == "table") and obj.tree.sha or nil
    if not baseTree then return false, "could not read the base tree" end

    local blobReq = { content = b64enc(data), encoding = "base64" }
    code, body, err = httpRequest("POST", base .. "/git/blobs", ghHeaders(), textutils.serializeJSON(blobReq), 120)
    if code ~= 200 and code ~= 201 then return false, "create blob: " .. ghError(code, body, err) end
    obj = jsonDecode(body)
    local blobSha = (type(obj) == "table") and obj.sha or nil
    if not blobSha then return false, "could not read the blob sha" end

    local treeReq = {
        base_tree = baseTree,
        tree = { { path = remotePath, mode = "100644", type = "blob", sha = blobSha } },
    }
    code, body, err = httpRequest("POST", base .. "/git/trees", ghHeaders(), textutils.serializeJSON(treeReq), 60)
    if code ~= 200 and code ~= 201 then return false, "create tree: " .. ghError(code, body, err) end
    obj = jsonDecode(body)
    local newTree = (type(obj) == "table") and obj.sha or nil
    if not newTree then return false, "could not read the tree sha" end

    local commitReq = { message = message, tree = newTree, parents = { head } }
    code, body, err = httpRequest("POST", base .. "/git/commits", ghHeaders(), textutils.serializeJSON(commitReq), 60)
    if code ~= 200 and code ~= 201 then return false, "create commit: " .. ghError(code, body, err) end
    obj = jsonDecode(body)
    local newCommit = (type(obj) == "table") and obj.sha or nil
    if not newCommit then return false, "could not read the commit sha" end

    local refReq = { sha = newCommit, force = false }
    code, body, err = httpRequest("PATCH", base .. "/git/refs/heads/" .. urlEnc(branch), ghHeaders(), textutils.serializeJSON(refReq), 40)
    if code ~= 200 and code ~= 201 then return false, "update branch: " .. ghError(code, body, err) end

    local link = "https://github.com/" .. Cfg.repo .. "/commit/" .. newCommit
    return true, "committed (git data api)", link
end

local function readLocalFile(path)
    local f = fs.open(path, "rb")
    if not f then f = fs.open(path, "r") end
    if not f then return nil, "cannot open file" end
    local data = f.readAll()
    f:close()
    if type(data) ~= "string" then return nil, "cannot read file" end
    return data
end

local function remotePathFor(localPath)
    local name = fs.getName(localPath)
    if Cfg.keepStructure then
        local rel = cleanRemote(localPath)
        if Cfg.prefix ~= "" then
            return cleanRemote(cleanRemote(Cfg.prefix) .. "/" .. rel)
        end
        return rel
    end
    if Cfg.prefix ~= "" then
        return cleanRemote(cleanRemote(Cfg.prefix) .. "/" .. name)
    end
    return cleanRemote(name)
end

local function commitMessageFor(localPath)
    local label = os.getComputerLabel() or ("CC" .. os.getComputerID())
    return "Upload " .. fs.getName(localPath) .. " from " .. label
end

-- Upload one file. Returns ok, note, link
local function uploadFile(localPath, remotePath)
    remotePath = cleanRemote(remotePath or remotePathFor(localPath))
    if remotePath == "" then return false, "remote path is empty" end
    if not fs.exists(localPath) or fs.isDir(localPath) then
        return false, "not a file: " .. localPath
    end

    local data, rerr = readLocalFile(localPath)
    if not data then return false, rerr end

    local msg = commitMessageFor(localPath)
    if #data > 1048576 then
        if not Cfg.gitDataApi then
            return false, "file is " .. humanSize(#data) .. " - over the 1 MB Contents API limit"
        end
        return uploadGitData(remotePath, data, msg)
    end
    return uploadContents(remotePath, data, msg)
end

local function ghListRemote(dirPath)
    local base = apiBase()
    if not base then return nil, "Repo not set (use owner/repo)" end
    dirPath = cleanRemote(dirPath)
    local url = base .. "/contents/"
    if dirPath ~= "" then url = url .. urlEnc(dirPath) end
    url = url .. refQuery()

    local code, body, err = httpRequest("GET", url, ghHeaders(), nil, 30)
    if code ~= 200 then return nil, ghError(code, body, err) end
    local arr = jsonDecode(body)
    if type(arr) ~= "table" then return nil, "unexpected response" end
    local out = {}
    for _, f in ipairs(arr) do
        if type(f) == "table" and f.name then
            out[#out + 1] = { name = f.name, kind = f.type or "file", size = f.size or 0 }
        end
    end
    sortNames(out)
    return out
end

-- ============================================================
-- UI state
-- ============================================================
local State = {
    screen    = "browse",
    dir       = "/",
    entries   = {},
    cursor    = 1,
    scroll    = 1,
    marked    = {},
    showHidden= false,
    status    = "",
    statusFg  = colors.lightGray,
    running   = true,
    targets   = {},
    remoteDir = "",
    remoteList= {},
    remoteCur = 1,
    remoteScr = 1,
}

local function setStatus(text, fg)
    State.status   = text or ""
    State.statusFg = fg or colors.lightGray
end

local function listTop()    return 5 end
local function listBottom() return math.max(6, H - 4) end
local function rowsPerPage() return math.max(1, listBottom() - listTop() + 1) end

local function clampCursor()
    local rpp = rowsPerPage()
    if State.cursor < 1 then State.cursor = 1 end
    if State.cursor > #State.entries then State.cursor = #State.entries end
    if State.cursor < 1 then State.cursor = 1 end
    if State.cursor < State.scroll then State.scroll = State.cursor end
    if State.cursor > State.scroll + rpp - 1 then State.scroll = State.cursor - rpp + 1 end
    local maxScroll = math.max(1, #State.entries - rpp + 1)
    if State.scroll > maxScroll then State.scroll = maxScroll end
    if State.scroll < 1 then State.scroll = 1 end
end

local function refreshDir()
    local ok, list = pcall(fs.list, State.dir)
    if not ok or type(list) ~= "table" then
        State.entries = {}
        State.cursor, State.scroll = 1, 1
        setStatus("Cannot list " .. State.dir, colors.red)
        return
    end
    local dirs, files = {}, {}
    for _, name in ipairs(list) do
        local hidden = (name:sub(1, 1) == ".")
        if State.showHidden or not hidden then
            local full = fs.combine(State.dir, name)
            if fs.isDir(full) then
                dirs[#dirs + 1] = { name = name, path = full, dir = true, size = 0 }
            else
                local size = 0
                local ok, v = pcall(fs.getSize, full)
                if ok and tonumber(v) then size = tonumber(v) end
                files[#files + 1] = { name = name, path = full, dir = false, size = size }
            end
        end
    end
    sortNames(dirs)
    sortNames(files)

    local entries = {}
    local parent = nil
    if State.dir ~= "/" and State.dir ~= "" then
        parent = fs.getDir(State.dir)
        if parent == State.dir then parent = nil end
    end
    if parent then
        entries[#entries + 1] = { name = "..", path = parent, dir = true, parent = true, size = 0 }
    end
    for _, e in ipairs(dirs)  do entries[#entries + 1] = e end
    for _, e in ipairs(files) do entries[#entries + 1] = e end

    State.entries = entries
    if State.cursor > #entries then State.cursor = #entries end
    clampCursor()
end

local function goToDir(path)
    if not fs.isDir(path) then return end
    State.dir    = path
    State.cursor = 1
    State.scroll = 1
    refreshDir()
    setStatus("Folder: " .. path)
end

local function markedCount()
    local n = 0
    for _ in pairs(State.marked) do n = n + 1 end
    return n
end

local function collectTargets()
    local out = {}
    for _, e in ipairs(State.entries) do
        if (not e.dir) and State.marked[e.path] then out[#out + 1] = e.path end
    end
    table.sort(out)
    if #out == 0 then
        local cur = State.entries[State.cursor]
        if cur and not cur.dir and not cur.parent then out[1] = cur.path end
    end
    return out
end

-- ============================================================
-- Screens
-- ============================================================
local function toast(text, fg, holdSec)
    setStatus(text, fg)
    clearAll()
    at(2, math.floor(H / 2) - 1, text, C_(fg or colors.white), colors.black)
    sleep(holdSec or 1.5)
end

local function drawBusy(title, detail)
    clearAll()
    local cx = 2
    at(cx, math.floor(H / 2) - 1, title or "Working...", C_(colors.yellow), colors.black)
    if detail then
        at(cx, math.floor(H / 2),     clip(detail, W - cx - 1), C_(colors.white), colors.black)
    end
    at(cx, math.floor(H / 2) + 2, "Please wait, do not touch the monitor.", C_(colors.gray), colors.black)
end

local function drawBrowser()
    local zones = {}
    clearAll()

    local title = " GIT UPLOADER v" .. VERSION .. " "
    at(1, 1, padRight(title, W), C_(colors.black), B_(colors.lime))

    local repoShown = (Cfg.repo ~= "" and Cfg.repo or "<repo not set>")
    local brShown   = (Cfg.branch ~= "" and Cfg.branch or "default")
    local tokShown  = (Cfg.token ~= "" and ("token " .. Cfg.token:sub(1, 4) .. "***") or "no token")
    at(2, 2, clip(repoShown .. " | " .. brShown .. " | " .. tokShown, W - 2),
        C_((Cfg.repo ~= "" and Cfg.token ~= "") and colors.lightGray or colors.red), colors.black)
    rule(3, "=")

    local cnt = tostring(#State.entries)
    local dirTxt = clip(State.dir, math.max(1, W - 26))
    at(1, 4, " " .. dirTxt, C_(colors.cyan), colors.black)
    local right = cnt .. " item(s)  marked: " .. markedCount()
    at(math.max(1, W - #right), 4, right, C_(colors.gray), colors.black)

    local top, bot = listTop(), listBottom()
    local rpp = rowsPerPage()
    for row = 0, rpp - 1 do
        local idx = State.scroll + row
        local y   = top + row
        local e   = State.entries[idx]
        if e then
            local selected = (idx == State.cursor)
            local bg = selected and B_(colors.gray) or colors.black
            local fg = colors.white
            if e.dir then fg = colors.yellow end

            local mark = State.marked[e.path] and "*" or " "
            local tag  = e.parent and "[^]" or (e.dir and "[D]" or "   ")
            local sz   = e.dir and "" or humanSize(e.size)
            local nameW = math.max(1, W - 8 - #sz)
            local line = (selected and ">" or " ") .. mark .. " " .. tag .. " " .. padRight(clip(e.name, nameW), nameW) .. sz
            at(1, y, padRight(line, W), C_(fg), bg)

            zones[#zones + 1] = { x1 = 1, x2 = W, y = y, action = "row", index = idx }
        else
            at(1, y, string.rep(" ", W), C_(colors.white), colors.black)
        end
    end

    rule(H - 3, "-")
    at(1, H, "Up/Down move  Enter open  Space mark  U upload  S settings  B repo  R refresh  H hidden  Q quit",
        C_(colors.gray), colors.black)

    local btns = {
        { "PARENT",  "parent"  },
        { "MARK",    "mark"    },
        { "UPLOAD",  "upload"  },
        { "SETTINGS","settings"},
        { "REPO",    "remote"  },
    }
    -- [ QUIT ] is pinned to the right edge so it stays reachable on narrow screens
    local quitLabel = "[ QUIT ]"
    local limit = W - #quitLabel - 1
    local x = 1
    for _, b in ipairs(btns) do
        local label = "[ " .. b[1] .. " ]"
        if x + #label - 1 > limit then break end
        at(x, H - 2, label, C_(colors.black), B_(colors.lightGray))
        zones[#zones + 1] = { x1 = x, x2 = x + #label - 1, y = H - 2, action = b[2] }
        x = x + #label + 1
    end
    local qx = math.max(x, W - #quitLabel + 1)
    at(qx, H - 2, quitLabel, C_(colors.black), B_(colors.red))
    zones[#zones + 1] = { x1 = qx, x2 = qx + #quitLabel - 1, y = H - 2, action = "quit" }

    if State.status ~= "" then
        at(1, H - 1, clip(State.status, W), C_(State.statusFg), colors.black)
    end
    return zones
end

local function openFolderAtCursor()
    local e = State.entries[State.cursor]
    if not e then return end
    if e.dir then
        goToDir(e.path)
    else
        State.targets = { e.path }
        State.screen  = "confirm"
    end
end

local function screenBrowse()
    State.screen = "browse"
    refreshDir()
    while State.screen == "browse" do
        local zones = drawBrowser()
        local ev, p1, p2, p3 = os.pullEvent()

        if ev == "key" then
            local k = p1
            if k == keys.down then
                State.cursor = State.cursor + 1; clampCursor()
            elseif k == keys.up then
                State.cursor = State.cursor - 1; clampCursor()
            elseif k == keys.pageDown then
                State.cursor = State.cursor + rowsPerPage(); clampCursor()
            elseif k == keys.pageUp then
                State.cursor = State.cursor - rowsPerPage(); clampCursor()
            elseif k == keys.enter or k == keys.numPadEnter then
                openFolderAtCursor()
            elseif k == keys.backspace or k == keys.left then
                if State.dir ~= "/" then goToDir(fs.getDir(State.dir)) end
            elseif k == keys.space then
                local e = State.entries[State.cursor]
                if e and not e.dir then
                    if State.marked[e.path] then State.marked[e.path] = nil
                    else State.marked[e.path] = true end
                    setStatus("Marked " .. markedCount() .. " file(s)")
                end
            elseif k == keys.u then
                State.targets = collectTargets()
                if #State.targets == 0 then
                    setStatus("Nothing to upload (mark a file or move onto one)", colors.orange)
                else
                    State.screen = "confirm"
                end
            elseif k == keys.s then
                State.screen = "settings"
            elseif k == keys.b then
                State.remoteDir  = cleanRemote(Cfg.prefix)
                State.remoteList = {}
                State.remoteCur  = 1
                State.remoteScr  = 1
                State.screen     = "remote"
            elseif k == keys.r then
                refreshDir()
                setStatus("Refreshed")
            elseif k == keys.h then
                State.showHidden = not State.showHidden
                refreshDir()
                setStatus("Hidden files: " .. (State.showHidden and "shown" or "hidden"))
            elseif k == keys.q then
                State.running = false
                return
            end
        elseif ev == "monitor_touch" and (not MonName or p1 == MonName) then
            for _, z in ipairs(zones) do
                if p2 >= z.x1 and p2 <= z.x2 and p3 == z.y then
                    if z.action == "row" then
                        if State.cursor == z.index then
                            openFolderAtCursor()
                        else
                            State.cursor = z.index
                            clampCursor()
                        end
                    elseif z.action == "parent" then
                        if State.dir ~= "/" then goToDir(fs.getDir(State.dir)) end
                    elseif z.action == "mark" then
                        local e = State.entries[State.cursor]
                        if e and not e.dir then
                            State.marked[e.path] = (not State.marked[e.path]) or nil
                            setStatus("Marked " .. markedCount() .. " file(s)")
                        end
                    elseif z.action == "upload" then
                        State.targets = collectTargets()
                        if #State.targets == 0 then
                            setStatus("Nothing to upload (mark a file or move onto one)", colors.orange)
                        else
                            State.screen = "confirm"
                        end
                    elseif z.action == "settings" then
                        State.screen = "settings"
                    elseif z.action == "remote" then
                        State.remoteDir  = cleanRemote(Cfg.prefix)
                        State.remoteList = {}
                        State.remoteCur  = 1
                        State.remoteScr  = 1
                        State.screen     = "remote"
                    elseif z.action == "quit" then
                        State.running = false
                        return
                    end
                    break
                end
            end
        end
    end
end

-- ---------- confirm / upload ----------
local function drawConfirm()
    local zones = {}
    clearAll()
    at(1, 1, padRight(" CONFIRM UPLOAD ", W), C_(colors.black), B_(colors.yellow))
    rule(2, "=")

    local repoShown = (Cfg.repo ~= "" and Cfg.repo or "<not set>")
    at(2, 3, clip("repo:   " .. repoShown .. "  @ " .. (Cfg.branch ~= "" and Cfg.branch or "default"), W - 2),
        C_(colors.lightGray), colors.black)
    at(2, 4, clip("folder: " .. (Cfg.prefix ~= "" and cleanRemote(Cfg.prefix) or "(repo root)"), W - 2),
        C_(colors.lightGray), colors.black)
    at(2, 5, clip("layout: " .. (Cfg.keepStructure and "mirror local tree" or "flat (files go in the folder above)"), W - 2),
        C_(colors.gray), colors.black)
    rule(6, "-")

    local totalBytes = 0
    for _, p in ipairs(State.targets) do
        totalBytes = totalBytes + safeSize(p)
    end

    local top = 7
    local maxRows = math.max(1, math.floor((H - top - 3) / 2))
    local shown = 0
    for _, p in ipairs(State.targets) do
        if shown >= maxRows then break end
        local y = top + shown
        at(2, y, clip("> " .. p, W - 2), C_(colors.white), colors.black)
        at(3, y + 1, clip("-> " .. remotePathFor(p) .. "   (" .. humanSize(safeSize(p)) .. ")", W - 3),
            C_(colors.cyan), colors.black)
        shown = shown + 1
    end
    local rest = #State.targets - shown
    if rest > 0 then
        at(2, top + shown * 2, "   ... and " .. rest .. " more", C_(colors.gray), colors.black)
    end

    rule(H - 3, "-")
    at(1, H, "Enter = upload   Backspace / Esc = cancel", C_(colors.gray), colors.black)

    local summary = #State.targets .. " file(s), " .. humanSize(totalBytes)
    at(1, H - 1, summary, C_(colors.lightGray), colors.black)

    local okBig = (totalBytes > 1048576) and Cfg.gitDataApi
    local upLabel = okBig and "[ UPLOAD (git data api) ]" or "[ UPLOAD ]"
    at(1, H - 2, upLabel, C_(colors.black), B_(colors.lime))
    zones[#zones + 1] = { x1 = 1, x2 = #upLabel, y = H - 2, action = "go" }
    local cancelLabel = "[ CANCEL ]"
    local cx = #upLabel + 2
    at(cx, H - 2, cancelLabel, C_(colors.white), B_(colors.red))
    zones[#zones + 1] = { x1 = cx, x2 = cx + #cancelLabel - 1, y = H - 2, action = "cancel" }
    return zones
end

local function runUploads()
    local list = State.targets
    for i, p in ipairs(list) do
        drawBusy("Uploading " .. i .. "/" .. #list, p)
        local remote = remotePathFor(p)
        local ok, note, link = uploadFile(p, remote)
        if ok then
            State.marked[p] = nil
        else
            setStatus(clip("FAILED " .. fs.getName(p) .. ": " .. tostring(note), W), colors.red)
            clearAll()
            at(3, math.floor(H / 2) - 1, "Upload failed", C_(colors.red), colors.black)
            at(3, math.floor(H / 2),     clip(fs.getName(p), W - 4), C_(colors.white), colors.black)
            at(3, math.floor(H / 2) + 1, clip(tostring(note), W - 4), C_(colors.orange), colors.black)
            rule(math.floor(H / 2) + 2, "-")
            at(3, math.floor(H / 2) + 3, "Press any key / tap to continue", C_(colors.gray), colors.black)
            os.pullEvent()
            return
        end
    end
    setStatus("Done: uploaded " .. #list .. " file(s)", colors.lime)
end

local function screenConfirm()
    while State.screen == "confirm" do
        local zones = drawConfirm()
        local ev, p1, p2, p3 = os.pullEvent()
        local go = false
        if ev == "key" then
            if p1 == keys.enter or p1 == keys.numPadEnter then go = true
            elseif p1 == keys.backspace or p1 == keys.escape then State.screen = "browse"; return end
        elseif ev == "monitor_touch" and (not MonName or p1 == MonName) then
            for _, z in ipairs(zones) do
                if p2 >= z.x1 and p2 <= z.x2 and p3 == z.y then
                    if z.action == "go" then go = true
                    elseif z.action == "cancel" then State.screen = "browse"; return end
                    break
                end
            end
        end
        if go then
            if Cfg.repo == "" or Cfg.token == "" then
                toast("Set the repo and the token first (press S)", colors.orange, 2)
                State.screen = "settings"
                return
            end
            runUploads()
            State.screen = "browse"
            return
        end
    end
end

-- ---------- text input ----------
local function drawInput(label, text)
    local zones = {}
    local bw = math.min(W - 2, math.max(28, math.floor(W * 0.9)))
    local bh = 7
    local bx = math.max(1, math.floor((W - bw) / 2) + 1)
    local by = math.max(1, math.floor((H - bh) / 2) + 1)

    for y = by, by + bh - 1 do
        at(bx, y, string.rep(" ", bw), C_(colors.white), B_(colors.gray))
    end
    at(bx + 2, by, clip(label, bw - 4), C_(colors.yellow), B_(colors.gray))
    at(bx + 2, by + 2, clip("[" .. text .. "_]", bw - 4), C_(colors.white), B_(colors.black))
    at(bx + 2, by + 4, clip("Enter = save   Esc = cancel   (type or paste)", bw - 4), C_(colors.lightGray), B_(colors.gray))

    local saveL = "[ SAVE ]"
    local canL  = "[ CANCEL ]"
    at(bx + 2, by + bh - 1, saveL, C_(colors.black), B_(colors.lime))
    zones[#zones + 1] = { x1 = bx + 2, x2 = bx + 2 + #saveL - 1, y = by + bh - 1, action = "save" }
    at(bx + 4 + #saveL, by + bh - 1, canL, C_(colors.white), B_(colors.red))
    zones[#zones + 1] = { x1 = bx + 4 + #saveL, x2 = bx + 4 + #saveL + #canL - 1, y = by + bh - 1, action = "cancel" }
    return zones
end

local function inputField(label, current)
    local text = current or ""
    while true do
        local zones = drawInput(label, text)
        local ev, p1, p2, p3 = os.pullEvent()
        if ev == "key" then
            if p1 == keys.enter or p1 == keys.numPadEnter then return text end
            if p1 == keys.escape then return nil end
            if p1 == keys.backspace then text = text:sub(1, #text - 1) end
        elseif ev == "char" then
            if #p1 == 1 and p1:byte() >= 32 then text = text .. p1 end
        elseif ev == "paste" then
            if type(p1) == "string" then text = text .. p1:gsub("[\r\n\t]", "") end
        elseif ev == "monitor_touch" and (not MonName or p1 == MonName) then
            for _, z in ipairs(zones) do
                if p2 >= z.x1 and p2 <= z.x2 and p3 == z.y then
                    if z.action == "save" then return text end
                    if z.action == "cancel" then return nil end
                    break
                end
            end
        end
    end
end

-- ---------- settings ----------
local function testConnection()
    if Cfg.repo == "" then return false, "Repo is not set" end
    if Cfg.token == "" then return false, "Token is not set" end
    local base = apiBase()
    if not base then return false, "Repo must look like owner/repo" end
    local code, body, err = httpRequest("GET", base, ghHeaders(), nil, 25)
    if code ~= 200 then return false, ghError(code, body, err) end
    local obj = jsonDecode(body)
    if type(obj) ~= "table" then return false, "unexpected response" end
    local perm = "unknown"
    if type(obj.permissions) == "table" then
        if obj.permissions.push then perm = "write access OK"
        else perm = "READ ONLY - token cannot upload" end
    end
    local branch = type(obj.default_branch) == "string" and obj.default_branch or "?"
    return true, "OK - default branch " .. branch .. " - " .. perm
end

local function drawSettings()
    local zones = {}
    clearAll()
    at(1, 1, padRight(" SETTINGS ", W), C_(colors.black), B_(colors.lime))
    rule(2, "=")

    local rows = {
        { key = "repo",   label = "Repo", value = (Cfg.repo ~= "" and Cfg.repo or "<not set>"),
          fg = (Cfg.repo ~= "" and colors.white or colors.red) },
        { key = "token",  label = "Token",
          value = (Cfg.token ~= "" and (Cfg.token:sub(1, 4) .. string.rep("*", math.max(0, math.min(24, #Cfg.token - 4)))) or "<not set>"),
          fg = (Cfg.token ~= "" and colors.white or colors.red) },
        { key = "branch", label = "Branch",
          value = (Cfg.branch ~= "" and Cfg.branch or "<repo default>"), fg = colors.lightGray },
        { key = "prefix", label = "Remote dir",
          value = (Cfg.prefix ~= "" and cleanRemote(Cfg.prefix) or "<repo root>"), fg = colors.lightGray },
        { key = "startDir", label = "Local dir",
          value = Cfg.startDir, fg = colors.lightGray },
        { key = "monitor", label = "Monitor",
          value = (Cfg.useMonitor and "ON" or "OFF"), fg = colors.lightGray, toggle = true },
        { key = "keepStructure", label = "Mirror tree",
          value = (Cfg.keepStructure and "ON" or "OFF"), fg = colors.lightGray, toggle = true },
        { key = "gitDataApi", label = "Big files",
          value = (Cfg.gitDataApi and "ON" or "OFF"), fg = colors.lightGray, toggle = true },
    }

    local y = 4
    for _, r in ipairs(rows) do
        if y <= H - 3 then
            local btn = r.toggle and "[TOGGLE]" or "[ EDIT ]"
            local bx  = math.max(2, W - #btn - 1)
            at(2, y, clip(r.label, 11), C_(colors.gray), colors.black)
            at(14, y, clip(r.value, math.max(1, bx - 15)), C_(r.fg), colors.black)
            at(bx, y, btn, C_(colors.black), B_(colors.cyan))
            zones[#zones + 1] = { x1 = bx, x2 = bx + #btn - 1, y = y, action = "field", key = r.key }
        end
        y = y + 1
    end

    at(1, H, "This tool saves the settings into " .. CFG_FILE, C_(colors.gray), colors.black)

    local tL = "[ TEST CONNECTION ]"
    at(1, H - 2, tL, C_(colors.black), B_(colors.orange))
    zones[#zones + 1] = { x1 = 1, x2 = #tL, y = H - 2, action = "test" }
    local cL = "[ CLOSE ]"
    local cx = #tL + 2
    at(cx, H - 2, cL, C_(colors.black), B_(colors.lightGray))
    zones[#zones + 1] = { x1 = cx, x2 = cx + #cL - 1, y = H - 2, action = "close" }

    if State.status ~= "" then
        at(1, H - 1, clip(State.status, W), C_(State.statusFg), colors.black)
    end
    return zones
end

local function screenSettings()
    while State.screen == "settings" do
        local zones = drawSettings()
        local ev, p1, p2, p3 = os.pullEvent()
        local act, key = nil, nil
        if ev == "key" then
            if p1 == keys.escape or p1 == keys.q then act = "close" end
        elseif ev == "monitor_touch" and (not MonName or p1 == MonName) then
            for _, z in ipairs(zones) do
                if p2 >= z.x1 and p2 <= z.x2 and p3 == z.y then
                    act = z.action
                    key = z.key
                    break
                end
            end
        end

        if act == "close" then
            State.screen = "browse"
            return
        elseif act == "test" then
            drawBusy("Testing connection...", Cfg.repo)
            local ok, msg = testConnection()
            setStatus(msg, ok and colors.lime or colors.red)
        elseif act == "field" and key then
            if key == "monitor" then
                Cfg.useMonitor = not Cfg.useMonitor
                saveCfg()
                setStatus("Use monitor: " .. (Cfg.useMonitor and "ON" or "OFF") .. " (restart to apply)")
            elseif key == "keepStructure" then
                Cfg.keepStructure = not Cfg.keepStructure
                saveCfg()
                setStatus("Mirror local folder tree: " .. (Cfg.keepStructure and "ON" or "OFF"))
            elseif key == "gitDataApi" then
                Cfg.gitDataApi = not Cfg.gitDataApi
                saveCfg()
                setStatus("Git Data API fallback: " .. (Cfg.gitDataApi and "ON" or "OFF"))
            else
                local label = ({
                    repo = "GitHub repo (owner/repo)",
                    token = "GitHub token",
                    branch = "Branch (blank = default)",
                    prefix = "Remote folder (e.g. cc/)",
                    startDir = "Local start folder (e.g. /)",
                })[key] or key
                local val = inputField(label, Cfg[key])
                if val ~= nil then
                    Cfg[key] = trim(val)
                    if saveCfg() then
                        setStatus("Saved " .. key, colors.lime)
                    else
                        setStatus("Could not write " .. CFG_FILE, colors.red)
                    end
                end
            end
        end
    end
end

-- ---------- remote browser ----------
local function loadRemote()
    drawBusy("Loading repo contents...", cleanRemote(State.remoteDir) == "" and "(repo root)" or State.remoteDir)
    local list, err = ghListRemote(State.remoteDir)
    if not list then
        State.remoteList = {}
        setStatus("Repo listing failed: " .. tostring(err), colors.red)
        return
    end
    State.remoteList = list
    State.remoteCur  = 1
    State.remoteScr  = 1
    setStatus("Loaded " .. #list .. " item(s) from the repo", colors.lime)
end

local function drawRemote()
    local zones = {}
    clearAll()
    at(1, 1, padRight(" REPO BROWSER ", W), C_(colors.black), B_(colors.cyan))
    local head = (Cfg.repo ~= "" and Cfg.repo or "<not set>") .. "  @ " .. (Cfg.branch ~= "" and Cfg.branch or "default")
    at(2, 2, clip(head, W - 2), C_(colors.lightGray), colors.black)
    local where = cleanRemote(State.remoteDir)
    at(1, 3, clip(" /" .. where .. "   (" .. #State.remoteList .. " item(s))", W - 2), C_(colors.cyan), colors.black)
    rule(4, "-")

    local top, bot = 5, math.max(6, H - 4)
    local rpp = math.max(1, bot - top + 1)
    for row = 0, rpp - 1 do
        local idx = State.remoteScr + row
        local y   = top + row
        local e   = State.remoteList[idx]
        if e then
            local sel = (idx == State.remoteCur)
            local tag = (e.kind == "dir") and "[D]" or "   "
            local sz  = (e.kind == "dir") and "" or humanSize(e.size)
            local nameW = math.max(1, W - 8 - #sz)
            local line = (sel and ">" or " ") .. " " .. tag .. " " .. padRight(clip(e.name, nameW), nameW) .. sz
            at(1, y, padRight(line, W), C_(e.kind == "dir" and colors.yellow or colors.white),
                sel and B_(colors.gray) or colors.black)
            zones[#zones + 1] = { x1 = 1, x2 = W, y = y, action = "row", index = idx }
        else
            at(1, y, string.rep(" ", W), C_(colors.white), colors.black)
        end
    end

    rule(H - 3, "-")
    at(1, H, "Up/Down move   Enter open folder   R refresh   Backspace/Esc back",
        C_(colors.gray), colors.black)

    local rL = "[ REFRESH ]"
    at(1, H - 2, rL, C_(colors.black), B_(colors.orange))
    zones[#zones + 1] = { x1 = 1, x2 = #rL, y = H - 2, action = "refresh" }
    local bL = "[ BACK ]"
    at(#rL + 2, H - 2, bL, C_(colors.black), B_(colors.lightGray))
    zones[#zones + 1] = { x1 = #rL + 2, x2 = #rL + 2 + #bL - 1, y = H - 2, action = "back" }

    if State.status ~= "" then
        at(1, H - 1, clip(State.status, W), C_(State.statusFg), colors.black)
    end
    return zones
end

local function screenRemote()
    loadRemote()
    while State.screen == "remote" do
        local zones = drawRemote()
        local ev, p1, p2, p3 = os.pullEvent()
        local act, idx = nil, nil
        if ev == "key" then
            local rpp = math.max(1, math.max(6, H - 4) - 5 + 1)
            if p1 == keys.down then
                State.remoteCur = State.remoteCur + 1
            elseif p1 == keys.up then
                State.remoteCur = State.remoteCur - 1
            elseif p1 == keys.pageDown then
                State.remoteCur = State.remoteCur + rpp
            elseif p1 == keys.pageUp then
                State.remoteCur = State.remoteCur - rpp
            elseif p1 == keys.enter or p1 == keys.numPadEnter then
                act, idx = "open", State.remoteCur
            elseif p1 == keys.backspace or p1 == keys.escape or p1 == keys.left then
                act = "back"
            elseif p1 == keys.r then
                act = "refresh"
            end
        elseif ev == "monitor_touch" and (not MonName or p1 == MonName) then
            for _, z in ipairs(zones) do
                if p2 >= z.x1 and p2 <= z.x2 and p3 == z.y then
                    if z.action == "row" then
                        if State.remoteCur == z.index then act, idx = "open", z.index
                        else State.remoteCur = z.index end
                    else
                        act = z.action
                    end
                    break
                end
            end
        end

        local rpp = math.max(1, math.max(6, H - 4) - 5 + 1)
        if State.remoteCur < 1 then State.remoteCur = 1 end
        if State.remoteCur > #State.remoteList then State.remoteCur = #State.remoteList end
        if State.remoteCur < 1 then State.remoteCur = 1 end
        if State.remoteCur < State.remoteScr then State.remoteScr = State.remoteCur end
        if State.remoteCur > State.remoteScr + rpp - 1 then State.remoteScr = State.remoteCur - rpp + 1 end
        local maxScr = math.max(1, #State.remoteList - rpp + 1)
        if State.remoteScr > maxScr then State.remoteScr = maxScr end

        if act == "back" then
            State.screen = "browse"
            return
        elseif act == "refresh" then
            loadRemote()
        elseif act == "open" and idx then
            local e = State.remoteList[idx]
            if e and e.kind == "dir" then
                local base = cleanRemote(State.remoteDir)
                State.remoteDir = cleanRemote(base .. "/" .. e.name)
                loadRemote()
            elseif e then
                setStatus("That is a file on the repo: " .. e.name .. " (" .. humanSize(e.size) .. ")", colors.lightGray)
            end
        end
    end
end

-- ============================================================
-- CLI mode
-- ============================================================
local function cliPrint(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring(select(i, ...))
    end
    print(table.concat(parts, " "))
end

local function runCli(localPath, remotePath)
    if not httpReady() then
        cliPrint("ERROR: the HTTP API is not enabled on this computer.")
        return
    end
    if Cfg.repo == "" then
        cliPrint("ERROR: repo not set. Run 'git_upload cfg' after using the UI, or edit " .. CFG_FILE .. ".")
        return
    end
    if Cfg.token == "" then
        cliPrint("ERROR: token not set (edit `" .. CFG_FILE .. "`).")
        return
    end
    if not fs.exists(localPath) then
        cliPrint("ERROR: file not found: " .. localPath)
        return
    end

    local remote = remotePath
    if not remote or remote == "" then
        remote = remotePathFor(localPath)
    end
    cliPrint("Uploading " .. localPath .. "  ->  " .. Cfg.repo .. ":" .. cleanRemote(remote))
    local ok, note, link = uploadFile(localPath, remote)
    if ok then
        cliPrint("OK (" .. tostring(note) .. ")")
        if link then cliPrint(link) end
    else
        cliPrint("FAILED: " .. tostring(note))
    end
end

local function printCfg()
    cliPrint("config file:", CFG_FILE)
    cliPrint("  repo         =", Cfg.repo ~= "" and Cfg.repo or "<not set>")
    cliPrint("  token        =", Cfg.token ~= "" and (Cfg.token:sub(1, 4) .. "***") or "<not set>")
    cliPrint("  branch       =", Cfg.branch ~= "" and Cfg.branch or "<repo default>")
    cliPrint("  prefix       =", Cfg.prefix ~= "" and cleanRemote(Cfg.prefix) or "<repo root>")
    cliPrint("  startDir     =", Cfg.startDir)
    cliPrint("  useMonitor   =", tostring(Cfg.useMonitor))
    cliPrint("  keepStructure=", tostring(Cfg.keepStructure))
    cliPrint("  gitDataApi   =", tostring(Cfg.gitDataApi))
end

-- ============================================================
-- Entry point
-- ============================================================
local function main()
    loadCfg()

    local a1 = arg and arg[1] or nil
    local a2 = arg and arg[2] or nil

    if a1 == "cfg" or a1 == "config" then
        printCfg()
        return
    end

    State.dir = (Cfg.startDir ~= "" and Cfg.startDir or "/")
    if not fs.isDir(State.dir) then State.dir = "/" end

    if a1 then
        runCli(a1, a2)
        return
    end

    setupScreen()
    if W < 26 or H < 12 then
        term.restore()
        print("Screen too small (" .. W .. "x" .. H .. "). Need at least 26x12.")
        return
    end

    setStatus("Ready. Set the repo/token with S if needed.")
    while State.running do
        if State.screen == "browse" then
            screenBrowse()
        elseif State.screen == "confirm" then
            screenConfirm()
        elseif State.screen == "settings" then
            screenSettings()
        elseif State.screen == "remote" then
            screenRemote()
        else
            State.screen = "browse"
        end
    end

    clearAll()
    term.restore()
    print("Git uploader closed.")
end

main()
