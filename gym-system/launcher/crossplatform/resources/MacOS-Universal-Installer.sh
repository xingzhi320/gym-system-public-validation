#!/bin/sh
set -eu

APP_NAME="卓越体能智能管理系统"
MACOS_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RESOURCES=$(CDPATH= cd -- "$MACOS_DIR/../Resources" && pwd)
ARCH=$(uname -m)
OS_VERSION=$(sw_vers -productVersion)
OS_MAJOR=${OS_VERSION%%.*}
[ "$OS_MAJOR" -ge 11 ] 2>/dev/null || { echo "[错误] 需要 macOS 11 或更高版本。" >&2; exit 2; }

case "$ARCH" in
  arm64)
    EXPECTED_PLATFORM="macos-arm64"
    PACKAGE="$RESOURCES/GymSystem-macOS-arm64-Offline.dmg"
    ARCH_LABEL="Apple Silicon" ;;
  x86_64|amd64)
    EXPECTED_PLATFORM="macos-x64"
    PACKAGE="$RESOURCES/GymSystem-macOS-x64-Offline.dmg"
    ARCH_LABEL="Intel" ;;
  *) echo "[错误] 未识别的 Mac 处理器架构：$ARCH" >&2; exit 2 ;;
esac
[ -f "$PACKAGE" ] || { echo "[错误] 安装器缺少 $ARCH_LABEL 离线负载。" >&2; exit 1; }

if [ -n "${GYM_INSTALL_DEST:-}" ]; then
  DEST=$GYM_INSTALL_DEST
elif [ -d "/Applications/GymSystem.app" ] && [ -w "/Applications/GymSystem.app" ]; then
  DEST="/Applications/GymSystem.app"
else
  DEST="$HOME/Applications/GymSystem.app"
fi
case "$DEST" in /|""|"$HOME") echo "[错误] 安装目标不安全。" >&2; exit 2 ;; esac

MOUNT=$(mktemp -d /tmp/GymSystem-mount.XXXXXX)
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/GymSystem-install.XXXXXX")
BACKUP="$STAGE/GymSystem.previous.app"
MOUNTED=false

cleanup() {
  status=$?
  trap - EXIT
  set +e
  if [ "$MOUNTED" = true ]; then hdiutil detach "$MOUNT" >/dev/null 2>&1; fi
  if [ "$status" -ne 0 ] && [ -d "$BACKUP" ] && [ ! -e "$DEST" ]; then mv "$BACKUP" "$DEST" >/dev/null 2>&1; fi
  rm -rf "$MOUNT" "$STAGE"
  if [ "$status" -ne 0 ] && [ "${GYM_INSTALLER_QUIET:-0}" != "1" ] && [ -x /usr/bin/osascript ]; then
    /usr/bin/osascript -e 'display dialog "安装未完成。请确认磁盘空间充足，并关闭正在运行的旧版本后重试。" buttons {"好"} default button 1 with icon stop' >/dev/null 2>&1
  fi
  exit "$status"
}
trap cleanup EXIT

printf '[环境] macOS %s · %s · 自动匹配 %s\n' "$OS_VERSION" "$ARCH" "$ARCH_LABEL"
printf '[1/4] 正在读取离线安装负载，无需联网…\n'
if ! hdiutil attach "$PACKAGE" -nobrowse -readonly -mountpoint "$MOUNT" >/dev/null; then
  echo "[错误] 内置安装负载无法挂载。" >&2
  exit 1
fi
MOUNTED=true
SOURCE_APP="$MOUNT/GymSystem.app"
[ -d "$SOURCE_APP" ] || { echo "[错误] 安装负载结构不完整。" >&2; exit 1; }
grep -F "platform=$EXPECTED_PLATFORM" "$SOURCE_APP/Contents/Resources/app/.gym-system-installation" >/dev/null

printf '[2/4] 正在安装到应用程序目录…\n'
ditto "$SOURCE_APP" "$STAGE/GymSystem.app"
codesign --verify --deep --strict "$STAGE/GymSystem.app" >/dev/null 2>&1
mkdir -p "$(dirname -- "$DEST")"
if [ -x "$DEST/Contents/Resources/app/gym-launcher.sh" ]; then
  GYM_DATA_HOME="${GYM_DATA_HOME:-$HOME/Library/Application Support/GymSystem}" "$DEST/Contents/Resources/app/gym-launcher.sh" stop >/dev/null 2>&1 || true
fi
if [ -e "$DEST" ]; then mv "$DEST" "$BACKUP"; fi
mv "$STAGE/GymSystem.app" "$DEST"
MOUNTED=false
hdiutil detach "$MOUNT" >/dev/null

printf '[3/4] 正在验证已安装的 Java、Node 和业务文件…\n'
GYM_DATA_HOME="${GYM_DATA_HOME:-$HOME/Library/Application Support/GymSystem}" "$DEST/Contents/Resources/app/gym-launcher.sh" diagnose >/dev/null

printf '[4/4] 安装完成：%s\n' "$DEST"
if [ "${GYM_INSTALLER_NO_OPEN:-0}" != "1" ]; then
  /usr/bin/open "$DEST"
elif [ "${GYM_INSTALLER_QUIET:-0}" != "1" ] && [ -x /usr/bin/osascript ]; then
  /usr/bin/osascript -e 'display notification "安装完成，可以开始使用。" with title "卓越体能智能管理系统"' >/dev/null 2>&1 || true
fi
exit 0
