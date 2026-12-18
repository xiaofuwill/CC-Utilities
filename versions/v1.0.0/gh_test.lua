--[[
GitHub Recipe Access Tester v1.0.0
====================================
Test stability of accessing AEGIS recipe files from GitHub.

Features:
  - List recipe files in a GitHub repo
  - Download and parse recipe JSON
  - Benchmark: multiple downloads, measure latency
  - Query test: check if items have recipes
  - Local cache test

Usage:
  gh_test
  gh_test <owner/repo> [token]

Example:
  gh_test egor-oleg/aegis-autocraft ghp_xxxxxxxxxx
--]]

local CONFIG_FILE = "gh_test_config.json"
local CACHE_FILE = "gh_recipe_cache.json"

-- ============================================================
-- Config
-- ============================================================
local Config = {
    repo = "",
    token = "",
}

local function loadConfig()
    if not fs.exists(CONFIG_FILE) then return end
    local f = fs.open(CONFIG_FILE, "r")
    if not f then return end
    local ok, cfg = pcall(textutils.unserializeJSON, f.readAll())
    f.close()
    if ok and type(cfg) == "table" then
        Config.repo = cfg.repo or ""
        Config.token = cfg.token or ""
    end
end

local function saveConfig()
    local f = fs.open(CONFIG_FILE, "w")
    if f then
        f.write(textutils.serializeJSON(Config))
        f.close()
    end
end

-- ============================================================
-- HTTP Helpers (AEGIS-style)
-- ============================================================
local function ghHeaders()
    return {
        ["Authorization"] = Config.token ~= "" and ("token " .. Config.token) or nil,
        ["Accept"]        = "application/vnd.github.v3+json",
        ["User-Agent"]    = "RecipeTester-CC",
    }
end

local function httpGetSync(url, headers)
    local ok, handle = pcall(http.get, url, headers)
    if not ok or not handle then return nil, "request failed" end
    local d = handle.readAll()
    handle.close()
    return d
end

local function httpPutSync(url, body, headers)
    local ok = pcall(function()
        http.request({url = url, method = "PUT", body = body, headers = headers})
    end)
    if not ok then return nil, "request failed" end
    local tm = os.startTimer(20)
    while true do
        local ev, a, b = os.pullEvent()
        if ev == "http_success" and a == url then
            local d = b.readAll(); b.close(); os.cancelTimer(tm); return d
        elseif ev == "http_failure" and a == url then
            local m = (type(b) == "string") and b or "error"
            os.cancelTimer(tm); return nil, m
        elseif ev == "timer" and a == tm then
            return nil, "timeout"
        end
    end
end

-- ============================================================
-- Base64 Decode (for GitHub content)
-- ============================================================
local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function b64dec(data)
    data = data:gsub("[^A-Za-z0-9+/=]", "")
    local result = {}
    local buffer = 0
    local bits = 0
    for i = 1, #data do
        local c = data:sub(i, i)
        if c == "=" then break end
        local val = b64chars:find(c) - 1
        if val then
            buffer = bit.blshift(buffer, 6) + val
            bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                table.insert(result, string.char(bit.brshift(buffer, bits) % 256))
            end
        end
    end
    return table.concat(result)
end

-- ============================================================
-- GitHub API
-- ============================================================
local function ghParseRepo()
    return Config.repo:match("^([^/]+)/(.+)$")
end

local function ghApiUrl(path)
    local owner, repo = ghParseRepo()
    if not owner then return nil end
    return "https://api.github.com/repos/" .. owner .. "/" .. repo .. "/contents/" .. (path or "")
end

