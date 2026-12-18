-- Place one block in front every second, using blocks from the turtle inventory
while true do
    local placed = false

    for slot = 1, 16 do
        if turtle.getItemCount(slot) > 0 then
            turtle.select(slot)
            if turtle.place() then
                placed = true
                print("placed from slot " .. slot .. ", left " ..
                      turtle.getItemCount(slot))
                break
            end
        end
    end

    if not placed then
        print("place failed: front is blocked, or no placeable block")
    end
end
