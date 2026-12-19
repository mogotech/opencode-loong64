#!/bin/bash
# 把 Arch Linux loong64 的 opencode 预编译包重新打包为 Deepin 25 (loong64) 可安装的 deb。
# 运行前需先执行 fetch-inputs.sh 和 build-icu.sh。
#
# 设计要点：
#   - 主程序使用未改动的 Arch 原件。它写死了从 /usr/lib/opencode/libopentui.so 加载
#     TUI 渲染库，deb 正好把渲染库装到这个路径，所以不需要修补二进制。
#   - Deepin 25 自带 ICU 74，主程序却链接 ICU 78，所以随包自带 ICU 78 运行库，
#     由启动脚本 /usr/bin/opencode 通过 LD_LIBRARY_PATH 加载。
#
# 用法: ./build-deb.sh            (产物在 dist/ 下)
set -euo pipefail

PKGNAME=opencode
ARCH=loong64

here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
# shellcheck source=versions.sh
source "$here/versions.sh"

repo=$(cd "$here/.." && pwd)
work="$repo/work"
unpack="$work/unpack"
icu_local="$work/icu78/lib"
icu_arch="$unpack/icu/usr/lib"
src="$unpack/opencode"
out="$repo/dist"
root="$work/pkg-root"

VERSION="$OPENCODE_PKGVER-deepin$DEBIAN_PKGREL"

for f in "$src/usr/bin/opencode" "$src/usr/lib/opencode/libopentui.so" \
         "$src/usr/share/licenses/opencode/LICENSE" \
         "$icu_local/libicuuc.so.$ICU_PKGVER" "$icu_local/libicui18n.so.$ICU_PKGVER" \
         "$icu_arch/libicudata.so.$ICU_PKGVER"; do
  [[ -f $f ]] || { echo "缺少输入文件: $f" >&2; echo "请先运行 fetch-inputs.sh 和 build-icu.sh" >&2; exit 1; }
done
command -v dpkg-deb >/dev/null || { echo "需要 dpkg-deb (apt install dpkg)" >&2; exit 1; }

# ---- 组装包目录 ----
echo "==> 组装包目录"
rm -rf "$root"
mkdir -p "$root/DEBIAN" "$root/usr/bin" "$root/usr/lib/$PKGNAME/icu" \
         "$root/usr/share/doc/$PKGNAME" "$root/usr/share/licenses/$PKGNAME" \
         "$root/usr/share/bash-completion/completions" \
         "$root/usr/share/fish/vendor_completions.d" \
         "$root/usr/share/zsh/site-functions" \
         "$root/usr/share/man/man1"

# 主程序与渲染库 (Arch 原件，不做修改)
install -m755 "$src/usr/bin/opencode"               "$root/usr/lib/$PKGNAME/opencode-bin"
install -m755 "$src/usr/lib/opencode/libopentui.so" "$root/usr/lib/$PKGNAME/libopentui.so"

# ICU 78 运行库 (带 SONAME 链接)
install -m644 "$icu_local/libicuuc.so.$ICU_PKGVER"    "$root/usr/lib/$PKGNAME/icu/libicuuc.so.$ICU_PKGVER"
install -m644 "$icu_local/libicui18n.so.$ICU_PKGVER"  "$root/usr/lib/$PKGNAME/icu/libicui18n.so.$ICU_PKGVER"
install -m644 "$icu_arch/libicudata.so.$ICU_PKGVER"   "$root/usr/lib/$PKGNAME/icu/libicudata.so.$ICU_PKGVER"
for n in libicuuc libicui18n libicudata; do
  ln -s "$n.so.$ICU_PKGVER" "$root/usr/lib/$PKGNAME/icu/$n.so.${ICU_PKGVER%.*}"
done

# 启动脚本
install -m755 "$here/../packaging/opencode.launcher" "$root/usr/bin/opencode"

# 补全、文档、许可证
install -m644 "$src/usr/share/bash-completion/completions/opencode"    "$root/usr/share/bash-completion/completions/opencode"
install -m644 "$src/usr/share/fish/vendor_completions.d/opencode.fish" "$root/usr/share/fish/vendor_completions.d/opencode.fish"
install -m644 "$src/usr/share/zsh/site-functions/_opencode"             "$root/usr/share/zsh/site-functions/_opencode"
install -m644 "$here/../packaging/copyright"      "$root/usr/share/doc/$PKGNAME/copyright"
install -m644 "$here/../packaging/README.Debian"  "$root/usr/share/doc/$PKGNAME/README.Debian"
install -m644 "$here/../packaging/opencode.1"     "$root/usr/share/man/man1/opencode.1"
gzip -9n "$root/usr/share/man/man1/opencode.1"
install -m644 "$src/usr/share/licenses/opencode/LICENSE" "$root/usr/share/licenses/$PKGNAME/MIT-opencode.txt"

# ---- 元数据 ----
installed_size=$(( ($(du -sb "$root" | cut -f1) + 1023) / 1024 ))
sed -e "s/@@VERSION@@/$VERSION/" -e "s/@@ARCH@@/$ARCH/" -e "s/@@INSTALLED_SIZE@@/$installed_size/" \
    "$here/../packaging/control.in" > "$root/DEBIAN/control"
( cd "$root" && find . -type f ! -path './DEBIAN/*' -printf '%P\0' | LC_ALL=C sort -z | xargs -0 md5sum > "DEBIAN/md5sums" )

# ---- 构建 ----
echo "==> 构建 deb"
mkdir -p "$out"
deb="$out/${PKGNAME}_${VERSION}_${ARCH}.deb"
rm -f "$deb" "$out/SHA256SUMS"
dpkg-deb --root-owner-group --build -Zxz "$root" "$deb"
( cd "$out" && sha256sum "${PKGNAME}_${VERSION}_${ARCH}.deb" > SHA256SUMS )

echo
echo "已生成: $deb"
ls -la "$out"
