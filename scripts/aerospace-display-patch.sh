#!/usr/bin/env bash
set -euo pipefail

base=fe2dc612e3712514cf0a080643f9c7aa7eaaf6fd
patch=2196908312260cdf07cd1c5e6c9bc3d46be59ce3
version=0.22.2-Beta
app=/Applications/AeroSpace.app
stock="$HOME/.local/state/aerospace/$base.stock"
cli=$(realpath /opt/homebrew/bin/aerospace)

cli_version() {
  "$1" --version 2>/dev/null | sed -n '1s/^aerospace CLI client version: //p'
}

prepare_source() {
  cd "$work"
  curl -fsSL "https://codeload.github.com/nikitabobko/AeroSpace/tar.gz/$base" -o source.tar.gz
  curl -fsSL "https://github.com/maxsloef/AeroSpace/compare/6ed6af62429e8aaec4d3d6516184945e19728fa4..$patch.diff" -o display.diff
  shasum -a 256 -c <<'SUMS'
616c10eba4863a778776ba76a0376eded93924a8e9defde59b8c834dc9b16d9d  source.tar.gz
968ed68a5bb5833a11f01f4736a9f953ee83523815e78011253badec19b99ecf  display.diff
SUMS
  tar -xzf source.tar.gz --strip-components 1
  /usr/bin/patch -p1 <display.diff
  printf '%s\n' "$version" "$base+$patch" "${base:0:7}+${patch:0:7}" >build-info
  export SWIFTPM_MACOS_MIN_DEPLOYMENT_TARGET=13
}

build_app() {
  pins=xcode/AeroSpace.xcodeproj/project.xcworkspace/xcshareddata/swiftpm
  mkdir -p "$pins"
  cp Package.resolved "$pins/"
  nice -n 15 xcrun xcodebuild -quiet -project xcode/AeroSpace.xcodeproj -scheme AeroSpace \
    -configuration Release -destination 'platform=macOS,arch=arm64' -derivedDataPath out \
    -jobs 2 -onlyUsePackageVersionsFromResolvedFile TOOLCHAINS=com.apple.dt.toolchain.XcodeDefault \
    AEROSPACE_CODE_SIGN_IDENTITY=- MARKETING_VERSION="$version" MACOSX_DEPLOYMENT_TARGET=13.0 \
    "AEROSPACE_BUILD_INFO_LDFLAGS=-sectcreate __TEXT __aero_build $PWD/build-info" build
}

build_cli() {
  local args=(build -c release -j 2 --disable-automatic-resolution --product aerospace)
  nice -n 15 swift "${args[@]}" -Xlinker -sectcreate -Xlinker __TEXT \
    -Xlinker __aero_build -Xlinker "$work/build-info"
  next_cli="$(swift "${args[@]}" --show-bin-path)/aerospace"
  codesign --force --sign - "$next_cli"
}

original="$version $base"
patched="$original+$patch"
case ${1:-install} in
  install) expected=$patched ;;
  restore) expected=$original ;;
  *) exit 2 ;;
esac

current=$("$app/Contents/MacOS/AeroSpace" --version)
[[ $current == "$original" || $current == "$patched" ]] || exit 0
current_cli=$(cli_version "$cli")
[[ $current_cli == "$original" || $current_cli == "$patched" ]] || exit 0
[[ $current != "$expected" || $current_cli != "$expected" ]] || exit 0

work=$(mktemp -d)
trap 'cd /; /usr/bin/trash "$work"' EXIT
next=$stock
next_cli=$stock.cli
if [[ $expected == "$patched" ]]; then
  prepare_source
  mkdir -p "${stock%/*}"
  if [[ $current != "$expected" ]]; then
    build_app
    next="$work/out/Build/Products/Release/AeroSpace.app"
    if [[ ! -d $stock ]]; then ditto "$app" "$stock"; fi
    codesign --verify --strict "$stock"
  fi
  if [[ $current_cli != "$expected" ]]; then
    build_cli
    if [[ ! -f $stock.cli ]]; then cp -p "$cli" "$stock.cli"; fi
    codesign --verify --strict "$stock.cli"
  fi
fi

if [[ $current != "$expected" ]]; then
  codesign --verify --strict "$next"
  [[ $("$next/Contents/MacOS/AeroSpace" --version) == "$expected" ]]
fi
if [[ $current_cli != "$expected" ]]; then
  codesign --verify --strict "$next_cli"
  [[ $(cli_version "$next_cli") == "$expected" ]]
  cp -p "$next_cli" "$work/new-cli"
  cp -p "$cli" "$work/old-cli"
fi
[[ $("$app/Contents/MacOS/AeroSpace" --version) == "$current" ]]
[[ $(realpath /opt/homebrew/bin/aerospace) == "$cli" && $(cli_version "$cli") == "$current_cli" ]]

if [[ $current != "$expected" ]] && pgrep -qx AeroSpace; then
  osascript -e 'tell application "AeroSpace" to quit'
  for _ in {1..50}; do
    pgrep -qx AeroSpace || break
    sleep 0.1
  done
  if pgrep -qx AeroSpace; then
    echo 'Quit AeroSpace and try again.' >&2
    exit 1
  fi
fi
if [[ $current_cli != "$expected" ]]; then mv -f "$work/new-cli" "$cli"; fi
if [[ $current == "$expected" ]]; then exit 0; fi
previous="$work/replaced.app"
if ! mv "$app" "$previous" || ! ditto "$next" "$app" || ! codesign --verify --strict "$app" || ! open -g "$app"; then
  if [[ -f $work/old-cli ]]; then mv -f "$work/old-cli" "$cli"; fi
  if [[ -d $previous ]]; then
    if [[ -d $app ]]; then mv "$app" "$work/failed.app"; fi
    mv "$previous" "$app"
  fi
  open -g "$app"
  exit 1
fi
