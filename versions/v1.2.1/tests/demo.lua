-- Demo: a small, deliberately messy storage wall (used for the README).
local realPrint = print
local mock = dofile(TEST_ROOT .. "/mock_cc.lua")
mock.install()
_G.print = realPrint  -- mock.install() silences print; the demo wants it back
_G.term = nil

_G.SORT_NO_MAIN = true
local src = assert(io.open(SORT_FILE, "r")):read("*a")
local S = assert((loadstring or load)(src, "@sort.lua"))()

mock.reset()
mock.add("chest_0", 27, {
  { slot = 1, name = "minecraft:iron_ingot", count = 40 },
  { slot = 2, name = "minecraft:gold_ingot", count = 12 },
  { slot = 3, name = "minecraft:stone", count = 64 },
})
mock.add("chest_1", 27, {
  { slot = 1, name = "minecraft:iron_ingot", count = 32 },
  { slot = 5, name = "minecraft:diamond", count = 5 },
})
mock.add("chest_2", 27, {
  { slot = 3, name = "minecraft:iron_ingot", count = 7 },
  { slot = 4, name = "minecraft:gold_ingot", count = 20 },
  { slot = 9, name = "minecraft:stone", count = 20 },
})
mock.add("chest_3", 27, {
  { slot = 1, name = "minecraft:dirt", count = 50 },
  { slot = 7, name = "minecraft:iron_ingot", count = 64 },
})
mock.add("chest_4", 27, {})

S.main({ "group", "--yes", "--quiet" })
print("")
print("=== run it again ===")
S.main({ "group", "--yes", "--quiet" })
