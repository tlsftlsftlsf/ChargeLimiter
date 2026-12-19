#!/bin/bash
set -e

# ==============================================================================
# ChargeLimiter Dopamine RootHide 打包脚本
# 包架构: iphoneos-arm64e (RootHide 标准架构)
# 二进制架构: arm64 (兼容 iPhone X / A11 及 A12+, iOS 16.7.x)
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${SCRIPT_DIR}/packages"
BUILD_TMP="/tmp/cl_roothide_build"
CONTROL_FILE="${SCRIPT_DIR}/ChargeLimiter/Package_roothide/DEBIAN/control"

DEB_VERSION=$(grep -i '^Version:' "${CONTROL_FILE}" | head -n 1 | sed 's/^[^:]*:[[:space:]]*//' | tr -d '\r')
DEB_ARCH=$(grep -i '^Architecture:' "${CONTROL_FILE}" | head -n 1 | sed 's/^[^:]*:[[:space:]]*//' | tr -d '\r')

if [ -z "${DEB_VERSION}" ] || [ -z "${DEB_ARCH}" ]; then
    echo "错误: 无法从 ${CONTROL_FILE} 读取 Version 或 Architecture！"
    exit 1
fi

mkdir -p "${OUTPUT_DIR}"
rm -rf "${BUILD_TMP}"
mkdir -p "${BUILD_TMP}/Applications"
mkdir -p "${BUILD_TMP}/Library/LaunchDaemons"
mkdir -p "${BUILD_TMP}/DEBIAN"

INPUT_DEB="$1"

if [ -z "${INPUT_DEB}" ]; then
    # 仅匹配上游官方 arm64 输入包，避免误将输出产物当成输入包
    LOCAL_DEB=$(ls "${OUTPUT_DIR}"/*ChargeLimiter_1.7_iphoneos-arm64.deb 2>/dev/null | head -n 1 || true)
    if [ -n "${LOCAL_DEB}" ] && [ -f "${LOCAL_DEB}" ]; then
        INPUT_DEB="${LOCAL_DEB}"
    else
        echo "未指定输入 DEB 文件，正在下载官方最新的 ChargeLimiter_1.7_iphoneos-arm64.deb..."
        INPUT_DEB="/tmp/ChargeLimiter_1.7_iphoneos-arm64.deb"
        curl -sL "https://github.com/lich4/ChargeLimiter/releases/download/1.7/ChargeLimiter_1.7_iphoneos-arm64.deb" -o "${INPUT_DEB}"
    fi
fi

echo "正在解析输入包: ${INPUT_DEB}..."
UNPACK_DIR="/tmp/cl_deb_unpack"
rm -rf "${UNPACK_DIR}"
mkdir -p "${UNPACK_DIR}"
dpkg-deb -R "${INPUT_DEB}" "${UNPACK_DIR}"

# 1. 复制 App 主体到 RootHide 根目录 /Applications/
if [ -d "${UNPACK_DIR}/var/jb/Applications/ChargeLimiter.app" ]; then
    echo "正在从 /var/jb/Applications 迁移应用文件..."
    cp -a "${UNPACK_DIR}/var/jb/Applications/ChargeLimiter.app" "${BUILD_TMP}/Applications/"
elif [ -d "${UNPACK_DIR}/Applications/ChargeLimiter.app" ]; then
    echo "正在从 /Applications 迁移应用文件..."
    cp -a "${UNPACK_DIR}/Applications/ChargeLimiter.app" "${BUILD_TMP}/Applications/"
else
    echo "错误: 未找到 ChargeLimiter.app！"
    exit 1
fi

# 校验包内可执行文件包含 arm64 架构（确保 iPhone X / A11 可运行）
for BIN_NAME in ChargeLimiter ChargeLimiterDaemon; do
    BIN_PATH="${BUILD_TMP}/Applications/ChargeLimiter.app/${BIN_NAME}"
    if [ ! -f "${BIN_PATH}" ]; then
        echo "错误: 未找到二进制文件 ${BIN_PATH}！"
        exit 1
    fi
    BIN_INFO=$(file "${BIN_PATH}")
    echo "校验二进制: ${BIN_INFO}"
    if ! echo "${BIN_INFO}" | grep -q "arm64"; then
        echo "错误: ${BIN_NAME} 不包含 arm64 Mach-O 架构！"
        exit 1
    fi
done

# 2. 复制并应用 RootHide 专属配置
echo "正在应用 RootHide 专属文件与 LaunchDaemons 配置..."
cp -rf "${SCRIPT_DIR}/ChargeLimiter/Package_roothide/Library" "${BUILD_TMP}/"
cp -rf "${SCRIPT_DIR}/ChargeLimiter/Package_roothide/DEBIAN" "${BUILD_TMP}/"

# 确保脚本权限
chmod 755 "${BUILD_TMP}/DEBIAN/postinst"
chmod 755 "${BUILD_TMP}/DEBIAN/prerm"
chmod +s "${BUILD_TMP}/Applications/ChargeLimiter.app/ChargeLimiterDaemon"

TARGET_DEB="${OUTPUT_DIR}/ChargeLimiter_${DEB_VERSION}_${DEB_ARCH}.deb"

echo "正在打包 RootHide DEB: ${TARGET_DEB}..."
dpkg-deb -b -Zgzip -z9 --root-owner-group "${BUILD_TMP}" "${TARGET_DEB}"

echo "=========================================================="
echo "打包成功！"
echo "产物路径: ${TARGET_DEB}"
echo "文件大小: $(du -h "${TARGET_DEB}" | cut -f1)"
echo "包架构: ${DEB_ARCH} (RootHide 标准架构) / 二进制架构: arm64 (兼容 iPhone X A11 及 A12+)"
echo "=========================================================="

# 清理临时文件
rm -rf "${BUILD_TMP}" "${UNPACK_DIR}"
