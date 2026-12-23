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

DEST="${PKG_DIR}/.opt/cgal"
CGAL_PREFIX=""
for d in "$DEST" "${LITORCH_ROOT}/.opt/cgal" /opt/homebrew /usr/local /usr; do
    [ -f "$d/include/CGAL/version.h" ] && CGAL_PREFIX="$d" && break
done
if [ -z "$CGAL_PREFIX" ]; then
    echo "Error: CGAL headers not found." >&2
    echo "Install them with './lipip install cgal --sys-deps', or directly via your OS package manager:" >&2
    echo "  Ubuntu/Debian: sudo apt-get install -y libcgal-dev libeigen3-dev libgmp-dev libmpfr-dev" >&2
    echo "  macOS:         brew install cgal eigen gmp mpfr" >&2
    echo "  Fedora:        sudo dnf install -y CGAL-devel eigen3-devel gmp-devel mpfr-devel" >&2
    echo "  Arch Linux:    sudo pacman -S --needed cgal eigen gmp mpfr" >&2
    exit 1
fi
CGAL_INC=""
CGAL_LD=""
if [ "$CGAL_PREFIX" != "/usr" ] && [ "$CGAL_PREFIX" != "/usr/local" ]; then
    CGAL_INC="-isystem ${CGAL_PREFIX}/include -isystem ${CGAL_PREFIX}/include/eigen3"
    CGAL_LD="-L${CGAL_PREFIX}/lib -Wl,-rpath,${CGAL_PREFIX}/lib"
else
    CGAL_INC="-isystem ${CGAL_PREFIX}/include/eigen3"
fi
CXXFLAGS_O2="${CXXFLAGS//-O3/-O2}"
echo "[cgal] Compiling build/liblitorch_cgal.so..."
# shellcheck disable=SC2086
"$CXX" $CXXFLAGS_O2 $SHARED_FLAGS $CORE_INC $TORCH_INC $CGAL_INC native/cgal_ext.cpp $TORCH_LD $CGAL_LD $TORCH_LIBS -lgmp -lmpfr -o build/liblitorch_cgal.so
