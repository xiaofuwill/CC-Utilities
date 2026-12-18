--[[
  Front Pickup Turtle  pickup.lua  (CC:Tweaked)
  ============================================
  Picks up whatever is lying in FRONT of the turtle and pushes it into the
  container BELOW.

    * turtle.suck() takes dropped items from the ground in front of the
      turtle (and, if the front block is an inventory, from that inventory).
    * everything the turtle holds is dropped into the container below,
      slot by slot, until the turtle is empty again.
    * nothing else is needed: no movement, no fuel, no redstone control.

  Timing
    IDLE_SLEEP  - short wait when there is nothing in front
    FULL_SLEEP  - long wait when the container below is full and items are
                  still stuck inside the turtle
--]]

local IDLE_SLEEP = 0.5   -- seconds to wait when nothing was collected
local FULL_SLEEP = 10    -- seconds to wait when the drop target is full

local function log(msg)
	print(("[%s] %s"):format(os.date("%H:%M:%S"), msg))
end

-- Pull everything the front can give, one stack at a time.
-- Returns the number of successful pulls.
local function suckFront()
	local moved = 0
	while turtle.suck(64) do
		moved = moved + 1
	end
	return moved
end

-- Push every held slot into the container below.
-- Returns how many items are still inside the turtle afterwards.
local function pushDown()
	local left = 0
	for slot = 1, 16 do
		if turtle.getItemCount(slot) > 0 then
			turtle.select(slot)
			turtle.dropDown(64)
			left = left + turtle.getItemCount(slot)
		end
	end
	return left
end

log("Collector started - sucking the front, dropping below")

while true do
	-- Empty the turtle first so a full container never causes over-pickup.
	local left = pushDown()

	if left == 0 then
		local got = suckFront()
		if got > 0 then
			left = pushDown()
			if left > 0 then
				log("Container below is full - waiting " .. FULL_SLEEP .. "s")
			end
		else
			sleep(IDLE_SLEEP)
		end
	end

	if left > 0 then
		sleep(FULL_SLEEP)
	end
end
