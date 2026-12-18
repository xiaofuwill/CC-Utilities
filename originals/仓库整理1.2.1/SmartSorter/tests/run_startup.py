import os, shutil, sys
for ver in ("lua51", "lua54"):
    mod = __import__("lupa." + ver, fromlist=["LuaRuntime"])
    lua = mod.LuaRuntime()
    print("===== %s =====" % ver)
    tmp = "tests/_tmp_startup_" + ver
    os.makedirs(tmp, exist_ok=True)
    for f in os.listdir(tmp):
        os.remove(os.path.join(tmp, f))
    shutil.copyfile("startup.lua", os.path.join(tmp, "startup_under_test.lua"))
    os.chdir(tmp)
    try:
        g = lua.globals()
        g.TEST_ROOT = ".."
        g.STARTUP_FILE = "startup_under_test.lua"
        g.STARTUP_NO_MAIN = True
        lua.eval("function(p) return assert(loadfile(p))() end")("../startup_spec.lua")
        lua.eval("io.stdout:flush()")
        sys.stdout.flush()
    finally:
        os.chdir("../..")
