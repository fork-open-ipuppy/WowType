#!/usr/bin/env bash
# 构建独立的 macOS 开发版安装包；不会安装或启动输入法。
# 用法：macos/build-dev.sh [数据目录] [输出目录]
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname) == Darwin ]] || { echo '只能在 macOS 上打包' >&2; exit 1; }

out=${2:-dist/macos-dev}
mkdir -p "$out"
out=$(cd "$out" && pwd)
base=$(sed -n 's/^version = "\(.*\)"/\1/p' core/Cargo.toml | head -1)
if [[ -n ${WOWTYPE_VERSION:-} ]]; then
  version=$WOWTYPE_VERSION
else
  prefix="$base.$(date +%Y%m%d)"
  sequence=1
  while [[ -e "$out/WowType-Dev-$prefix.$sequence-macos.pkg" ]]; do
    sequence=$((sequence + 1))
  done
  version="$prefix.$sequence"
fi
[[ $version =~ ^[0-9]+(\.[0-9]+)*$ ]] || { echo 'WOWTYPE_VERSION 只能包含数字和点' >&2; exit 1; }
pkg="$out/WowType-Dev-$version-macos.pkg"
[[ ! -e $pkg ]] || { echo "安装包已存在：$pkg" >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/wowtype-dev-build.XXXXXXXX")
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
archs=${WOWTYPE_MACOS_ARCHS:-$(uname -m)}
WOWTYPE_VERSION="$version" WOWTYPE_MACOS_ARCHS="$archs" macos/build.sh "$data" "$work/build"

app="$work/root/WowType Dev.app"
mkdir -p "$work/root"
ditto "$work/build/WowType.app" "$app"
# 从仓库的正式版配置生成独立开发版 ID；同时保留已使用的 Hans 和 Wubi 输入源。
plutil -convert binary1 "$app/Contents/Info.plist"
python3 - "$app" <<'PY'
import copy, plistlib, sys
from pathlib import Path
app = Path(sys.argv[1])
path = app / 'Contents/Info.plist'
with path.open('rb') as f:
    info = plistlib.load(f)
old = 'io.github.gloridust.inputmethod.WowType'
new = old + '.Dev'
def replace(value):
    if isinstance(value, str): return value.replace(old, new)
    if isinstance(value, list): return [replace(item) for item in value]
    if isinstance(value, dict): return {replace(k): replace(v) for k, v in value.items()}
    return value
info = replace(info)
info['CFBundleName'] = info['CFBundleDisplayName'] = 'WowType Dev'
modes = info['ComponentInputModeDict']
hans = new + '.Hans'
wubi = new + '.Wubi'
modes['tsInputModeListKey'][wubi] = copy.deepcopy(modes['tsInputModeListKey'][hans])
modes['tsInputModeListKey'][wubi]['TISInputSourceID'] = wubi
modes['tsVisibleInputModeOrderedArrayKey'] = [hans, wubi]
with path.open('wb') as f:
    plistlib.dump(info, f, sort_keys=False)
for path in (app / 'Contents/Resources').glob('*.lproj/InfoPlist.strings'):
    text = path.read_text().replace(old, new).replace('"WowType";', '"WowType Dev";')
    text = text.replace('"WowType 拼音"', '"WowType Dev 拼音"').replace('"WowType Pinyin"', '"WowType Dev Pinyin"')
    text += '\n"' + wubi + '" = "WowType Dev 五笔";\n'
    path.write_text(text)
PY
xattr -cr "$app"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
pkgbuild --analyze --root "$work/root" "$work/component.plist" >/dev/null
plutil -replace 0.BundleIsRelocatable -bool NO "$work/component.plist"
plutil -replace 0.BundleIsVersionChecked -bool NO "$work/component.plist"
pkgbuild --quiet --root "$work/root" --component-plist "$work/component.plist" \
  --identifier io.github.gloridust.inputmethod.WowType.Dev.pkg --version "$version" \
  --install-location '/Library/Input Methods' --scripts macos/pkg/dev-scripts "$work/WowType-Dev-component.pkg"
sed -e "s/@VERSION@/$version/g" \
    -e 's/WowType-component.pkg/WowType-Dev-component.pkg/g' \
    -e 's/io.github.gloridust.inputmethod.WowType.pkg/io.github.gloridust.inputmethod.WowType.Dev.pkg/g' \
    -e 's/<title>WowType /<title>WowType Dev /' \
    -e 's/title="WowType"/title="WowType Dev"/' macos/pkg/distribution.xml > "$work/distribution.xml"
productbuild --quiet --distribution "$work/distribution.xml" --package-path "$work" \
  --resources macos/pkg/resources "$pkg"
echo "开发包：$pkg"
echo "版本：${version}；架构：${archs}；未签署开发者证书或公证"
