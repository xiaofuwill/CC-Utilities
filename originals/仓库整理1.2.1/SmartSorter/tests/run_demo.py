import os, shutil, sys

mod = __import__("lupa.lua54", fromlist=["LuaRuntime"])
lua = mod.LuaRuntime()
g = lua.globals(); g.TEST_ROOT = ".."; g.SORT_FILE = "sort_under_test.lua"
tmp = "tests/_tmp_run_lua54"
for f in ("sort_config.lua", "sort_homes.lua", "sort_report.txt"):
    p = os.path.join(tmp, f)
    if os.path.exists(p):
        os.remove(p)
shutil.copyfile("sort.lua", os.path.join(tmp, "sort_under_test.lua"))
os.chdir(tmp)
try:
    lua.eval("function(p) return assert(loadfile(p))() end")("../demo.lua")
finally:
    lua.eval("io.stdout:flush()")
    sys.stdout.flush()
