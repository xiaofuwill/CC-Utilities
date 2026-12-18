--[[
  Copper miner turtle  (CC:Tweaked, Minecraft 1.20.1)
  ===================================================
  Three identical copies, differing only in the STAGE constant:

      STAGE = 1   copper_exposed.lua     mine mottled   and anything beyond
      STAGE = 2   copper_weathered.lua   mine weathered and anything beyond
      STAGE = 3   copper_oxidized.lua    mine fully oxidised only

  Cycle
    * redstone signal on any face -> paused, resumes when the signal is gone
    * work area (FRONT) holds copper that reached STAGE -> dig it, suck the
      drop, push everything into the container BELOW
    * work area holds copper that is still too fresh -> wait
    * work area is empty -> pull ONE copper block from the container ABOVE
      and place it in front; it then oxidises on its own
    * top container empty -> sleep SUPPLY_SLEEP
    * bottom container full -> sleep FULL_SLEEP

  Oxidation is encoded in the block ID, not in a block state, so a single
  turtle.inspect().name lookup is enough:

      copper_block      -> stage 0  fresh
      exposed_copper    -> stage 1  mottled
      weathered_copper  -> stage 2  weathered
      oxidized_copper   -> stage 3  fully oxidised

  The same prefixes cover cut_copper, cut_copper_stairs and cut_copper_slab
  of every stage. Waxed copper never oxidises any further, so it is refused
  at the top and never mined unless ALSO_WAXED is set.

  The turtle never moves and never turns: zero fuel consumption.
--]]

local STAGE = 2

local ALSO_WAXED     = false  -- treat waxed copper as oxidisable copper
local IDLE_SLEEP     = 1      -- copper still oxidising
local SUPPLY_SLEEP   = 5      -- nothing came out of the top container
local FULL_SLEEP     = 10     -- output container is full
local REDSTONE_SLEEP = 1      -- pause while a redstone signal is present
local BLOCKED_SLEEP  = 2      -- front is blocked by something else
local PLACE_TRIES    = 3      -- attempts to place the fetched block

local STAGE_NAMES    = { [0] = "fresh", "mottled", "weathered", "fully oxidised" }
local STAGE_PREFIX   = { exposed = 1, weathered = 2, oxidized = 3 }
local REDSTONE_SIDES = { "front", "back", "left", "right", "up", "down" }

local pendingSlot = nil   -- a copper block fetched from above, not placed yet
local lastStage   = nil   -- to log oxidation changes only once

local function log(msg)
	print("[COPPER] " .. tostring(msg))
end

--------------------------------------------------------------------
-- Block recognition
--------------------------------------------------------------------
local function isAir(name)
	return name == nil
		or name == "minecraft:air"
		or name == "minecraft:cave_air"
		or name == "minecraft:void_air"
end

-- Strips the namespace, refuses waxed copper unless ALSO_WAXED is set and
-- returns nil for anything that is not copper at all.
local function normaliseCopper(name)
	if type(name) ~= "string" then return nil end

	local id = name:gsub("^minecraft:", "")
	if id:find("^waxed_") then
		if not ALSO_WAXED then return nil end
		id = id:gsub("^waxed_", "")
	end

	if not id:find("copper", 1, true) then return nil end
	return id
end

-- 0 = fresh copper, 1 = mottled, 2 = weathered, 3 = fully oxidised,
-- nil = not copper (or waxed copper with ALSO_WAXED off).
local function copperStage(name)
	local id = normaliseCopper(name)
	if not id then return nil end

	for prefix, stage in pairs(STAGE_PREFIX) do
		if id:find(prefix .. "_", 1, true) == 1 then return stage end
	end
	return 0
end

local function eraName(stage)
	return STAGE_NAMES[stage] or ("stage " .. tostring(stage))
end

--------------------------------------------------------------------
-- Redstone
--------------------------------------------------------------------
local function redstoneSide()
	for _, side in ipairs(REDSTONE_SIDES) do
		local ok, value = pcall(redstone.getInput, side)
		if ok and value then return side end
	end
	return nil
end

--------------------------------------------------------------------
-- Containers
--------------------------------------------------------------------
local function container(side)
	local ok, wrapper = pcall(peripheral.wrap, side)
	if not ok or not wrapper then return nil end
	local okList = pcall(function() wrapper.list() end)
	if not okList then return nil end
	return wrapper
end

local function firstEmptySlot()
	for slot = 1, 16 do
		if turtle.getItemCount(slot) == 0 then return slot end
	end
	return nil
end

local function hasEmptySlot()
	return firstEmptySlot() ~= nil
end

-- Pushes everything the turtle holds into the container below.
-- Returns the pushed count and the error of the first refused slot.
local function pushDown()
	local pushed, refused = 0, nil

	for slot = 1, 16 do
		local count = turtle.getItemCount(slot)
		if count > 0 then
			turtle.select(slot)
			local ok, err = turtle.dropDown(count)
			if ok then
				pushed = pushed + count
			elseif not refused then
				refused = err or "container full"
			end
		end
	end

	turtle.select(1)
	return pushed, refused
