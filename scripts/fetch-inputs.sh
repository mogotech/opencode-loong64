#!/bin/bash
# 下载并校验打包所需的输入：Arch Linux loong64 的 opencode 预编译包和 icu 包。
#
# opencode 包提供主程序、TUI 渲染库、补全脚本和许可证；
# icu 包只取其中的 libicudata (ICU 数据库，纯数据、无外部依赖)。
#
# 用法: ./fetch-inputs.sh
set -euo pipefail

here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
# shellcheck source=versions.sh
source "$here/versions.sh"

work="${WORK_DIR:-$(cd "$here/.." && pwd)}"
dl="$work/work/downloads"
unpack="$work/work/unpack"

mkdir -p "$dl" "$unpack"

fetch() { # $1 = 仓库 (core/extra), $2 = 文件名, $3 = sha256
  local repo=$1 file=$2 sha=$3
  local dest="$dl/$file"
  if [[ -f $dest ]] && echo "$sha  $dest" | sha256sum -c --status; then
    echo "==> 已存在且校验通过: $file"
    return
  fi
  local ok=0
  for mirror in "${ARCH_MIRRORS[@]}"; do
    echo "==> 下载 $file"
    echo "    $mirror/$repo/os/loong64/$file"
    if curl -fsSL --retry 2 --connect-timeout 20 -o "$dest.part" \
         "$mirror/$repo/os/loong64/$file"; then
      if echo "$sha  $dest.part" | sha256sum -c --strict >/dev/null; then
        mv "$dest.part" "$dest"; ok=1; break
      fi
      echo "    校验和不匹配，尝试下一个镜像"
    fi
    rm -f "$dest.part"
  done
  [[ $ok == 1 ]] || { echo "下载失败: $file" >&2; exit 1; }
}

fetch extra "opencode-$OPENCODE_PKGVER-$OPENCODE_PKGREL-loong64.pkg.tar.zst" "$OPENCODE_SHA256"
fetch core  "icu-$ICU_PKGVER-$ICU_PKGREL-loong64.pkg.tar.zst"                "$ICU_SHA256"

# ---- 解包 ----
echo "==> 解包到 work/unpack"
rm -rf "$unpack/opencode" "$unpack/icu"
mkdir -p "$unpack/opencode" "$unpack/icu"
tar -xf "$dl/opencode-$OPENCODE_PKGVER-$OPENCODE_PKGREL-loong64.pkg.tar.zst" -C "$unpack/opencode"
tar -xf "$dl/icu-$ICU_PKGVER-$ICU_PKGREL-loong64.pkg.tar.zst" -C "$unpack/icu"

echo
echo "输入已就绪:"
ls -la "$unpack/opencode/usr/bin/opencode" "$unpack/opencode/usr/lib/opencode/libopentui.so" \
       "$unpack/icu/usr/lib/libicudata.so.$ICU_PKGVER"
