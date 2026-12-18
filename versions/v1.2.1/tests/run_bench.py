#!/usr/bin/env python3
"""Run smart-sorter/tests/benchmark.lua against sort.lua using lupa.

Usage:  python tests/run_bench.py [lua51|lua54|lua55]

Mirrors run_tests.py: the Lua runtime cannot open non-ASCII paths on Windows, so
sort.lua is copied into an ASCII scratch directory and addressed relatively.
"""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
VERSION = sys.argv[1] if len(sys.argv) > 1 else "lua54"
STALE = ("sort_config.lua", "sort_homes.lua", "sort_report.txt", "sort_debug.txt")


def main() -> int:
    mod = __import__("lupa." + VERSION, fromlist=["LuaRuntime"])
    lua = mod.LuaRuntime()
    g = lua.globals()
    g.TEST_ROOT = ".."
    g.SORT_FILE = "sort_under_test.lua"

    tmp = os.path.join(HERE, "_tmp_run_" + VERSION)
    os.makedirs(tmp, exist_ok=True)
    for name in STALE:
        path = os.path.join(tmp, name)
        if os.path.exists(path):
            os.remove(path)
    shutil.copyfile(os.path.join(ROOT, "sort.lua"), os.path.join(tmp, "sort_under_test.lua"))
    # benchmark.lua dofile()s TEST_ROOT/mock_cc.lua, which resolves to tests/.
    saved = os.getcwd()
    os.chdir(tmp)
    try:
        chunk = lua.eval("function(path) return assert(loadfile(path))() end")
        chunk("../benchmark.lua")
    finally:
        os.chdir(saved)
    return 0


if __name__ == "__main__":
    sys.exit(main())