end

--------------------------------------------------------------------
-- Fetching a copper block from above
--------------------------------------------------------------------
local function tryPlace(slot)
	for _ = 1, PLACE_TRIES do
		if turtle.getItemCount(slot) == 0 then
			return false, "Nothing left to place"
		end
		turtle.select(slot)
		if turtle.place() then return true end
		sleep(1)
	end
	return false, "Cannot place the copper block - the work area is blocked"
end

-- Returns status: "placed" | "blocked" | "nosupply" | "notcopper"
local function placeFromTop()
	local slot = firstEmptySlot()
	if not slot then
		return "nosupply", "No empty slot left to receive a copper block"
	end

	turtle.select(slot)
	if not turtle.suckUp(1) then
		turtle.select(1)
		return "nosupply", "Top container is empty - sleeping " .. SUPPLY_SLEEP .. "s"
	end

	local detail = turtle.getItemDetail(slot)
	local name = detail and detail.name or nil
	if copperStage(name) == nil then
		-- Not something that can oxidise: give it straight back.
		turtle.dropUp(1)
		turtle.select(1)
		return "notcopper", "Top container gave " .. tostring(name)
			.. " - not oxidisable copper, pushed back"
	end

	if turtle.place() then
		turtle.select(1)
		lastStage = copperStage(name)
		log("Pulled " .. tostring(name) .. " from above and placed it in the work area")
		return "placed"
	end

	pendingSlot = slot
	turtle.select(1)
	return "blocked", "Cannot place the copper block - the work area is blocked"
end

--------------------------------------------------------------------
-- Main cycle
--------------------------------------------------------------------
local function step()
	local side = redstoneSide()
	if side then
		log("Redstone signal on " .. side .. " - paused")
		sleep(REDSTONE_SLEEP)
		return
	end

	-- Finish a placement that failed earlier before doing anything else.
	if pendingSlot then
		if turtle.getItemCount(pendingSlot) == 0 then
			pendingSlot = nil
		else
			local ok, err = tryPlace(pendingSlot)
			if ok then
				log("Placed the carried copper block (slot " .. pendingSlot
					.. ") in the work area")
				pendingSlot = nil
			else
				log(err)
				sleep(BLOCKED_SLEEP)
			end
			return
		end
	end

	if not hasEmptySlot() then
		local pushed, err = pushDown()
		if pushed == 0 then
			log("Output container is full (" .. tostring(err) .. ") - sleeping "
				.. FULL_SLEEP .. "s")
			sleep(FULL_SLEEP)
		end
		return
	end

	local ok, data = turtle.inspect()
	local name = (ok and data) and data.name or nil

	-- Work area empty: fetch the next block from the container above.
	if isAir(name) then
		local status, err = placeFromTop()
		if status == "blocked" then
			log(err)
			sleep(BLOCKED_SLEEP)
		elseif status == "nosupply" then
			log(err)
			sleep(SUPPLY_SLEEP)
		elseif status == "notcopper" then
			log(err)
			sleep(SUPPLY_SLEEP)
		end
		return
	end

	local stage = copperStage(name)
	if stage == nil then
		log("Work area holds " .. tostring(name) .. " - not copper, cannot continue")
		sleep(BLOCKED_SLEEP)
		return
	end

	-- Copper is there but has not reached the required stage yet.
	if stage < STAGE then
		if stage ~= lastStage then
			log(("Work area: %s copper - waiting for %s")
				:format(eraName(stage), eraName(STAGE)))
			lastStage = stage
		end
		sleep(IDLE_SLEEP)
		return
	end

	-- Mine it.
	if not turtle.dig() then
		log("Cannot break " .. tostring(name))
		sleep(BLOCKED_SLEEP)
		return
	end

	for _ = 1, 3 do
		if not turtle.suck() then break end
	end

	lastStage = nil
	log("Mined " .. tostring(name) .. " (" .. eraName(stage) .. ")")

	local pushed, err = pushDown()
	if pushed == 0 then
		log("Output container is full (" .. tostring(err) .. ") - sleeping "
			.. FULL_SLEEP .. "s")
		sleep(FULL_SLEEP)
	end
end

local function run()
	log("Copper miner started - mining " .. eraName(STAGE) .. " copper and above")

	if not container("top") then
		log("No container above - cannot fetch new copper blocks")
	end
	if not container("bottom") then
		log("No container below - mined copper will stay inside the turtle")
	end

	while true do
		local ok, err = pcall(step)
		if not ok then
			log("Error: " .. tostring(err))
			sleep(2)
		end
	end
end

while true do
	local ok, err = pcall(run)
	if not ok then
		log("Crashed: " .. tostring(err))
		log("Restarting in 3s...")
		sleep(3)
	end
end
