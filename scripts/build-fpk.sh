#!/bin/bash
# 飞牛NAS 风扇控制器 — 使用官方 fnpack 打包
# 用法: bash scripts/build-fpk.sh [源码目录] [fnpack build 参数]
# 本地调试: bash scripts/build-fpk.sh src --nosign
# 输出: build/fan-control-{version}.fpk

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="${1:-${SCRIPT_DIR}/../src}"
if [ "$#" -gt 0 ]; then
    shift
fi
OUTPUT_DIR="${OUTPUT_DIR:-${SCRIPT_DIR}/../build}"
FNPACK_BIN="${FNPACK_BIN:-fnpack}"

if ! FNPACK_BIN="$(command -v "$FNPACK_BIN")"; then
    echo "错误: 未找到 fnpack，请安装官方工具或通过 FNPACK_BIN 指定路径。" >&2
    exit 1
fi
FNPACK_BIN="$(cd "$(dirname "$FNPACK_BIN")" && pwd)/$(basename "$FNPACK_BIN")"
SRC_DIR="$(cd "$SRC_DIR" && pwd)"
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"

# 在临时副本中设置生命周期脚本权限，不改写源码。
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/fan-control-fpk.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT
mkdir "$BUILD_DIR/src"
tar -C "$SRC_DIR" --exclude=__pycache__ --exclude='*.pyc' \
    --exclude='*.pyo' --exclude=.DS_Store -cf - . |
    tar -C "$BUILD_DIR/src" -xf -
chmod +x "$BUILD_DIR/src/cmd/"*

APPNAME="$(awk -F= '/^appname[[:space:]]*=/ {gsub(/[[:space:]]/, "", $2); print $2; exit}' "$BUILD_DIR/src/manifest")"
VERSION="$(awk -F= '/^version[[:space:]]*=/ {gsub(/[[:space:]]/, "", $2); print $2; exit}' "$BUILD_DIR/src/manifest")"

echo "使用 fnpack 打包 ${APPNAME} ${VERSION}..."
(
    cd "$BUILD_DIR"
    "$FNPACK_BIN" build --directory "$BUILD_DIR/src" "$@"
)

FPK_PATH="$OUTPUT_DIR/${APPNAME}-${VERSION}.fpk"
mv "$BUILD_DIR/${APPNAME}.fpk" "$FPK_PATH"
echo "打包完成: $FPK_PATH"
