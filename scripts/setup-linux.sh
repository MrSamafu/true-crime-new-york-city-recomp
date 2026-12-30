#!/bin/bash
# Prepare a Linux (Ubuntu 24.04) machine for work on the port.
#   scripts/setup-linux.sh                 packages, SDL3, recompiler and host tests: needs no game files
#   scripts/setup-linux.sh game [disc]     also translate and build the game; disc: ntsc, pal (Fr/Es/It), pal-eu, pal-de
# The game step needs default.xbe from your own disc in the assets folder of that disc (see docs/PREPARATION.md).
set -euo pipefail
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BUILD=$REPO/build
SDL_TAG=release-3.4.16
SDL_PREFIX=$BUILD/deps/sdl3
MODE=${1:-tools}
DISC=${2:-pal}

case "$MODE" in tools|game) ;; *) echo "usage: $0 [game [ntsc|pal|pal-eu|pal-de]]" >&2; exit 2 ;; esac
case "$DISC" in
    ntsc)   ASSETS=assets;        CONFIG=game;        OPTION= ;;
    pal)    ASSETS=assets-pal;    CONFIG=game-pal;    OPTION=-DTCNYC_PAL=ON ;;
    pal-eu) ASSETS=assets-pal-eu; CONFIG=game-pal-eu; OPTION=-DTCNYC_PAL_EU=ON ;;
    pal-de) ASSETS=assets-pal-de; CONFIG=game-pal-de; OPTION=-DTCNYC_PAL_DE=ON ;;
    *) echo "unknown disc '$DISC': use ntsc, pal, pal-eu or pal-de" >&2; exit 2 ;;
esac
XBE=$REPO/$ASSETS/default.xbe
if [ "$MODE" = game ] && [ ! -f "$XBE" ]; then
    echo "Missing $XBE: copy it from your own disc first (docs/PREPARATION.md)." >&2
    exit 1
fi

PACKAGES=(build-essential cmake ninja-build pkg-config git python3 lld libvulkan-dev libshaderc-dev
    libasound2-dev libpulse-dev libudev-dev libx11-dev libxext-dev libxrandr-dev libxi-dev libxcursor-dev
    libxfixes-dev libxss-dev libxtst-dev libxkbcommon-dev libdrm-dev libwayland-dev wayland-protocols
    libdecor-0-dev libegl1-mesa-dev)
MISSING=()
for p in "${PACKAGES[@]}"; do
    [ "$(dpkg-query -W -f='${db:Status-Status}' "$p" 2>/dev/null)" = installed ] || MISSING+=("$p")
done
if [ ${#MISSING[@]} -gt 0 ]; then
    SUDO=; [ "$(id -u)" = 0 ] || SUDO=sudo
    $SUDO apt-get update -qq
    $SUDO apt-get install -y -qq "${MISSING[@]}"
fi

# Ubuntu 24.04 has no libsdl3-dev
if [ ! -f "$SDL_PREFIX/$SDL_TAG.done" ]; then
    SRC=$BUILD/deps/sdl3-src
    [ -d "$SRC/.git" ] || git clone -q --depth 1 --branch "$SDL_TAG" https://github.com/libsdl-org/SDL.git "$SRC"
    cmake -S "$SRC" -B "$BUILD/deps/sdl3-build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DSDL_SHARED=OFF \
        -DSDL_STATIC=ON -DSDL_TEST_LIBRARY=OFF -DCMAKE_INSTALL_PREFIX="$SDL_PREFIX"
    cmake --build "$BUILD/deps/sdl3-build" --parallel
    cmake --install "$BUILD/deps/sdl3-build"
    touch "$SDL_PREFIX/$SDL_TAG.done"
fi

cmake -S "$REPO/platform/host-tools" -B "$BUILD/host-tools" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="$SDL_PREFIX"
cmake --build "$BUILD/host-tools" --parallel
ctest --test-dir "$BUILD/host-tools" --output-on-failure
[ "$MODE" = game ] || { echo "Ready. Recompiler: $BUILD/host-tools/xbe_recomp"; exit 0; }

PARTITIONS=$(sed -n 's/^partitions *= *\([0-9]*\).*/\1/p' "$REPO/config/$CONFIG.toml")
cmake -DRECOMP="$BUILD/host-tools/xbe_recomp" -DGRID_PATCH="$BUILD/host-tools/grid_patch" \
    -DLLD="$(command -v lld-link)" -DREPO="$REPO" -DGEN="$REPO/generated/$CONFIG" -DCONFIG="$CONFIG.toml" \
    -DPARTITIONS="$PARTITIONS" -DXBE="$XBE" -P "$REPO/sdk/cmake/GenerateGuest.cmake"
cmake -S "$REPO/platform/linux" -B "$BUILD/linux-$DISC" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="$SDL_PREFIX" $OPTION
cmake --build "$BUILD/linux-$DISC" --parallel
echo "Built in $BUILD/linux-$DISC"
