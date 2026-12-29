#!/bin/bash
set -euo pipefail
task_root="$(cd "$(dirname "$0")/../.." && pwd)"
task_build="$(mktemp -d /private/tmp/codex-pacer-build.XXXXXX)"
task_app="${1:-$task_build/HerdrPulse.app}"
task_identity="${2:--}"
mkdir -p "$task_build/native" "$task_app/Contents/MacOS" "$task_app/Contents/Resources" "$task_app/Contents/Frameworks"
source "$task_root/scripts/native/swiftpm-environment.sh"
rsync -a --exclude=.build --exclude=.swiftpm "$task_root/native/" "$task_build/native/"
task_flags=("${task_swift_flags[@]}" -c release)
task_universal="${PACER_UNIVERSAL:-0}"
case "$task_universal" in
    0|1) ;;
    *) echo "Invalid PACER_UNIVERSAL value: $task_universal (expected 0 or 1)" >&2; exit 2 ;;
esac
if [[ "$task_universal" == 1 ]]; then
    # 分别构建 arm64 与 x86_64 再用 lipo 合并，仅安装 Command Line Tools 时无需依赖 xcbuild。
    task_arm64_flags=("${task_flags[@]}" --arch arm64)
    task_x86_64_flags=()
    for task_flag in "${task_flags[@]}"; do
        if [[ "$task_flag" == "$task_build/.build" ]]; then
            task_x86_64_flags+=("$task_build/.build-x86_64")
        else
            task_x86_64_flags+=("$task_flag")
        fi
    done
    task_x86_64_flags+=(--arch x86_64)
    swift build "${task_arm64_flags[@]}"
    swift build "${task_x86_64_flags[@]}"
    task_arm64_bin="$(swift build "${task_arm64_flags[@]}" --show-bin-path)"
    task_x86_64_bin="$(swift build "${task_x86_64_flags[@]}" --show-bin-path)"
    lipo -create "$task_arm64_bin/CodexPacerIsland" "$task_x86_64_bin/CodexPacerIsland" -output "$task_app/Contents/MacOS/HerdrPulse"
    lipo -create "$task_arm64_bin/PacerRelaunch" "$task_x86_64_bin/PacerRelaunch" -output "$task_app/Contents/MacOS/PacerRelaunch"
    task_bin="$task_arm64_bin"
else
    swift build "${task_flags[@]}"
    task_bin="$(swift build "${task_flags[@]}" --show-bin-path)"
    cp -X "$task_bin/CodexPacerIsland" "$task_app/Contents/MacOS/HerdrPulse"
    cp -X "$task_bin/PacerRelaunch" "$task_app/Contents/MacOS/PacerRelaunch"
fi
ditto --norsrc --noextattr "$task_bin/CodexPacerIsland_PacerCore.bundle" "$task_app/Contents/Resources/CodexPacerIsland_PacerCore.bundle"
cp -X "$task_root/native/Resources/HerdrPulse.icns" "$task_app/Contents/Resources/HerdrPulse.icns"
cp -X "$task_root/native/Resources/Sparkle-LICENSE.txt" "$task_app/Contents/Resources/Sparkle-LICENSE.txt"
cp -X "$task_root/native/Sources/CZstd/LICENSE" "$task_app/Contents/Resources/Zstandard-LICENSE.txt"
cp -X "$task_root/native/Info.plist" "$task_app/Contents/Info.plist"
if [[ "$task_universal" == 1 ]]; then
    for task_executable in HerdrPulse PacerRelaunch; do
        task_architectures=" $(lipo -archs "$task_app/Contents/MacOS/$task_executable") "
        for task_arch in arm64 x86_64; do
            [[ "$task_architectures" == *" $task_arch "* ]] || { echo "Missing $task_executable architecture: $task_arch" >&2; exit 1; }
        done
    done
fi
task_resources="$task_app/Contents/Resources/CodexPacerIsland_PacerCore.bundle"
if [[ -d "$task_resources/Contents/Resources" ]]; then
    task_resources="$task_resources/Contents/Resources"
fi
for task_language in en zh-Hans; do
    [[ -f "$task_resources/$task_language.lproj/Localizable.strings" ]] \
        || { echo "Missing localization: $task_language" >&2; exit 1; }
done
python3 "$task_root/scripts/native/embed-sparkle.py" "$task_build/.build/artifacts" "$task_app" "$task_identity"
if [[ "$task_identity" == - ]]; then
    codesign --force --sign - "$task_app/Contents/MacOS/PacerRelaunch"
    codesign --force --sign - "$task_app"
else
    codesign --force --sign "$task_identity" --options runtime --timestamp "$task_app/Contents/MacOS/PacerRelaunch"
    codesign --force --sign "$task_identity" --options runtime --timestamp "$task_app"
fi
codesign --verify --deep --strict "$task_app"
"$task_app/Contents/MacOS/HerdrPulse" --verify-resources
printf 'App: %s\nBuild directory: %s\nSparkle tools: %s\n' "$task_app" "$task_build" "$task_build/.build/artifacts/sparkle/Sparkle/bin"
