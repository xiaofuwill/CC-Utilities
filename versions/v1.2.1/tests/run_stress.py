import os, shutil, sys

mod = __import__("lupa.lua54", fromlist=["LuaRuntime"])
lua = mod.LuaRuntime()
g = lua.globals(); g.TEST_ROOT = ".."; g.SORT_FILE = "sort_under_test.lua"
tmp = "tests/_tmp_stress"
os.makedirs(tmp, exist_ok=True)
for f in os.listdir(tmp):
    os.remove(os.path.join(tmp, f))
shutil.copyfile("sort.lua", os.path.join(tmp, "sort_under_test.lua"))
os.chdir(tmp)
try:
    lua.eval("function(p) return assert(loadfile(p))() end")("../stress.lua")
finally:
    lua.eval("io.stdout:flush()")
    sys.stdout.flush()
