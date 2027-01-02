#!/bin/sh
# Builds ../plugins/realstuntz_fov.asi (Windows x64) with MinGW-w64 and tests it. Usage: plugin/build.sh path/to/VISE   (the test needs Wine on Linux)
set -e
cd "$(dirname "$0")"
inc="$1/sdk/include"
out="${TMPDIR:-/tmp}/realstuntz-test-plugin.exe"
x86_64-w64-mingw32-g++ -std=c++20 -O2 -Wall -Wextra -Werror -s -shared -static -Wl,--no-insert-timestamp -I"$inc" realstuntz_fov.cpp -o ../plugins/realstuntz_fov.asi -lhid -lsetupapi
x86_64-w64-mingw32-g++ -std=c++20 -O1 -static -I"$inc" test_plugin.cpp -o "$out"
env -u TMPDIR WINEDEBUG=-all "${WINE:-wine}" "$out" ../plugins/realstuntz_fov.asi
rm -f "$out"