local function ghListFiles()
    local url = ghApiUrl("")
    if not url then return nil, "Invalid repo format" end
    local data, err = httpGetSync(url, ghHeaders())
    if not data then return nil, err or "HTTP error" end
    local arr = textutils.unserializeJSON(data)
    if type(arr) ~= "table" then
        -- Might be an error message
        if type(arr) == "table" and arr.message then
            return nil, "GitHub: " .. arr.message
        end
        return nil, "Invalid response"
    end
    local files = {}
    for _, f in ipairs(arr) do
        if type(f) == "table" and f.type == "file" and f.name:match("%.json$") then
            table.insert(files, {
                name = f.name,
                sha = f.sha,
                size = f.size or 0,
                download_url = f.download_url,
            })
        end
    end
    return files
end

local function ghDownloadFile(filename)
    local url = ghApiUrl(filename)
    if not url then return nil, "Invalid repo format" end
    local data, err = httpGetSync(url, ghHeaders())
    if not data then return nil, err or "Download failed" end
    local obj = textutils.unserializeJSON(data)
    if not obj then return nil, "Invalid JSON response" end
    if obj.message then return nil, "GitHub: " .. obj.message end
    if not obj.content then return nil, "No content field" end
    local decoded = b64dec(obj.content:gsub("\n", ""))
    return decoded, obj.sha
end

local function ghRateLimit()
    local url = "https://api.github.com/rate_limit"
    local data = httpGetSync(url, ghHeaders())
    if not data then return nil end
    local obj = textutils.unserializeJSON(data)
    if obj and obj.rate then
        return obj.rate
    end
    return nil
end

-- ============================================================
-- Cache
-- ============================================================
local Cache = nil

local function loadCache()
    if not fs.exists(CACHE_FILE) then Cache = {}; return end
    local f = fs.open(CACHE_FILE, "r")
    if not f then Cache = {}; return end
    local ok, data = pcall(textutils.unserializeJSON, f.readAll())
    f.close()
    Cache = (ok and type(data) == "table") and data or {}
end

local function saveCache()
    local f = fs.open(CACHE_FILE, "w")
    if f then
        f.write(textutils.serializeJSON(Cache or {}))
        f.close()
    end
end

local function getCachedRecipe(filename)
    if Cache and Cache[filename] then
        return Cache[filename].data, Cache[filename].sha
    end
    return nil
end

local function setCachedRecipe(filename, data, sha)
    if not Cache then Cache = {} end
    Cache[filename] = {
        data = data,
        sha = sha,
        cached_at = os.epoch("utc"),
    }
    saveCache()
end

-- ============================================================
-- Recipe Analysis
-- ============================================================
local function countRecipes(recipeData)
    local ok, parsed = pcall(textutils.unserializeJSON, recipeData)
    if not ok or type(parsed) ~= "table" then return 0, 0, 0, 0 end
    local itemCount = 0
    local altCount = 0
    local fluidCount = 0
    local fluidAltCount = 0
    if type(parsed.recipes) == "table" then
        for _ in pairs(parsed.recipes) do itemCount = itemCount + 1 end
    end
    if type(parsed.alt_recipes) == "table" then
        for _ in pairs(parsed.alt_recipes) do altCount = altCount + 1 end
    end
    if type(parsed.fluid_recipes) == "table" then
        for _ in pairs(parsed.fluid_recipes) do fluidCount = fluidCount + 1 end
    end
    if type(parsed.fluid_alt_recipes) == "table" then
        for _ in pairs(parsed.fluid_alt_recipes) do fluidAltCount = fluidAltCount + 1 end
    end
    return itemCount, altCount, fluidCount, fluidAltCount, parsed
end

local function hasRecipe(parsed, itemName)
    if not parsed then return false end
    if parsed.recipes and parsed.recipes[itemName] then return true, "item" end
    if parsed.alt_recipes and parsed.alt_recipes[itemName] then return true, "item(alt)" end
    if parsed.fluid_recipes and parsed.fluid_recipes[itemName] then return true, "fluid" end
    if parsed.fluid_alt_recipes and parsed.fluid_alt_recipes[itemName] then return true, "fluid(alt)" end
    return false
end

