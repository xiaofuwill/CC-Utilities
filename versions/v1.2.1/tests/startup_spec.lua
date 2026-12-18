-- Startup.lua checks, run with a mocked fs/shell/sleep.
local realPrint = print
local passed, failed = 0, 0
local function check(ok, name, detail)
  if ok then
    passed = passed + 1
    realPrint("  PASS  " .. name)
  else
    failed = failed + 1
    realPrint("  FAIL  " .. name .. (detail and ("  [" .. tostring(detail) .. "]") or ""))
  end
end

local S = assert(loadfile(STARTUP_FILE))()

local out, calls, slept
local function scenario(opts)
  opts = opts or {}
  out, calls, slept = {}, {}, {}
  _G.fs = { exists = function(p) return (opts.exists or {})[p] == true end }
  _G.shell = {
    run = function(...)
      calls[#calls + 1] = { ... }
      if opts.runError then error(opts.runError) end
      return opts.runResult ~= false
    end,
  }
  _G.sleep = function(n)
    slept[#slept + 1] = n
    if opts.sleepError then error(opts.sleepError) end
  end
  _G.print = function(...)
    local t = { ... }
    for i = 1, #t do t[i] = tostring(t[i]) end
    out[#out + 1] = table.concat(t, " ")
  end
end

local function text()
  return table.concat(out, "\n")
end

-- 0. defaults
scenario({})
check(S.MODE == "watch", "default mode is watch", S.MODE)
check(S.RESTART_DELAY == 10, "restart delay is 10s", S.RESTART_DELAY)

-- 1. sort program missing
scenario({ exists = {} })
local ok = pcall(S.main)
check(ok, "missing sort: does not crash")
check(#calls == 0, "missing sort: starts nothing", #calls)
check(text():find("'sort' was not found", 1, true) ~= nil, "missing sort: says so")
check(text():find("edit sort", 1, true) ~= nil, "missing sort: gives instructions")

-- 2. config missing: first boot must be set up by hand
scenario({ exists = { sort = true } })
ok = pcall(S.main)
check(ok, "missing config: does not crash")
check(#calls == 0, "missing config: starts nothing", #calls)
check(text():find("sort_config.lua was not found", 1, true) ~= nil, "missing config: says so")
check(text():find("sort setup", 1, true) ~= nil, "missing config: tells to run sort setup")

-- 3. both files present, one-shot mode passes the right arguments
scenario({ exists = { sort = true, ["sort_config.lua"] = true } })
S.MODE = "group"
ok = pcall(S.main)
check(ok, "one-shot: returns normally")
check(#calls == 1, "one-shot: runs sort once", #calls)
check(calls[1] and calls[1][1] == "sort" and calls[1][2] == "group"
  and calls[1][3] == "--yes", "one-shot: sort group --yes")
check(text():find("restarting", 1, true) == nil, "one-shot: does not restart")

-- 4. watch mode: restarts after the child exits, with the configured delay
S.MODE = "watch"
scenario({ exists = { sort = true, ["sort_config.lua"] = true }, sleepError = "stop-test" })
local err
ok, err = pcall(S.main)
check(not ok and tostring(err):find("stop-test", 1, true) ~= nil,
  "watch: reached sleep", tostring(err))
check(#calls >= 1, "watch: started sort", #calls)
check(calls[1] and calls[1][1] == "sort" and calls[1][2] == "watch"
  and calls[1][3] == "--yes", "watch: sort watch --yes")
check(slept[1] == 10, "watch: waited 10s", slept[1])
check(text():find("restarting in 10 seconds", 1, true) ~= nil, "watch: says it restarts")

-- 5. the child failing is reported, not fatal
S.MODE = "group"
scenario({ exists = { sort = true, ["sort_config.lua"] = true }, runError = "boom" })
ok = pcall(S.main)
check(ok, "error: startup survives a program error")
check(text():find("autostart: error:", 1, true) ~= nil, "error: reported", text())
check(text():find("boom", 1, true) ~= nil, "error: includes the message")

_G.print = realPrint
realPrint(("RESULT: %d passed, %d failed"):format(passed, failed))
if failed > 0 then os.exit(1) end
