--[[
  Computer startup.lua  (CC:Tweaked Advanced Computer)
  ============================================================
  主控程序：通过网络控制海龟自动合成。

  布局：
    海龟上方 = 木桶(Barrel)，中间9格放材料学习配方
    海龟下方 = 容器(Chest)，放原料 + 存产物
    海龟本身 = Crafty Turtle，只负责 craft()
    计算机   = 通过有线网络连接以上所有设备

  功能：
    · 学习配方：木桶中间9格 → 推到海龟网格 → 合成 → 读产物 → 记录
    · 只存一个配方，新配方自动覆盖旧配方
    · 自动合成：从下方容器提取原料 → 推到海龟 → 合成 → 产物回下方容器
    · 批量合成：每轮最多64批
    · 红石控制：有信号停机(等当前合成完成后休眠)，信号消失恢复
    · 自适应检测：物料充足1秒/轮，物料不足10秒/轮
    · 开机自启 + 崩溃自动重启
--]]

local CONFIG_FILE = "autocraft_config.json"
local RECIPE_FILE = "recipe.json"

-- 海龟合成网格槽位 (3x3)
local GRID = {1, 2, 3, 5, 6, 7, 9, 10, 11}
local GRID_SET = {}
for _, s in ipairs(GRID) do GRID_SET[s] = true end

-- 27格木桶中间9格 (3x3 中心)
local BARREL_CENTER = {4, 5, 6, 13, 14, 15, 22, 23, 24}

