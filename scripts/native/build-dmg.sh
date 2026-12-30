#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' native/Info.plist)"
# 默认打通用包以同时支持 Apple 芯片与 Intel Mac；本地快速验证可设 PACER_UNIVERSAL=0。
universal="${PACER_UNIVERSAL:-1}"
case "$universal" in
    1) arch_suffix="universal" ;;
    0) arch_suffix="$(uname -m)" ;;
    *) echo "Invalid PACER_UNIVERSAL value: $universal (expected 0 or 1)" >&2; exit 2 ;;
esac
name="HerdrPulse-$version-$arch_suffix.dmg"
output="$PWD/output/releases/$version/local"
scratch="$(mktemp -d /private/tmp/herdrpulse-dmg.XXXXXX)"
app="$scratch/HerdrPulse.app"
python="${PACER_DMG_PYTHON:-/private/tmp/codex-pacer-dmg-tools/bin/python}"
if [[ ! -x "$python" ]]; then
    echo "Set PACER_DMG_PYTHON or install the DMG tools as described in docs/releasing.md." >&2
    exit 1
fi
PACER_UNIVERSAL="$universal" bash scripts/native/build-island.sh "$app"
"$python" scripts/release/package-dmg.py "$app" "$scratch/$name"
mount="$scratch/mount"
mkdir "$mount"
hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$mount" "$scratch/$name" >/dev/null
trap 'hdiutil detach "$mount" >/dev/null' EXIT
[[ "$(readlink "$mount/Applications")" == /Applications ]]
codesign --verify --strict --deep "$mount/HerdrPulse.app"
cmp "$app/Contents/MacOS/HerdrPulse" "$mount/HerdrPulse.app/Contents/MacOS/HerdrPulse"
# 模拟拖入应用程序，卸载后再运行，避免执行中的映射占用磁盘映像。
installed="$scratch/Applications/HerdrPulse.app"
ditto "$mount/HerdrPulse.app" "$installed"
hdiutil detach "$mount" >/dev/null
trap - EXIT
codesign --verify --strict --deep "$installed"
"$installed/Contents/MacOS/HerdrPulse" --verify-resources
mkdir -p "$output"
mv "$scratch/$name" "$output/$name"
(cd "$output" && shasum -a 256 "$name" > "$name.sha256")
echo "DMG: $output/$name"
