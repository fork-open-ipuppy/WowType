#!/usr/bin/env bash
# 构建 BasicWowType macOS 通用安装包；不会安装或启动输入法。
# 用法：macos/build-basic.sh [数据目录] [输出目录]
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname) == Darwin ]] || { echo '只能在 macOS 上打包' >&2; exit 1; }

out=${2:-dist/macos-basic}
mkdir -p "$out"
out=$(cd "$out" && pwd)
base=$(sed -n 's/^version = "\(.*\)"/\1/p' core/Cargo.toml | head -1)
if [[ -n ${WOWTYPE_VERSION:-} ]]; then
  version=$WOWTYPE_VERSION
else
  prefix="$base.$(date +%Y%m%d)"
  sequence=1
  while [[ -e "$out/BasicWowType-$prefix.$sequence-macos.pkg" ]]; do
    sequence=$((sequence + 1))
  done
  version="$prefix.$sequence"
fi
[[ $version =~ ^[0-9]+(\.[0-9]+)*$ ]] || { echo 'WOWTYPE_VERSION 只能包含数字和点' >&2; exit 1; }
pkg="$out/BasicWowType-$version-macos.pkg"
[[ ! -e $pkg ]] || { echo "安装包已存在：$pkg" >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/basicwowtype-build.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

if [[ -n ${1:-} ]]; then
  data=$1
else
  # 正式安装包的资源包含完整许可证和来源；用户自己的五笔词库不进入安装包。
  resources="$HOME/Library/Input Methods/WowType.app/Contents/Resources"
  [[ -d $resources ]] || { echo '找不到正式版资源；请传入词库数据目录' >&2; exit 1; }
  data="$work/data"
  mkdir -p "$data"
  for name in lexicon.tsv english.txt wubi86.tsv words.lm nnlm.bin; do
    [[ ! -f "$resources/$name" ]] || cp "$resources/$name" "$data/$name"
  done
  for name in LICENSE SOURCE.txt VERSION MANIFEST WUBI-LICENSE WUBI-AUTHORS WUBI-SOURCE.txt; do
    [[ ! -f "$resources/DATA-$name" ]] || cp "$resources/DATA-$name" "$data/$name"
  done
  [[ ! -f "$data/MANIFEST" ]] || mv "$data/MANIFEST" "$data/DATA-MANIFEST"
fi
for name in lexicon.tsv english.txt wubi86.tsv WUBI-LICENSE WUBI-AUTHORS WUBI-SOURCE.txt; do
  [[ -f "$data/$name" ]] || { echo "缺少数据文件 $data/$name" >&2; exit 1; }
done
archs=${WOWTYPE_MACOS_ARCHS:-arm64 x86_64}
WOWTYPE_VERSION="$version" WOWTYPE_MACOS_ARCHS="$archs" macos/build.sh "$data" "$work/build"

app="$work/root/BasicWowType.app"
mkdir -p "$work/root"
ditto "$work/build/WowType.app" "$app"
# 从上游配置生成独立输入源 ID；输入方案在设置中切换。
plutil -convert binary1 "$app/Contents/Info.plist"
python3 - "$app" <<'PY'
import plistlib, sys
from pathlib import Path
app = Path(sys.argv[1])
path = app / 'Contents/Info.plist'
with path.open('rb') as f:
    info = plistlib.load(f)
old = 'io.github.gloridust.inputmethod.WowType'
# macOS 根据 bundle ID 中的 inputmethod 识别输入法；缺少它可能不会登记输入源。
new = 'com.withqq.inputmethod.BasicWowType'
def replace(value):
    if isinstance(value, str): return value.replace(old, new)
    if isinstance(value, list): return [replace(item) for item in value]
    if isinstance(value, dict): return {replace(k): replace(v) for k, v in value.items()}
    return value
info = replace(info)
info['CFBundleName'] = info['CFBundleDisplayName'] = 'BasicWowType'
modes = info['ComponentInputModeDict']
hans = new + '.Hans'
modes['tsVisibleInputModeOrderedArrayKey'] = [hans]
with path.open('wb') as f:
    plistlib.dump(info, f, sort_keys=False)
for path in (app / 'Contents/Resources').glob('*.lproj/InfoPlist.strings'):
    text = path.read_text().replace(old, new).replace('"WowType";', '"BasicWowType";')
    text = text.replace('"WowType 拼音"', '"BasicWowType"').replace('"WowType Pinyin"', '"BasicWowType"')
    path.write_text(text)
PY
xattr -cr "$app"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
pkgbuild --analyze --root "$work/root" "$work/component.plist" >/dev/null
plutil -replace 0.BundleIsRelocatable -bool NO "$work/component.plist"
plutil -replace 0.BundleIsVersionChecked -bool NO "$work/component.plist"
pkgbuild --quiet --root "$work/root" --component-plist "$work/component.plist" \
  --identifier com.withqq.inputmethod.BasicWowType.pkg --version "$version" \
  --install-location '/Library/Input Methods' --scripts macos/pkg/basic-scripts "$work/BasicWowType-component.pkg"
sed -e "s/@VERSION@/$version/g" \
    -e 's/WowType-component.pkg/BasicWowType-component.pkg/g' \
    -e 's/io.github.gloridust.inputmethod.WowType.pkg/com.withqq.inputmethod.BasicWowType.pkg/g' \
    -e 's/<title>WowType /<title>BasicWowType /' \
    -e 's/title="WowType"/title="BasicWowType"/' macos/pkg/distribution.xml > "$work/distribution.xml"
if [[ "$archs" == arm64 ]]; then
  sed -i '' 's/hostArchitectures="arm64,x86_64"/hostArchitectures="arm64"/' "$work/distribution.xml"
fi
cp -R macos/pkg/resources "$work/resources"
python3 - "$work/resources" <<'PY'
import sys
from pathlib import Path
for path in Path(sys.argv[1]).rglob('*.html'):
    path.write_text(path.read_text().replace('WowType', 'BasicWowType'))
PY
productbuild --quiet --distribution "$work/distribution.xml" --package-path "$work" \
  --resources "$work/resources" "$pkg"
echo "安装包：$pkg"
echo "版本：${version}；架构：${archs}；未签署开发者证书或公证"
