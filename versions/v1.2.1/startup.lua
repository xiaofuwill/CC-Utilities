--[[- SmartSorter autostart (CC:Tweaked)

  Save this file as /startup.lua in the computer that runs SmartSorter, reboot,
  and the sorter starts by itself. It only starts things; the sorting is done by
  the 'sort' program itself.

  Default behaviour: run "sort watch --yes", i.e. wait for a redstone signal and
  sort whenever the lever/button is turned on. The computer becomes a dedicated
  sorting station: switch it on, and the lever works.

  If the program stops unexpectedly, it is started again after RESTART_DELAY
  seconds, so a computer in a far-away base recovers on its own. Hold Ctrl+T to
  stop the autostart and get the normal shell back.

  Before starting anything it checks two files:
    * sort            - the SmartSorter program itself
    * sort_config.lua - the storage list / settings
  When either is missing it prints what to do and leaves the shell alone. That
  matters on the first boot: auto-creating a config would also include machines
  (furnaces, turtle sockets...) that must be excluded first.

  Want a single sort at boot instead of the redstone loop? Change MODE below to
  "group" (or "pack" / "tidy"). The computer sorts once, then returns to the
  shell.
]]

local unpack = table.unpack or unpack

local S = {}

-- "watch" keeps waiting for redstone; "group"/"pack"/"tidy" sort once at boot.
S.MODE = "watch"
S.EXTRA_ARGS = { "--yes" }
S.RESTART_DELAY = 10

local function say(msg)
  print("SmartSorter autostart: " .. msg)
end

local function runSort()
  local args = { S.MODE }
  for _, a in ipairs(S.EXTRA_ARGS) do args[#args + 1] = a end
  local ok, err = pcall(shell.run, "sort", unpack(args))
  if not ok then say("error: " .. tostring(err)) end
  return ok
end

function S.main()
  print("SmartSorter autostart")

  if not fs.exists("sort") then
    say("'sort' was not found in the computer root.")
    print("  Copy sort.lua in as 'sort' (edit sort), then reboot.")
    return false
  end
  if not fs.exists("sort_config.lua") then
    say("sort_config.lua was not found.")
    print("  Run 'sort setup' once, check that machines are excluded, then reboot.")
    return false
  end

  if S.MODE ~= "watch" then
    -- one-shot mode: sort once and give the shell back
    runSort()
    return true
  end

  while true do
    runSort()
    say(("stopped; restarting in %d seconds (hold Ctrl+T to stop)."):format(S.RESTART_DELAY))
    sleep(S.RESTART_DELAY)
  end
end

-- The test harness loads this file as a module instead of running it.
if _G.STARTUP_NO_MAIN then
  return S
end
S.main()
