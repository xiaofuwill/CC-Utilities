--==============================================================================
--  ptrack.lua  -  Player Tracker for ComputerCraft Pocket Computers
--------------------------------------------------------------------------------
--  Mod:  Advanced Peripherals  ->  Player Detector
--  MC:   1.20.1   (peripheral name: "playerDetector")
--
--  Features:
--    * Case-insensitive name search  (type sTeVe to match Steve)
--    * TAB completion from the online player list (cycle on repeated TAB)
--    * Coordinate lookup, shown only for the same dimension as YOU
--    * Radar / compass arrow pointing from you to the target
--
--  How the arrow works:
--    The pocket owner's name is the arrow reference (where you stand).
--    It is asked once and saved to /ptrack.cfg .
--    The detector gives both YOUR position and the TARGET position. If both
--    are in the same dimension, the arrow is drawn; otherwise a
--    "different dimension" notice is shown.
--
--  Requirements:
--    1. A Player Detector reachable by this computer (adjacent block or on a
--       wired modem network). Found via peripheral.find("playerDetector").
--    2. Cross-dimension tracking needs these Advanced Peripherals config
--       options (in the AP config file):
--           playerDetMultiDimensional = true
--           playerDetMaxRange = -1      (infinite)
--
--  Run:  pastebin run <id>   OR   copy this file to the pocket and run `ptrack`
--==============================================================================

local CFG     = "/ptrack.cfg"
local REFRESH = 1.0      -- seconds between tracking refreshes

-- key codes (with safe fallbacks)
local K_ENTER = keys.enter     or 257
local K_TAB   = keys.tab       or 258
local K_BACK  = keys.backspace or 259
local K_ESC   = keys.escape   or 256
local K_Q     = keys.q         or 81
local K_R     = keys.r         or 82
local K_T     = keys.t         or 84

-- smoothing state (persists across refreshes to reduce jitter)
local lastAngle = 0        -- frozen radar bearing when target is very close
local cache = { tgt = nil, own = nil, tAge = 99, oAge = 99 }
local CACHE_TTL = 5        -- refreshes before a cached position expires

--==============================================================================
-- Helpers
--==============================================================================
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local function playerNameOf(v)
  if type(v) == "string" then return v end
  if type(v) == "table" and v.name then return v.name end
  return nil
end

local function prettyDim(dim)
  if not dim then return "unknown" end
  local map = {
    ["minecraft:overworld"]  = "Overworld",
    ["minecraft:the_nether"] = "Nether",
    ["minecraft:the_end"]    = "The End",
  }
  return map[dim] or dim
end

local function plot(x, y, char, fg)
  x = math.floor(x); y = math.floor(y)
  local w, h = term.getSize()
  if x < 1 or y < 1 or x > w or y > h then return end
  term.setCursorPos(x, y)
  if fg then term.setTextColor(fg) end
  term.write(char)
end

