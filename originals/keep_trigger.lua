--[[
  KEEP Remote Trigger v1.1
  ========================
  Runs on a SECOND computer / pocket computer / turtle (with a modem) and
  asks the AEGIS computer to run its KEEP scan every N seconds.
  Nothing on the AEGIS side has to be modified - this only uses commands
  AEGIS already supports.

  WHY THIS EXISTS
  ---------------
  AEGIS only runs KEEP from its own UI (after an idle timer). This trigger
  makes the KEEP scan happen on demand, no matter which AEGIS tab is open.

  v1.1 FIX (this is why the old version could never find AEGIS)
  -------------------------------------------------------------
  The handshake is now "remote_pull", NOT "remote_snap".
  "remote_snap" is the name of the packet AEGIS SENDS BACK. AEGIS does not
  listen for it at all, so the old discovery broadcast got no reply and
  always ended in "AEGIS not found".

  REQUIREMENT THAT BITES MOST PEOPLE
  ----------------------------------
  AEGIS opens rednet only on a WIRELESS modem (its openRemote() checks
  modem.isWireless()). A wired modem is silently ignored, so AEGIS is
  invisible on the network no matter what the client does.
  -> Put a wireless modem on the AEGIS computer and REBOOT it.

  USAGE
  -----
    keep_trigger                 find AEGIS, then trigger every 30s
    keep_trigger 15              same, every 15 seconds
    keep_trigger 30 <id>         skip discovery, talk to that computer id

  Example with the id you mentioned:
    keep_trigger 30 1000027

  A computer id can be as long as it likes - rednet addresses any positive
  integer, so a 7 digit id like 1000027 is not a problem.

  Note: AEGIS only accepts the request while it is IDLE. If it is busy
  crafting, the request is dropped; this script simply asks again next tick.
--]]

local PROTOCOL = "aegis_remote"

local INTERVAL = tonumber(arg and arg[1]) or 30
local AEGIS_ID = tonumber(arg and arg[2]) or nil

-- ============================================================
-- output helpers
-- ============================================================
local COLOR = term.isColour and term.isColour()

local function say(text, colour)
    if COLOR and colour then term.setTextColor(colour) end
    print(text)
    if COLOR then term.setTextColor(colors.white) end
end

local function warnLine(text) say(text, colors.orange) end
local function errLine(text) say(text, colors.red) end
local function okLine(text) say(text, colors.lime) end

-- ============================================================
-- modem setup (prefer a wireless modem - that is what AEGIS listens on)
-- ============================================================
local function findModem()
    local wireless, wired = nil, nil
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "modem" then
            local m = peripheral.wrap(name)
            if m then
                local isW = false
                if type(m.isWireless) == "function" then
                    local ok, v = pcall(m.isWireless)
                    isW = (ok and v == true)
                end
                if isW then
                    if not wireless then wireless = name end
                elseif not wired then
                    wired = name
                end
            end
        end
    end
    return wireless or wired, wireless ~= nil
end

local function printHints()
    say("")
    say("Checklist:", colors.yellow)
    say("  1. The AEGIS computer's modem must be WIRELESS.")
    say("     AEGIS ignores wired modems when opening rednet.")
    say("  2. Reboot AEGIS after adding or moving its modem")
    say("     (rednet is opened once, at startup).")
    say("  3. Both computers must be in range of each other.")
    say("     A wireless modem reaches about 64 blocks by default")
    say("     and never crosses dimensions.")
    say("  4. AEGIS must actually be running.")
    say("  5. This computer's modem should also be wireless, so it")
    say("     shares the same network as AEGIS.")
    say("  6. Know the AEGIS id? Skip discovery:")
    say("       keep_trigger " .. INTERVAL .. " <aegis_id>")
    say("")
end

local modemName, modemIsWireless = findModem()
if not modemName then
    errLine("ERROR: no modem attached to this computer.")
    say("Attach a wireless modem and run this again.")
    return
end

local opened = pcall(rednet.open, modemName)
if not opened then
    errLine("ERROR: could not open rednet on " .. modemName)
    return
end

say("[modem] " .. modemName .. (modemIsWireless and " (wireless)" or " (WIRED)"), colors.lightGray)
if not modemIsWireless then
    warnLine("This modem is wired. AEGIS only listens on a WIRELESS modem,")
    warnLine("so it will most likely not be reachable from here.")
end

