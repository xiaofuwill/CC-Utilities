#!/usr/bin/env python3
"""Run smart-sorter/tests/harness.lua against sort.lua using lupa.

Usage:  python tests/run_tests.py [path/to/sort.lua]

Requires:  pip install lupa

The suite is executed twice: under Lua 5.1 (the dialect ComputerCraft ships) and
Lua 5.4 (a stricter modern parser).  The Lua runtime cannot open paths containing
non-ASCII characters on Windows, so sort.lua is copied into an ASCII scratch
directory and addressed with relative paths only.
"""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SORT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(ROOT, "sort.lua")
VERSIONS = ("lua51", "lua54")
STALE = ("sort_config.lua", "sort_homes.lua", "sort_report.txt")


def run_one(version, sort_src):
    mod = __import__("lupa." + version, fromlist=["LuaRuntime"])
    lua = mod.LuaRuntime()
    g = lua.globals()
    g.TEST_ROOT = ".."
    g.SORT_FILE = "sort_under_test.lua"

    tmp = os.path.join(HERE, "_tmp_run_" + version)
    os.makedirs(tmp, exist_ok=True)
    for name in STALE:
        path = os.path.join(tmp, name)
        if os.path.exists(path):
            os.remove(path)
    shutil.copyfile(sort_src, os.path.join(tmp, "sort_under_test.lua"))

    saved = os.getcwd()
    os.chdir(tmp)
    try:
        chunk = lua.eval("function(path) return assert(loadfile(path))() end")
        try:
            chunk("../harness.lua")
        except Exception as exc:  # lupa raises its own LuaError subclass per runtime
            print("[%s] LUA ERROR: %s" % (version, exc), file=sys.stderr)
            return 1, 0, str(exc)
        passed = int(g.TEST_PASS or 0)
        failed = int(g.TEST_FAIL or 0)
        return passed, failed, None
    finally:
        os.chdir(saved)


def main() -> int:
    if not os.path.isfile(SORT):
        print("sort.lua not found: %s" % SORT, file=sys.stderr)
        return 2
    bad = 0
    for version in VERSIONS:
        print("=== %s ===" % version)
        passed, failed, err = run_one(version, SORT)
        print("[%s] %d passed, %d failed" % (version, passed, failed))
        if err or failed:
            bad += 1
    print("")
    if bad:
        print("RESULT: FAILED in %d Lua version(s)" % bad)
        return 1
    print("RESULT: ALL TESTS PASSED (Lua 5.1 + Lua 5.4)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
