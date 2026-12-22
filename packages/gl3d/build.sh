#!/usr/bin/env bash
set -euo pipefail
PKG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PKG_DIR"
mkdir -p build

LITORCH_ROOT="${LITORCH_ROOT:-$(cd "$PKG_DIR/../.." && pwd)}"
LITORCH_INCLUDE_DIR="${LITORCH_INCLUDE_DIR:-$LITORCH_ROOT/include}"
LITORCH_SRC_DIR="${LITORCH_SRC_DIR:-$LITORCH_ROOT/src}"
LITORCH_TORCH_PREFIX="${LITORCH_TORCH_PREFIX:-}"
LITORCH_CXX_STD="${LITORCH_CXX_STD:-c++20}"
LITORCH_CXX11_ABI="${LITORCH_CXX11_ABI:-1}"

UNAME_S="$(uname -s)"
CXX="${CXX:-$([ "$UNAME_S" = "Darwin" ] && echo clang++ || echo g++)}"
if [ "$UNAME_S" = "Darwin" ]; then
    SHARED_FLAGS="-dynamiclib -undefined dynamic_lookup"
    TORCH_RPATH="-Wl,-rpath,$LITORCH_TORCH_PREFIX/lib"
else
    SHARED_FLAGS="-shared"
    TORCH_RPATH="-Wl,-rpath,$LITORCH_TORCH_PREFIX/lib"
fi

CXXFLAGS="-std=${LITORCH_CXX_STD} -O3 -fPIC -D_GLIBCXX_USE_CXX11_ABI=${LITORCH_CXX11_ABI}"
CORE_INC="-I${LITORCH_SRC_DIR} -I${LITORCH_INCLUDE_DIR}"
TORCH_INC=""
TORCH_LD=""
TORCH_LIBS=""
if [ -n "$LITORCH_TORCH_PREFIX" ] && [ -d "$LITORCH_TORCH_PREFIX/include" ]; then
    TORCH_INC="-isystem ${LITORCH_TORCH_PREFIX}/include -isystem ${LITORCH_TORCH_PREFIX}/include/torch/csrc/api/include"
    TORCH_LD="-L${LITORCH_TORCH_PREFIX}/lib ${TORCH_RPATH}"
    TORCH_LIBS="-ltorch -ltorch_cpu -lc10"
fi

if command -v pkg-config >/dev/null 2>&1 && pkg-config --exists Qt6OpenGLWidgets; then
    QT_CFLAGS="$(pkg-config --cflags Qt6OpenGLWidgets Qt6OpenGL Qt6Widgets)"
    QT_LIBS="$(pkg-config --libs Qt6OpenGLWidgets Qt6OpenGL Qt6Widgets)"
elif [ "$UNAME_S" = "Darwin" ]; then
    QT_PREFIX="${QT6_PREFIX:-$(brew --prefix qt@6 2>/dev/null || echo /opt/homebrew/opt/qt@6)}"
    QT_CFLAGS="-F${QT_PREFIX}/lib -isystem ${QT_PREFIX}/include -isystem ${QT_PREFIX}/lib/QtOpenGLWidgets.framework/Headers -isystem ${QT_PREFIX}/lib/QtOpenGL.framework/Headers -isystem ${QT_PREFIX}/lib/QtWidgets.framework/Headers -isystem ${QT_PREFIX}/lib/QtGui.framework/Headers -isystem ${QT_PREFIX}/lib/QtCore.framework/Headers"
    QT_LIBS="-F${QT_PREFIX}/lib -Wl,-rpath,${QT_PREFIX}/lib -framework QtOpenGLWidgets -framework QtOpenGL -framework QtWidgets -framework QtGui -framework QtCore -framework OpenGL"
else
    QT_INC=""
    for d in /usr/include/x86_64-linux-gnu/qt6 /usr/include/aarch64-linux-gnu/qt6 /usr/include/qt6; do
        [ -d "$d/QtOpenGLWidgets" ] && QT_INC="$d" && break
    done
    [ -n "$QT_INC" ] || { echo "Error: Qt6OpenGLWidgets headers not found. Run './lipip install gl3d --sys-deps'." >&2; exit 1; }
    QT_CFLAGS="-isystem $QT_INC -isystem $QT_INC/QtCore -isystem $QT_INC/QtGui -isystem $QT_INC/QtWidgets -isystem $QT_INC/QtOpenGL -isystem $QT_INC/QtOpenGLWidgets"
    QT_LIBS="-lQt6OpenGLWidgets -lQt6OpenGL -lQt6Widgets -lQt6Gui -lQt6Core"
fi
echo "[gl3d] Compiling build/liblitorch_gl3d.so..."
# shellcheck disable=SC2086
"$CXX" $CXXFLAGS $SHARED_FLAGS $CORE_INC -Inative $TORCH_INC $QT_CFLAGS native/gl3d_qt.cpp $QT_LIBS -o build/liblitorch_gl3d.so