-- ============================================================
-- rednet helpers
-- ============================================================
-- AEGIS answers remote_pull (and every other command) with a table that
-- starts with cmd = "remote_snap". We always look for that reply packet.
local function waitForSnap(timeoutSec)
    local tm = os.startTimer(timeoutSec)
    while true do
        local ev, a, b, c = os.pullEvent()
        if ev == "rednet_message" then
            if type(b) == "table" and b.cmd == "remote_snap" then
                os.cancelTimer(tm)
                return a, b, c
            end
        elseif ev == "timer" and a == tm then
            return nil
        end
    end
end

-- Ask a known computer for its status snapshot.
local function requestSnap(id)
    rednet.send(id, { cmd = "remote_pull" }, PROTOCOL)
    return waitForSnap(5)
end

-- ============================================================
-- find AEGIS
-- ============================================================
if AEGIS_ID then
    say("Talking to AEGIS #" .. AEGIS_ID .. " ...")
    local sid, snap = requestSnap(AEGIS_ID)
    if not sid then
        errLine("No reply from computer #" .. AEGIS_ID .. ".")
        printHints()
        return
    end
    AEGIS_ID = sid
    okLine("AEGIS answered: computer #" .. sid)
else
    say("Searching for AEGIS (broadcasting remote_pull) ...")
    local sid, snap
    for attempt = 1, 3 do
        rednet.broadcast({ cmd = "remote_pull" }, PROTOCOL)
        sid, snap = waitForSnap(5)
        if sid then break end
        say("  attempt " .. attempt .. " of 3 - no reply yet", colors.gray)
    end
    if not sid then
        errLine("AEGIS not found on the network.")
        printHints()
        return
    end
    AEGIS_ID = sid
    okLine("AEGIS found: computer #" .. sid)
end

say("")
say("==========================================", colors.cyan)
say("  KEEP Remote Trigger", colors.yellow)
say("  Interval: " .. INTERVAL .. "s", colors.white)
say("  Target:   AEGIS #" .. AEGIS_ID, colors.white)
say("==========================================", colors.cyan)
say("Hold Ctrl+T to stop.", colors.gray)
say("")

-- ============================================================
-- status printing
-- ============================================================
local lastResultId = 0
local tick = 0

local function printStatus(sid, snap, sent)
    tick = tick + 1
    local state = snap.busy and "BUSY" or "IDLE"
    local keep = snap.keepPaused and "PAUSED" or "ACTIVE"

    local parts = { "#" .. sid, state, "KEEP:" .. keep }
    if snap.job then
        parts[#parts + 1] = string.format("%s %d/%d (%d%%)",
            snap.job.name or "?",
            tonumber(snap.job.done) or 0,
            tonumber(snap.job.total) or 0,
            tonumber(snap.job.pct) or 0)
    elseif type(snap.note) == "string" and snap.note ~= "" then
        parts[#parts + 1] = snap.note
    end
    if type(snap.queue) == "table" and #snap.queue > 0 then
        parts[#parts + 1] = "queue " .. #snap.queue
    end

    say(string.format("[%d] %s", tick, table.concat(parts, " | ")))

    if snap.keepPaused then
        warnLine("   ! KEEP is PAUSED on AEGIS - the trigger does nothing until")
        warnLine("     you press RESUME on AEGIS's KEEP tab.")
    end
    if sent and not snap.busy and not snap.keepPaused then
        okLine("   keep_run delivered")
    elseif sent and snap.busy then
        warnLine("   AEGIS is busy - keep_run dropped, will ask again next tick")
    end

    local rid = tonumber(snap.resultId) or 0
    if snap.result and rid ~= lastResultId then
        lastResultId = rid
        local r = snap.result
        if r.ok then
            okLine("   last KEEP result: made " .. tostring(r.made) .. " x " .. tostring(r.name))
        else
            errLine("   last KEEP result FAILED: " .. tostring(r.name)
                .. " - " .. tostring(r.err))
        end
    end
end

-- ============================================================
-- main loop
-- ============================================================
say("Sending first keep_run ...")
while true do
    -- ask AEGIS to run the KEEP scan; its reply doubles as the status readout
    rednet.send(AEGIS_ID, { cmd = "remote_do", id = "keep_run" }, PROTOCOL)
    local sid, snap = waitForSnap(5)
    if snap then
        printStatus(sid or AEGIS_ID, snap, true)
    else
        warnLine(string.format("[%d] no reply from AEGIS #%d (out of range? modem unplugged?)",
            tick + 1, AEGIS_ID))
    end
    sleep(INTERVAL)
end