-- 海龟非网格槽(产物可能出现的位置)
local NON_GRID = {}
for s = 1, 16 do
    if not GRID_SET[s] then NON_GRID[#NON_GRID + 1] = s end
end

local MAX_STACK = 64

-- 状态
local config = { turtle = nil, barrel = nil, chest = nil }
local recipe  = nil   -- { ingredients = {9}, output_name = "x", output_count = n }
local lastLearnSig = nil

--------------------------------------------------------------------
-- 工具
--------------------------------------------------------------------
local function log(msg)
    print("[" .. os.date("%H:%M:%S") .. "] " .. tostring(msg))
end

local function sides() return { "front", "back", "left", "right", "top", "bottom" } end

local function redstoneActive()
    for _, s in ipairs(sides()) do
        if rs.getInput(s) then return true end
    end
    return false
end

local function wrap(name)
    if not name then return nil end
    local ok, p = pcall(peripheral.wrap, name)
    if ok and p then return p end
    return nil
end

--------------------------------------------------------------------
-- 配置 / 配方 存档
--------------------------------------------------------------------
local function loadJSON(path, default)
    if not fs.exists(path) then return default end
    local f = fs.open(path, "r")
    if not f then return default end
    local data = f.readAll(); f.close()
    local ok, t = pcall(textutils.unserializeJSON, data or "")
    if ok and type(t) == "table" then return t end
    return default
end

local function saveJSON(path, tbl)
    local f = fs.open(path, "w")
    if not f then return end
    f.write(textutils.serializeJSON(tbl))
    f.close()
end

local function loadConfig()
    local c = loadJSON(CONFIG_FILE, nil)
    if c then config = c end
end

local function saveConfig()
    saveJSON(CONFIG_FILE, config)
end

local function loadRecipe()
    recipe = loadJSON(RECIPE_FILE, nil)
end

local function saveRecipe()
    saveJSON(RECIPE_FILE, recipe)
end

--------------------------------------------------------------------
-- 外设自动探测
--------------------------------------------------------------------
local function getTypes(name)
    local ok, t = pcall(peripheral.getType, name)
    if not ok then return {} end
    if type(t) == "table" then return t end
    return { t }
end

local function hasType(name, want)
    for _, t in ipairs(getTypes(name)) do
        if t == want then return true end
    end
    return false
end

local function findPeripherals()
    local turtleName = nil
    local inventories = {}

    for _, name in ipairs(peripheral.getNames()) do
        if hasType(name, "turtle") then
            turtleName = name
        elseif hasType(name, "inventory") then
            inventories[#inventories + 1] = name
        end
    end

    config.turtle = turtleName

    if #inventories >= 2 then
        -- 两个容器：第一个=木桶(学习)，第二个=下方容器(I/O)
        config.barrel = inventories[1]
        config.chest  = inventories[2]
    elseif #inventories == 1 then
        config.chest = inventories[1]
        config.barrel = nil
    end

    saveConfig()

    log("Detected turtle: " .. tostring(config.turtle))
    log("Detected barrel: " .. tostring(config.barrel))
    log("Detected chest:  " .. tostring(config.chest))

    if not config.turtle then
        log("ERROR: No turtle found! Check wired modems.")
        return false
    end
    if not config.chest then
        log("ERROR: No chest found! Check wired modems.")
        return false
    end
    if not config.barrel then
        log("WARNING: No barrel found. Recipe learning disabled.")
    end
    return true
end

--------------------------------------------------------------------
-- 容器操作
--------------------------------------------------------------------
local function readStock(periphName)
    local stock = {}
    local p = wrap(periphName)
    if not p then return stock end
    local ok, list = pcall(p.list)
    if not ok or type(list) ~= "table" then return stock end
    for _, it in pairs(list) do
        if it and it.name then
            stock[it.name] = (stock[it.name] or 0) + (it.count or 0)
        end
    end
    return stock
end

-- 从 sourcePeriph 把 itemName 推到海龟的 turtleSlot
local function pushToTurtle(sourcePeriph, itemName, count, turtleSlot)
    if not sourcePeriph or not sourcePeriph.pushItems then return 0 end
    local ok, list = pcall(sourcePeriph.list)
    if not ok or type(list) ~= "table" then return 0 end
    local moved = 0
    for slot, it in pairs(list) do
        if moved >= count then break end
        if it and it.name == itemName and (it.count or 0) > 0 then
            local want = math.min(count - moved, it.count)
            local _, mv = pcall(sourcePeriph.pushItems, config.turtle, slot, want, turtleSlot)
            if mv then moved = moved + mv end
        end
    end
    return moved
end

-- 从海龟把所有非网格槽物品拉到 chest
local function pullAllFromTurtle()
    local chest = wrap(config.chest)
    if not chest or not chest.pullItems then return end
    for _, slot in ipairs(NON_GRID) do
        pcall(chest.pullItems, config.turtle, slot, 64)
    end
    -- 也拉网格槽(清理残余)
    for _, slot in ipairs(GRID) do
        pcall(chest.pullItems, config.turtle, slot, 64)
    end
end

-- 等待海龟完成合成(检测非网格槽出现物品)
local function waitTurtleCraft(timeout)
    timeout = timeout or 15
    local tp = wrap(config.turtle)
    if not tp then return false end
    for _ = 1, timeout * 5 do
        sleep(0.2)
        local ok, list = pcall(tp.list)
        if ok and type(list) == "table" then
            for _, slot in ipairs(NON_GRID) do
                local it = list[slot]
                if it and (it.count or 0) > 0 then return true end
            end
        end
    end
    return false
end

-- 读取海龟产物(非网格槽第一个有物品的)
local function readTurtleOutput()
    local tp = wrap(config.turtle)
    if not tp then return nil end
    local ok, list = pcall(tp.list)
    if not ok or type(list) ~= "table" then return nil end
    for _, slot in ipairs(NON_GRID) do
        local it = list[slot]
        if it and (it.count or 0) > 0 then
            local ok2, det = pcall(tp.getItemDetail, slot)
            if ok2 and det then return det end
        end
    end
    return nil
end

--------------------------------------------------------------------
-- 学习配方
--------------------------------------------------------------------
local function barrelCenterItems()
    if not config.barrel then return nil end
    local barrel = wrap(config.barrel)
    if not barrel or not barrel.list then return nil end
    local ok, list = pcall(barrel.list)
    if not ok or type(list) ~= "table" then return nil end
    local items, any = {}, false
    for i = 1, 9 do
        local it = list[BARREL_CENTER[i]]
        if it and it.name then
            items[i] = { name = it.name, count = it.count or 0 }
            any = true
        else
            items[i] = nil
        end
    end
    if not any then return nil end
    return items
end

local function learnRecipe()
    local items = barrelCenterItems()
    if not items then lastLearnSig = nil; return false end

    local ing = {}
    for i = 1, 9 do ing[i] = items[i] and items[i].name or "nil" end
    local sig = table.concat(ing, ",")
    if sig == lastLearnSig then return false end

    log("Learning recipe...")
    pullAllFromTurtle()

    -- 把木桶中间9格推到海龟网格
    local barrel = wrap(config.barrel)
    if not barrel then return false end
    for i = 1, 9 do
        if items[i] then
            pcall(barrel.pushItems, config.turtle, BARREL_CENTER[i], items[i].count, GRID[i])
        end
    end

    -- 等待海龟合成
    local ok = waitTurtleCraft(15)
    if not ok then
        log("Learning failed: cannot craft (invalid recipe layout?)")
        pullAllFromTurtle()
        lastLearnSig = sig
        return false
    end

    -- 读产物
    local out = readTurtleOutput()
    if not out then
        log("Learning failed: no output found")
        pullAllFromTurtle()
        lastLearnSig = sig
        return false
    end

    -- 记录配方(覆盖旧配方)
    recipe = {
        ingredients = ing,
        output_name = out.name,
        output_count = out.count or 1
    }
    saveRecipe()
    log("Learned recipe -> " .. out.name .. " x" .. (out.count or 1))

    -- 产物拉到下方容器
    pullAllFromTurtle()
    lastLearnSig = sig
    return true
end

--------------------------------------------------------------------
-- 合成
--------------------------------------------------------------------
local function maxBatch(rcp, stock)
    local need = {}
    for i = 1, 9 do
        local ing = rcp.ingredients[i]
        if ing and ing ~= "nil" then
            need[ing] = (need[ing] or 0) + 1
        end
    end
    local b = math.huge
    for ing, perCraft in pairs(need) do
        local possible = math.floor((stock[ing] or 0) / perCraft)
        if possible < b then b = possible end
    end
    if b == math.huge then b = 0 end
    if b > MAX_STACK then b = MAX_STACK end
    return b
end

local function doCraft(rcp, batch)
    pullAllFromTurtle()

    local chest = wrap(config.chest)
    if not chest then return false, 0 end

    -- 按物品分组网格槽
    local slotsFor = {}
    for i = 1, 9 do
        local ing = rcp.ingredients[i]
        if ing and ing ~= "nil" then
            slotsFor[ing] = slotsFor[ing] or {}
            table.insert(slotsFor[ing], GRID[i])
        end
    end

    -- 从下方容器把原料推到海龟网格槽
    for ing, gslots in pairs(slotsFor) do
        for _, gs in ipairs(gslots) do
            local got = pushToTurtle(chest, ing, batch, gs)
            if got < batch then
                log("Not enough materials: " .. ing .. " need " .. batch .. " got " .. got)
                pullAllFromTurtle()
                return false, 0
            end
        end
    end

    -- 等待海龟合成
    local ok = waitTurtleCraft(15)
    if not ok then
        log("Craft failed: turtle did not produce output")
        pullAllFromTurtle()
        return false, 0
    end

    -- 产物拉到下方容器
    pullAllFromTurtle()
    return true, batch * (rcp.output_count or 1)
end

local function craftRound()
    if not recipe then return 0 end
    local stock = readStock(config.chest)
    local b = maxBatch(recipe, stock)
    if b < 1 then
        -- 打印缺什么
        local parts = {}
        local need = {}
        for i = 1, 9 do
            local ing = recipe.ingredients[i]
            if ing and ing ~= "nil" then
                need[ing] = (need[ing] or 0) + 1
            end
        end
        for ing, perCraft in pairs(need) do
            local have = stock[ing] or 0
            parts[#parts + 1] = ing .. " " .. have .. "/" .. perCraft
        end
        log("Waiting for materials: " .. table.concat(parts, ", "))
        return 0
    end

    local ok, n = doCraft(recipe, b)
    if ok then
        log("Crafted " .. recipe.output_name .. " x" .. n)
        return n
    end
    return 0
end

--------------------------------------------------------------------
-- 带红石唤醒的睡眠
--------------------------------------------------------------------
local function sleepWatch(sec)
    local timer = os.startTimer(sec)
    while true do
        local ev = { os.pullEvent() }
        if ev[1] == "timer" and ev[2] == timer then return end
        if ev[1] == "redstone" then return end
    end
end

--------------------------------------------------------------------
-- 主循环
--------------------------------------------------------------------
local function run()
    loadConfig()
    loadRecipe()

    -- 首次运行自动探测外设
    if not config.turtle or not config.chest then
        if not findPeripherals() then return end
    end

    log("Auto-craft controller started")
    log("Turtle: " .. tostring(config.turtle))
    log("Barrel: " .. tostring(config.barrel))
    log("Chest:  " .. tostring(config.chest))
    if recipe then
        log("Recipe: " .. recipe.output_name .. " x" .. recipe.output_count)
    else
        log("No recipe yet - put materials in barrel to learn")
    end

    local interval = 1
    while true do
        -- 红石门控
        while redstoneActive() do
            log("Redstone stop (waiting for signal to clear)...")
            os.pullEvent("redstone")
        end

        -- 学习优先
        pcall(learnRecipe)

        -- 合成
        if recipe then
            local ok, crafted = pcall(craftRound)
            if not ok then
                log("Craft error: " .. tostring(crafted))
                crafted = 0
            end
            if crafted > 0 then
                interval = 1
            else
                interval = 10
            end
        else
            interval = 10
        end

        sleepWatch(interval)
    end
end

-- 崩溃自动重启
while true do
    local ok, err = pcall(run)
    if not ok then
        log("Program error: " .. tostring(err))
        log("Restarting in 5s...")
        sleep(5)
    end
end
