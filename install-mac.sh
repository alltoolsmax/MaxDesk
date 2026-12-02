#!/bin/bash
# Cài MaxDesk trên macOS bằng 1 lệnh trong Terminal (không bị Gatekeeper chặn lần mở đầu):
#   curl -fsSL https://raw.githubusercontent.com/alltoolsmax/MaxDesk/main/install-mac.sh | bash
set -e
if [ "$(uname -m)" = "arm64" ]; then F=MaxDesk-macOS-AppleSilicon.dmg; else F=MaxDesk-macOS-Intel.dmg; fi
URL="https://github.com/alltoolsmax/MaxDesk/releases/download/nightly/$F"
T="$(mktemp -d)"; trap 'hdiutil detach -quiet "$T/mnt" 2>/dev/null; rm -rf "$T"' EXIT
echo "Đang tải $F ..."
curl -fL --progress-bar -o "$T/MaxDesk.dmg" "$URL"
mkdir "$T/mnt"; hdiutil attach -nobrowse -quiet -mountpoint "$T/mnt" "$T/MaxDesk.dmg"
osascript -e 'quit app "MaxDesk"' >/dev/null 2>&1 || true
sleep 1
S=""; [ -w /Applications ] || S="sudo"
[ -n "$S" ] && echo "Cần mật khẩu máy Mac để chép vào thư mục Applications:"
$S rm -rf /Applications/MaxDesk.app
$S ditto "$T/mnt/MaxDesk.app" /Applications/MaxDesk.app
$S xattr -dr com.apple.quarantine /Applications/MaxDesk.app 2>/dev/null || true
echo "Đã cài MaxDesk vào Applications. Đang mở..."
open /Applications/MaxDesk.app
