#!/usr/bin/env bash
# 检查发布包中的输入源标识、名称、通用二进制和签名，不安装到系统。
set -euo pipefail
pkg=${1:?用法：macos/check-basic-package.sh 安装包.pkg}
work=$(mktemp -d "${TMPDIR:-/tmp}/basicwowtype-check.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
pkgutil --expand-full "$pkg" "$work/expanded"
app=$(find "$work/expanded" -type d -name BasicWowType.app -print -quit)
[[ -n "$app" ]] || { echo '安装包中缺少 BasicWowType.app' >&2; exit 1; }
bin="$app/Contents/MacOS/WowType"
archs=$(lipo -archs "$bin")
expected=${WOWTYPE_MACOS_ARCHS:-arm64 x86_64}
if [[ $expected == arm64 ]]; then
  [[ $archs == arm64 ]] && grep -q 'hostArchitectures="arm64"' "$work/expanded/Distribution" || exit 1
fi
for arch in $expected; do
  [[ " $archs " == *" $arch "* ]] || { echo "安装包缺少 $arch 架构" >&2; exit 1; }
done
codesign --verify --strict "$app"
python3 - "$app" <<'PY'
import plistlib, sys
from pathlib import Path
app = Path(sys.argv[1])
with (app / 'Contents/Info.plist').open('rb') as f:
    info = plistlib.load(f)
bundle = 'com.withqq.inputmethod.BasicWowType'
assert '.inputmethod.' in bundle
assert info['CFBundleIdentifier'] == bundle
assert info['CFBundleName'] == info['CFBundleDisplayName'] == 'BasicWowType'
modes = info['ComponentInputModeDict']
assert modes['tsVisibleInputModeOrderedArrayKey'] == [bundle + '.Hans']
assert modes['tsInputModeListKey'][bundle + '.Hans']['TISInputSourceID'] == bundle + '.Hans'
for locale in ('zh-Hans', 'en'):
    text = (app / 'Contents/Resources' / (locale + '.lproj') / 'InfoPlist.strings').read_text()
    assert f'"{bundle}.Hans" = "BasicWowType";' in text
print('输入源名称和标识正确')
PY
# Intel 构建机不能运行纯 arm64 产物，架构、签名和输入源检查仍须通过。
if [[ $archs == arm64 && $(uname -m) == x86_64 ]]; then
  echo 'Intel 主机无法执行 arm64 自检，请在 Apple Silicon 上复验安装包。'
else
  WOWTYPE_DATA_DIR="$work/user-data" "$bin" --selftest
fi
codesign --verify --strict "$app"
echo "BasicWowType 安装包检查通过（${archs}）"
