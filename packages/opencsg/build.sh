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

OPENCSG_VER="1.8.2"
OPENCSG_TAG="opencsg-1-8-2-release"
PREFIX="${PKG_DIR}/.opt/opencsg"
if [ ! -f "${PREFIX}/include/opencsg.h" ] && [ ! -f "/usr/include/opencsg.h" ] && [ ! -f "/opt/homebrew/include/opencsg.h" ]; then
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TMP_DIR"' EXIT
    echo "[opencsg] Downloading & building OpenCSG ${OPENCSG_VER} into ${PREFIX}..."
    curl -fsSL "https://github.com/floriankirsch/OpenCSG/archive/refs/tags/${OPENCSG_TAG}.tar.gz" | tar -xz -C "${TMP_DIR}" --strip-components=1
    mkdir -p "${TMP_DIR}/obj" "${PREFIX}/lib" "${PREFIX}/include"
    SRCS=(src/area.cpp src/batch.cpp src/channelManager.cpp src/context.cpp src/frameBufferObjectExt.cpp src/occlusionQuery.cpp src/opencsgRender.cpp src/primitive.cpp src/primitiveHelper.cpp src/renderGoldfeather.cpp src/renderSCS.cpp src/scissorMemo.cpp src/settings.cpp src/glad/src/gl.c)
    OBJS=()
    for s in "${SRCS[@]}"; do
        o="${TMP_DIR}/obj/$(basename "${s%.*}").o"
        OBJS+=("$o")
        "$CXX" -O3 -fPIC -I"${TMP_DIR}/include" -I"${TMP_DIR}/src" -I"${TMP_DIR}/src/glad/include" -c "${TMP_DIR}/${s}" -o "$o"
    done
    GL_LIB=$([ "$UNAME_S" = "Darwin" ] && echo "-framework OpenGL" || echo "-lGL")
    # shellcheck disable=SC2086
    "$CXX" $SHARED_FLAGS "${OBJS[@]}" $GL_LIB -o "${PREFIX}/lib/libopencsg.so"
    cp "${TMP_DIR}/include/opencsg.h" "${PREFIX}/include/opencsg.h"
fi
if [ -f "${PREFIX}/include/opencsg.h" ]; then
    CSG_FLAGS="-isystem ${PREFIX}/include -L${PREFIX}/lib -Wl,-rpath,${PREFIX}/lib -lopencsg"
else
    CSG_FLAGS="-lopencsg"
fi
if command -v pkg-config >/dev/null 2>&1 && pkg-config --exists Qt6OpenGLWidgets; then
    QT_CFLAGS="$(pkg-config --cflags Qt6OpenGLWidgets Qt6OpenGL Qt6Widgets)"
    QT_LIBS="$(pkg-config --libs Qt6OpenGLWidgets Qt6OpenGL Qt6Widgets)"
else
    QT_INC=""
    for d in /usr/include/x86_64-linux-gnu/qt6 /usr/include/aarch64-linux-gnu/qt6 /usr/include/qt6; do
        [ -d "$d/QtOpenGLWidgets" ] && QT_INC="$d" && break
    done
    [ -n "$QT_INC" ] || { echo "Error: Qt6OpenGLWidgets headers not found. Run './lipip install opencsg --sys-deps'." >&2; exit 1; }
    QT_CFLAGS="-isystem $QT_INC -isystem $QT_INC/QtCore -isystem $QT_INC/QtGui -isystem $QT_INC/QtWidgets -isystem $QT_INC/QtOpenGL -isystem $QT_INC/QtOpenGLWidgets"
    QT_LIBS="-lQt6OpenGLWidgets -lQt6OpenGL -lQt6Widgets -lQt6Gui -lQt6Core"
fi
GL_LIB=$([ "$UNAME_S" = "Darwin" ] && echo "-framework OpenGL" || echo "-lGL")
echo "[opencsg] Compiling build/liblitorch_opencsg.so..."
# shellcheck disable=SC2086
"$CXX" $CXXFLAGS $SHARED_FLAGS $CORE_INC -Inative $TORCH_INC $QT_CFLAGS native/opencsg_ext.cpp $TORCH_LD $TORCH_LIBS $QT_LIBS $CSG_FLAGS $GL_LIB -o build/liblitorch_opencsg.so