-- ============================================================
-- UI Helpers
-- ============================================================
local function printHeader()
    term.clear()
    term.setCursorPos(1, 1)
    print("=== GitHub Recipe Access Tester v1.0 ===")
    print("Repo: " .. (Config.repo ~= "" and Config.repo or "(not set)"))
    print("Token: " .. (Config.token ~= "" and "set (" .. #Config.token .. " chars)" or "(not set)"))
    print(string.rep("-", term.getSize()))
end

local function pause()
    print("")
    print("Press any key to continue...")
    os.pullEvent("key")
end

-- ============================================================
-- Test Functions
-- ============================================================

local function testConfig()
    printHeader()
    print("1. Configure repo & token")
    print("2. View current config")
    print("3. Back")
    print("")
    write("Choice: ")
    local choice = read()
    if choice == "1" then
        write("Repo (owner/repo): ")
        local repo = read()
        if repo ~= "" then Config.repo = repo end
        write("Token (blank for none): ")
        local token = read("*")
        if token ~= "" then Config.token = token end
        saveConfig()
        print("Config saved.")
        pause()
    elseif choice == "2" then
        print("")
        print("Repo: " .. Config.repo)
        print("Token: " .. (Config.token ~= "" and ("set (" .. #Config.token .. " chars)") or "not set"))
        pause()
    end
end

local function testListFiles()
    printHeader()
    if Config.repo == "" then
        print("ERROR: Repo not configured!")
        pause(); return
    end

    print("Listing files from: " .. Config.repo)
    print("")

    local tStart = os.epoch("utc")
    local files, err = ghListFiles()
    local tEnd = os.epoch("utc")
    local elapsed = (tEnd - tStart) / 1000

    if not files then
        print("FAILED: " .. tostring(err))
    else
        print(string.format("SUCCESS in %.2fs - %d JSON files found", elapsed, #files))
        print("")
        print(string.format("%-40s %8s %6s", "Filename", "Size", "SHA"))
        print(string.rep("-", term.getSize()))
        for i, f in ipairs(files) do
            if i > 15 then
                print("  ... and " .. (#files - 15) .. " more files")
                break
            end
            local name = f.name:sub(1, 38)
            local sha = (f.sha or ""):sub(1, 6)
            print(string.format("%-40s %6dB %6s", name, f.size or 0, sha))
        end
    end
    pause()
end

local function testDownload()
    printHeader()
    if Config.repo == "" then
        print("ERROR: Repo not configured!")
        pause(); return
    end

    -- List files first
    local files = ghListFiles()
    if not files or #files == 0 then
        print("No files found to download.")
        pause(); return
    end

    print("Available files:")
    for i, f in ipairs(files) do
        print(string.format("  %d. %s (%dB)", i, f.name, f.size or 0))
    end
    print("")
    write("Select file number (1-" .. #files .. "): ")
    local sel = tonumber(read())
    if not sel or sel < 1 or sel > #files then
        print("Invalid selection.")
        pause(); return
    end

    local filename = files[sel].name
    print("")
    print("Downloading: " .. filename)

    -- Check cache first
    local cached, cachedSha = getCachedRecipe(filename)
    if cached then
        print("Found in cache (SHA: " .. (cachedSha:sub(1, 7) or "?") .. ")")
    end

    local tStart = os.epoch("utc")
    local data, sha = ghDownloadFile(filename)
    local tEnd = os.epoch("utc")
    local elapsed = (tEnd - tStart) / 1000

    if not data then
        print("FAILED: " .. tostring(sha))
    else
        print(string.format("SUCCESS in %.2fs", elapsed))
        print("File size: " .. #data .. " bytes")
        print("SHA: " .. (sha:sub(1, 12) or "?"))

        -- Parse and count recipes
        local itemN, altN, fluidN, fluidAltN, parsed = countRecipes(data)
        print("")
        print("Recipe counts:")
        print(string.format("  Item recipes:     %d", itemN))
        print(string.format("  Alt recipes:      %d", altN))
        print(string.format("  Fluid recipes:    %d", fluidN))
        print(string.format("  Fluid alt:        %d", fluidAltN))

        -- Cache it
        setCachedRecipe(filename, data, sha)
        print("")
        print("Saved to local cache.")
    end
    pause()
end

local function testBenchmark()
    printHeader()
    if Config.repo == "" then
        print("ERROR: Repo not configured!")
        pause(); return
    end

    local files = ghListFiles()
    if not files or #files == 0 then
        print("No files found.")
        pause(); return
    end

    -- Pick the smallest JSON for quick testing
    table.sort(files, function(a, b) return (a.size or 0) < (b.size or 0) end)
    local filename = files[1].name

    write("Number of test runs (default 5): ")
    local runs = tonumber(read()) or 5

    print("")
    print("Benchmarking " .. runs .. " downloads of " .. filename)
    print("")

    local times = {}
    local successes = 0
    local failures = 0
    local failReasons = {}

    for i = 1, runs do
        io.write(string.format("  Run %d/%d: ", i, runs))
        local tStart = os.epoch("utc")
        local data, err = ghDownloadFile(filename)
        local tEnd = os.epoch("utc")
        local elapsed = (tEnd - tStart) / 1000

        if data then
            successes = successes + 1
            table.insert(times, elapsed)
            print(string.format("OK  %.2fs  %dB", elapsed, #data))
        else
            failures = failures + 1
            table.insert(failReasons, tostring(err))
            print(string.format("FAIL %.2fs  %s", elapsed, tostring(err)))
        end

        -- Small delay between requests to avoid rate limit
        if i < runs then sleep(0.5) end
    end

    -- Stats
    print("")
    print("=== Results ===")
    print(string.format("Success:  %d/%d (%.1f%%)", successes, runs, successes / runs * 100))
    print(string.format("Failures: %d", failures))

    if #times > 0 then
        table.sort(times)
        local sum = 0
        for _, t in ipairs(times) do sum = sum + t end
        local avg = sum / #times
        local min = times[1]
        local max = times[#times]
        local med = times[math.ceil(#times / 2)]

        print("")
        print("Latency:")
        print(string.format("  Min:    %.2fs", min))
        print(string.format("  Max:    %.2fs", max))
        print(string.format("  Avg:    %.2fs", avg))
        print(string.format("  Median: %.2fs", med))
    end

    if failures > 0 then
        print("")
        print("Failure reasons:")
        local shown = {}
        for _, reason in ipairs(failReasons) do
            if not shown[reason] then
                shown[reason] = 0
            end
            shown[reason] = shown[reason] + 1
        end
        for reason, count in pairs(shown) do
            print(string.format("  %dx: %s", count, reason))
        end
    end

    pause()
end

local function testRateLimit()
    printHeader()
    print("Checking GitHub API rate limit...")
    print("")

    local tStart = os.epoch("utc")
    local rate = ghRateLimit()
    local tEnd = os.epoch("utc")

    if not rate then
        print("FAILED: Could not get rate limit info")
    else
        print(string.format("Request time: %.2fs", (tEnd - tStart) / 1000))
        print("")
        print("Rate limit:")
        print(string.format("  Limit:     %d", rate.limit or "?"))
        print(string.format("  Remaining: %d", rate.remaining or "?"))
        print(string.format("  Used:      %d", rate.used or "?"))
        if rate.reset then
            local resetTime = os.date("%H:%M:%S", rate.reset)
            print(string.format("  Resets at: %s (epoch: %d)", resetTime, rate.reset))
        end
    end
    pause()
end

local function testQuery()
    printHeader()
    if not Cache or not next(Cache) then
        print("No cached recipes! Download a file first.")
        pause(); return
    end

    print("Cached recipe files:")
    local fileList = {}
    for name, info in pairs(Cache) do
        table.insert(fileList, name)
    end
    table.sort(fileList)
    for i, name in ipairs(fileList) do
        local info = Cache[name]
        print(string.format("  %d. %s (%dB)", i, name, #info.data))
    end
    print("")
    write("Select file to query: ")
    local sel = tonumber(read())
    if not sel or sel < 1 or sel > #fileList then
        print("Invalid selection.")
        pause(); return
    end

    local filename = fileList[sel]
    local info = Cache[filename]
    local _, _, _, _, parsed = countRecipes(info.data)
    if not parsed then
        print("Failed to parse cached data!")
        pause(); return
    end

    print("")
    print("Query mode - type item names to check for recipes")
    print("Type 'quit' to exit")
    print("")

    while true do
        write("Item: ")
        local item = read()
        if item == "quit" or item == "q" or item == "" then break end

        local tStart = os.epoch("utc")
        local found, rtype = hasRecipe(parsed, item)
        local tEnd = os.epoch("utc")

        if found then
            print("  => FOUND (" .. rtype .. ") in " .. ((tEnd - tStart) / 1000) .. "s")
        else
            -- Try fuzzy search
            local matches = {}
            if parsed.recipes then
                for name in pairs(parsed.recipes) do
                    if name:find(item:lower(), 1, true) then
                        table.insert(matches, name)
                    end
                end
            end
            if #matches > 0 then
                print("  => NOT FOUND, but " .. #matches .. " partial matches:")
                for i = 1, math.min(5, #matches) do
                    print("     " .. matches[i])
                end
            else
                print("  => NOT FOUND")
            end
        end
    end
end

local function testCache()
    printHeader()
    loadCache()
    print("Local cache file: " .. CACHE_FILE)
    print("")

    if not Cache or not next(Cache) then
        print("Cache is empty.")
        pause(); return
    end

    print("Cached files:")
    local fileList = {}
    for name, info in pairs(Cache) do
        table.insert(fileList, {name = name, info = info})
    end
    table.sort(fileList, function(a, b) return a.name < b.name end)

    for _, f in ipairs(fileList) do
        local info = f.info
        local cachedAt = info.cached_at and os.date("%Y-%m-%d %H:%M", math.floor(info.cached_at / 1000)) or "unknown"
        print(string.format("  %-35s %6dB  SHA:%s  %s",
            f.name:sub(1, 35),
            #info.data,
            (info.sha or "?"):sub(1, 7),
            cachedAt
        ))
    end

    print("")
    print("1. Clear cache")
    print("2. Back")
    write("Choice: ")
    local choice = read()
    if choice == "1" then
        if fs.exists(CACHE_FILE) then fs.delete(CACHE_FILE) end
        Cache = {}
        print("Cache cleared.")
        pause()
    end
end

-- ============================================================
-- Main Menu
-- ============================================================
local function main(...)
    -- Parse args
    local tArgs = { ... }
    if #tArgs >= 1 then Config.repo = tArgs[1] end
    if #tArgs >= 2 then Config.token = tArgs[2] end

    -- Load saved config
    loadConfig()
    loadCache()

    while true do
        printHeader()
        print("Main Menu:")
        print("  1. Configure repo & token")
        print("  2. List recipe files")
        print("  3. Download & parse recipe file")
        print("  4. Benchmark (stability test)")
        print("  5. Check rate limit")
        print("  6. Query recipes (cache)")
        print("  7. Cache management")
        print("  0. Exit")
        print("")
        write("Choice: ")
        local choice = read()

        if choice == "1" then testConfig()
        elseif choice == "2" then testListFiles()
        elseif choice == "3" then testDownload()
        elseif choice == "4" then testBenchmark()
        elseif choice == "5" then testRateLimit()
        elseif choice == "6" then testQuery()
        elseif choice == "7" then testCache()
        elseif choice == "0" or choice == "q" then break
        end
    end

    term.clear()
    term.setCursorPos(1, 1)
    print("Done.")
end

main(...)
