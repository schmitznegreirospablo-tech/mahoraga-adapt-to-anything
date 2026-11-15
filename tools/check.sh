#!/bin/sh
# Every check that runs without the game: generator preflight, Lua syntax, Lua unit tests. Run from the repo root.
G="C:/Program Files (x86)/Steam/steamapps/common/Noita"
out=$(powershell -NoProfile -ExecutionPolicy Bypass -File tools/gen.ps1 2>&1); echo "$out" | tail -4
echo "$out" | grep -q "^GENERATED" || { echo "CHECK FAILED: gen"; exit 1; }
out=$(tools/luacheck.exe "$G" mod/mahoraga); echo "$out" | tail -3
echo "$out" | grep -q "lua syntax ok" || { echo "CHECK FAILED: luacheck"; exit 1; }
tools/luatest.exe "$G" tests