local function center(y, text, fg)
  local w = term.getSize()
  local x = math.max(1, math.floor((w - #text) / 2) + 1)
  if fg then term.setTextColor(fg) end
  term.setCursorPos(x, y)
  term.write(text)
end

local function clearRow(y)
  term.setCursorPos(1, y)
  term.clearLine()
end

--==============================================================================
-- Detector access (Advanced Peripherals)
--==============================================================================
local detector = peripheral.find("playerDetector")

local function getOnline()
  if not detector then return {} end
  local ok, list = pcall(detector.getOnlinePlayers)
  if not ok or type(list) ~= "table" then return {} end
  local out = {}
  for _, v in ipairs(list) do
    local n = playerNameOf(v)
    if n then out[#out + 1] = n end
  end
  if #out == 0 then -- some versions use a non-array table
    for _, v in pairs(list) do
      local n = playerNameOf(v)
      if n then out[#out + 1] = n end
    end
  end
  table.sort(out, function(a, b) return a:lower() < b:lower() end)
  return out
end

local function getPos(name)
  if not detector or not name then return nil end
  local ok, pos = pcall(detector.getPlayerPos, name)
  if not ok or type(pos) ~= "table" then return nil end
  if pos.x == nil or pos.y == nil or pos.z == nil then return nil end
  return pos
end

--==============================================================================
-- Config (pocket owner name = arrow reference)
--==============================================================================
local function loadOwner()
  if not fs.exists(CFG) then return nil end
  local f = fs.open(CFG, "r")
  if not f then return nil end
  local s = f.readAll()
  f.close()
  s = (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then return nil end
  return s
end

local function saveOwner(name)
  local f = fs.open(CFG, "w")
  if not f then return end
  f.write(name or "")
  f.close()
end

--==============================================================================
-- Direction math (Minecraft: +x = East, +z = South)
--==============================================================================
local function angleOf(dx, dz)
  return math.atan2(dz, dx) -- East = 0, South = pi/2, West = pi, North = -pi/2
end

local function dirIndex(angle)
  local a = angle % (2 * math.pi)
  return math.floor((a + math.pi / 8) / (math.pi / 4)) % 8 -- 0=E .. 7=NE
end

local DIR_NAME = { "East", "South-East", "South", "South-West",
                   "West",  "North-West",  "North",  "North-East" }

--==============================================================================
-- Compass / radar
--==============================================================================
-- rx/ry differ because CC character cells are ~1.5x taller than wide, so an
-- equal-radius circle renders as a tall ellipse. ry = rx/1.5 makes it round.
local function drawCompass(cx, cy, rx, ry, angle, active)
  -- dotted elliptical ring
  for a = 0, 2 * math.pi, 0.16 do
    plot(cx + rx * math.cos(a), cy + ry * math.sin(a), ".", colors.gray)
  end
  -- cardinal labels
  plot(cx, cy - ry, "N", colors.yellow)
  plot(cx + rx, cy, "E", colors.yellow)
  plot(cx, cy + ry, "S", colors.yellow)
  plot(cx - rx, cy, "W", colors.yellow)
  -- center (you)
  plot(cx, cy, "+", colors.red)

  if not active then return end

  -- target blip: a single point on the ring at the target's bearing
  plot(cx + rx * math.cos(angle), cy + ry * math.sin(angle), "@", colors.lime)
end

--==============================================================================
-- Tracking view (live)
--==============================================================================
local function drawTracking(targetName, ownerName)
  term.clear()
  term.setBackgroundColor(colors.black)
  local w, h = term.getSize()

  center(1, "PLAYER TRACKER", colors.cyan)
  term.setTextColor(colors.lightGray)
  term.setCursorPos(1, 2)
  term.write(string.rep("-", w))

  local owner = getPos(ownerName)
  local target = getPos(targetName)

  -- target + dimension
  clearRow(3); term.setCursorPos(2, 3)
  term.setTextColor(colors.white); term.write("Target: ")
  term.setTextColor(colors.lime);   term.write(targetName)

  clearRow(4); term.setCursorPos(2, 4)
  if target then
    term.setTextColor(colors.white);  term.write("Dim: ")
    term.setTextColor(colors.yellow); term.write(prettyDim(target.dimension))
  else
    term.setTextColor(colors.red); term.write("Target offline / not detectable")
  end

  -- cache positions to smooth intermittent nil returns from the detector
  if target then cache.tgt = target; cache.tAge = 0 else cache.tAge = cache.tAge + 1 end
  if owner  then cache.own = owner;  cache.oAge = 0 else cache.oAge = cache.oAge + 1 end
  if not target and cache.tgt and cache.tAge < CACHE_TTL then target = cache.tgt end
  if not owner  and cache.own and cache.oAge < CACHE_TTL then owner  = cache.own end

  -- coordinates (block-level integers — stable, matches F3 "Block")
  clearRow(5); term.setCursorPos(2, 5)
  if target then
    term.setTextColor(colors.white)
    term.write(string.format("X:%d  Y:%d  Z:%d",
      math.floor(target.x), math.floor(target.y), math.floor(target.z)))
  else
    term.setTextColor(colors.red); term.write("no coordinates")
  end

  -- distance / heading + vertical indicator (only when same dimension)
  clearRow(6)
  clearRow(7)
  local sameDim = false
  local ang = lastAngle
  if owner and target and owner.dimension == target.dimension then
    sameDim = true
    local dx = target.x - owner.x
    local dy = target.y - owner.y
    local dz = target.z - owner.z
    local dist3 = math.sqrt(dx * dx + dy * dy + dz * dz)
    local horiz = math.sqrt(dx * dx + dz * dz)
    -- freeze the bearing when the target is very close; tiny dx/dz
    -- make atan2 swing wildly and the blip / heading jump around
    if horiz >= 2 then
      lastAngle = angleOf(dx, dz)
    end
    ang = lastAngle
    -- row 6: distance + vertical
    term.setCursorPos(2, 6)
    term.setTextColor(colors.white)
    term.write(string.format("Dist: %d m", math.floor(dist3 + 0.5)))
    local vstr, vcol
    if math.abs(dy) < 3 then
      vstr, vcol = "~level", colors.lightGray
    elseif dy > 0 then
      vstr, vcol = string.format("^ %d up", math.floor(dy + 0.5)), colors.lime
    else
      vstr, vcol = string.format("v %d dn", math.floor(-dy + 0.5)), colors.red
    end
    term.setTextColor(colors.lightGray); term.write("  ")
    term.setTextColor(vcol); term.write(vstr)
    -- row 7: heading
    term.setCursorPos(2, 7)
    term.setTextColor(colors.lime)
    if horiz < 2 then
      term.write("Target is near!")
    else
      term.write("Heading: " .. DIR_NAME[dirIndex(ang) + 1])
    end
  elseif target then
    term.setCursorPos(2, 6)
    term.setTextColor(colors.orange)
    if owner then
      term.write("You are in: " .. prettyDim(owner.dimension))
    else
      term.write("Cannot find your position")
    end
    term.setCursorPos(2, 7)
    term.setTextColor(colors.lightGray)
    term.write("Radar hidden (cross-dim)")
  else
    term.setCursorPos(2, 6)
    term.setTextColor(colors.red)
    term.write("Waiting for target data...")
  end

  -- compass / radar
  local topArea = 8
  local availH = h - topArea - 1
  local availW = w - 2
  -- rx limited by height too (since ry = rx/1.5); clamp for small screens
  local rx = clamp(math.floor(math.min((availW - 1) / 2, (availH - 1) / 2 * 1.5)), 3, 6)
  local ry = math.max(2, math.floor(rx / 1.5 + 0.5))
  local cx = math.floor(w / 2)
  local cy = topArea + math.floor(availH / 2)
  drawCompass(cx, cy, rx, ry, ang, sameDim)

  -- footer
  term.setTextColor(colors.lightGray)
  term.setCursorPos(1, h - 1)
  term.write(string.rep("-", w))
  clearRow(h); term.setCursorPos(2, h)
  term.setTextColor(colors.yellow); term.write("[R]")
  term.setTextColor(colors.white);   term.write("search ")
  term.setTextColor(colors.yellow); term.write("[T]")
  term.setTextColor(colors.white);   term.write("you ")
  term.setTextColor(colors.yellow); term.write("[Q]")
  term.setTextColor(colors.white);   term.write("quit")
end

-- After a letter command key, CC also queues a matching "char" event.
-- Eat it so it does not leak into the next (text-input) screen.
local function eatPairedChar()
  local timer = os.startTimer(0.1)
  while true do
    local ev, p = os.pullEvent()
    if ev == "char" then return end
    if ev == "timer" and p == timer then return end
  end
end

local function track(targetName, ownerName)
  cache.tgt = nil; cache.tAge = 99   -- fresh cache for new target
  lastAngle = 0
  term.setCursorBlink(false)
  while true do
    drawTracking(targetName, ownerName)
    local timer = os.startTimer(REFRESH)
    while true do
      local ev, p = os.pullEvent()
      if ev == "timer" and p == timer then
        break -- refresh
      elseif ev == "key" then
        if p == K_Q then eatPairedChar(); return "quit"
        elseif p == K_R then eatPairedChar(); return "search"
        elseif p == K_T then eatPairedChar(); return "owner"
        elseif p == K_ESC then return "quit" end
      end
    end
  end
end

--==============================================================================
-- Choose player (case-insensitive search + TAB completion)
--==============================================================================
local function drawChooseFrame(online, owner, title)
  term.clear()
  term.setBackgroundColor(colors.black)
  local w = term.getSize()
  center(1, title, colors.cyan)
  term.setTextColor(colors.lightGray)
  term.setCursorPos(1, 2); term.write(string.rep("-", w))
  clearRow(3); term.setCursorPos(2, 3)
  term.setTextColor(colors.white); term.write("You: ")
  term.setTextColor(colors.lime);  term.write(owner or "(not set)")
  clearRow(4); term.setCursorPos(2, 4)
  term.setTextColor(colors.white);  term.write("Online: ")
  term.setTextColor(colors.yellow); term.write(tostring(#online))
  clearRow(5); term.setCursorPos(2, 5)
  term.setTextColor(colors.lightGray)
  term.write("Type any case; TAB to fill.")
  local _, h = term.getSize()   -- getSize() returns (width, height)
  term.setTextColor(colors.lightGray)
  term.setCursorPos(1, h - 1); term.write(string.rep("-", w))
  clearRow(h); term.setCursorPos(2, h)
  term.setTextColor(colors.yellow); term.write("TAB")
  term.setTextColor(colors.white);   term.write("fill ")
  term.setTextColor(colors.yellow); term.write("ENT")
  term.setTextColor(colors.white);   term.write("track ")
  term.setTextColor(colors.yellow); term.write("ESC")
  term.setTextColor(colors.white);   term.write("back")
end

local function choosePlayer(online, owner, title, prompt)
  local PROMPT_ROW = 7
  local MATCH_ROW  = 9
  local input = ""
  local tabList, tabIndex = {}, 0

  local function matchPrefix(str)
    if str == "" then return {} end
    local s = str:lower()
    local out = {}
    for _, n in ipairs(online) do
      if n:lower():sub(1, #s) == s then out[#out + 1] = n end
    end
    return out
  end

  local function matchExact(str)
    local s = str:lower()
    for _, n in ipairs(online) do
      if n:lower() == s then return n end
    end
    return nil
  end

  local function render()
    clearRow(PROMPT_ROW); term.setCursorPos(2, PROMPT_ROW)
    term.setTextColor(colors.yellow); term.write(prompt)
    term.setTextColor(colors.white);  term.write(input)
    term.setTextColor(colors.gray);    term.write("_")
    clearRow(MATCH_ROW); term.setCursorPos(2, MATCH_ROW)
    local m = matchPrefix(input)
    if input == "" then
      term.setTextColor(colors.lightGray); term.write("(type a name)")
    elseif #m == 0 then
      term.setTextColor(colors.red); term.write("no match")
    elseif #m == 1 then
      term.setTextColor(colors.lime); term.write(m[1] .. "  <- ENTER to track")
    else
      term.setTextColor(colors.lightGray)
      local s = table.concat(m, "  ")
      local w = term.getSize()
      if #s > w - 2 then s = s:sub(1, w - 5) .. "..." end
      term.write(s)
    end
  end

  drawChooseFrame(online, owner, title)
  render()

  while true do
    local ev, p = os.pullEvent()
    if ev == "char" then
      input = input .. p
      tabList, tabIndex = {}, 0
      render()
    elseif ev == "key" then
      if p == K_ENTER then
        local m = matchPrefix(input)
        local chosen
        if #m == 1 then chosen = m[1] else chosen = matchExact(input) end
        if chosen then return chosen end
        render()
      elseif p == K_BACK then
        input = input:sub(1, #input - 1)
        tabList, tabIndex = {}, 0
        render()
      elseif p == K_TAB then
        local m = matchPrefix(input)
        if #m == 1 then
          input = m[1]
        elseif #m > 1 then
          if #tabList ~= #m then tabList = m; tabIndex = 0 end
          tabIndex = tabIndex % #tabList + 1
          input = tabList[tabIndex]
        end
        render()
      elseif p == K_ESC then
        return nil
      end
    end
  end
end

--==============================================================================
-- Main
--==============================================================================
local function main()
  term.setCursorBlink(false)

  if not detector then
    term.clear(); term.setCursorPos(1, 1)
    term.setTextColor(colors.red)
    print("playerDetector not found!")
    print("")
    term.setTextColor(colors.white)
    print("Place an Advanced Peripherals Player Detector and connect")
    print("it to this computer (adjacent or via a wired modem network).")
    print("")
    term.setTextColor(colors.yellow)
    print("Cross-dimension tracking also needs AP config:")
    print("  playerDetMultiDimensional = true")
    print("  playerDetMaxRange = -1")
    return
  end

  local owner = loadOwner()

  while true do
    local online = getOnline()
    -- make sure the owner (you) is online and detectable
    local ownerOnline = false
    for _, n in ipairs(online) do
      if n:lower() == (owner or ""):lower() then ownerOnline = true; break end
    end
    if not ownerOnline then
      local pick = choosePlayer(online, owner, "SELECT YOUR USERNAME", "You: ")
      if not pick then
        if owner then
          -- keep the saved owner and continue
        else
          return -- cannot proceed without a reference
        end
      else
        owner = pick
        saveOwner(owner)
      end
    end

    online = getOnline()
    local target = choosePlayer(online, owner, "PLAYER TRACKER", "Search: ")
    if not target then break end -- ESC from main search = quit

    local action = track(target, owner)
    if action == "quit" then
      break
    elseif action == "owner" then
      local online2 = getOnline()
      local pick = choosePlayer(online2, owner, "CHANGE YOUR USERNAME", "You: ")
      if pick then owner = pick; saveOwner(owner) end
    end
    -- action == "search" -> loop back to choose
  end
end

--==============================================================================
local ok, err = pcall(main)
term.setBackgroundColor(colors.black)
term.setTextColor(colors.white)
term.setCursorBlink(false)
term.clear()
term.setCursorPos(1, 1)
if not ok then
  print("Player Tracker crashed:")
  print(tostring(err))
else
  print("Player Tracker stopped.")
end