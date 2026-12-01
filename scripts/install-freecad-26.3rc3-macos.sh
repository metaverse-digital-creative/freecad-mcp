#!/bin/bash
set -euo pipefail

if [ "$(uname -s)" != Darwin ] || [ "$(uname -m)" != arm64 ]; then
  printf '%s\n' '請在 Apple Silicon Mac 的原生 Terminal 執行。' >&2
  exit 1
fi
rc_os_version=$(sw_vers -productVersion)
if [ "${rc_os_version%%.*}" -lt 15 ]; then
  printf '%s\n' '此安裝檔需要 macOS 15 或更新版本。' >&2
  exit 1
fi

rc_root="$HOME/work/freecad-rd"
rc_app="$rc_root/apps/FreeCAD-26.3-RC3.app"
rc_dmg="$rc_root/downloads/FreeCAD_26.3rc3-macOS15-arm64.dmg"
rc_url='https://github.com/FreeCAD/FreeCAD/releases/download/26.3rc3/FreeCAD_26.3rc3-macOS15-arm64.dmg'
rc_sha='763fde63828840d2a75dea99abdee1d8f487cbf152f335c34a54b15981940af3'

if [ -e "$rc_app" ] || [ -L "$rc_app" ]; then
  printf '目標已存在，不覆寫：%s\n' "$rc_app" >&2
  exit 1
fi
mkdir -p "$rc_root/apps" "$rc_root/downloads"

if [ ! -f "$rc_dmg" ]; then
  curl --fail --location --connect-timeout 15 --output "$rc_dmg.part" "$rc_url"
  mv "$rc_dmg.part" "$rc_dmg"
fi
printf '%s  %s\n' "$rc_sha" "$rc_dmg" | shasum -a 256 -c -

rc_mount=$(mktemp -d "$rc_root/.rc3-mount.XXXXXX")
rc_cleanup() {
  hdiutil detach "$rc_mount" >/dev/null 2>&1 || true
  rmdir "$rc_mount" >/dev/null 2>&1 || true
}
trap rc_cleanup EXIT
hdiutil attach -readonly -nobrowse -mountpoint "$rc_mount" "$rc_dmg"

rc_apps=("$rc_mount"/*.app)
if [ "${#rc_apps[@]}" -ne 1 ] || [ ! -d "${rc_apps[0]}" ]; then
  printf '%s\n' 'DMG 內找不到唯一的 app；停止安裝。' >&2
  exit 1
fi
test -x "${rc_apps[0]}/Contents/MacOS/FreeCAD"
ditto "${rc_apps[0]}" "$rc_app"
test -x "$rc_app/Contents/MacOS/FreeCAD"

printf '\nRC3 官方下載檔 checksum 已通過。安裝位置：\n%s\n' "$rc_app"
printf 'App metadata version: '
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$rc_app/Contents/Info.plist"
printf '%s\n' '安裝複製完成；實際啟動與 App.Version() 尚待驗證。'
