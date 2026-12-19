#!/bin/bash
# 从源码编译 ICU 78.3 的运行库 (libicuuc / libicui18n)，供 build-deb.sh 使用。
#
# 为什么需要自己编译：
#   Arch loong64 的 opencode 链接的是 ICU 78，而 Deepin 25 自带 ICU 74。
#   Arch 的 ICU 78 包由 GCC 14 编译，需要 libstdc++ 的 CXXABI_1.3.15；
#   Deepin 25 的 libstdc++ (GCC 13.2) 最高只到 CXXABI_1.3.14，无法加载。
#   因此在 Deepin 25 自带的工具链上重新编译，产物只依赖系统已有的 ABI 版本。
#
# 数据库 libicudata 不在这里构建：ICU 在 --disable-tools 时不会打包数据，
# 只会生成一个空的存根。真正的数据库由 fetch-inputs.sh 从 Arch 的 icu 包获取
# (纯数据，没有任何外部依赖，可以直接使用)。
#
# 用法: ./build-icu.sh            (产物安装到 work/icu78/ 下)
set -euo pipefail

here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
# shellcheck source=versions.sh
source "$here/versions.sh"

work="${WORK_DIR:-$(cd "$here/.." && pwd)}"
dl="$work/work/downloads"
build="$work/work/build/icu"
prefix="$work/work/icu78"

command -v g++ >/dev/null || { echo "需要 g++ (sudo apt install g++)" >&2; exit 1; }
command -v make >/dev/null || { echo "需要 make (sudo apt install make)" >&2; exit 1; }

mkdir -p "$dl" "$build"
archive="$dl/icu_${ICU_PKGVER}.orig.tar.gz"

# ---- 下载并校验源码 ----
if [[ ! -f $archive ]] || ! echo "$ICU_SRC_SHA256  $archive" | sha256sum -c --status; then
  echo "==> 下载 ICU $ICU_PKGVER 源码"
  rm -f "$archive.part"
  curl -fsSL --retry 3 -o "$archive.part" "$ICU_SRC_URL"
  echo "$ICU_SRC_SHA256  $archive.part" | sha256sum -c --strict
  mv "$archive.part" "$archive"
fi

# ---- 解包 / 配置 / 编译 / 安装 ----
echo "==> 解包源码"
rm -rf "$build/src"
mkdir -p "$build/src"
tar -xzf "$archive" -C "$build/src"
srcdir="$build/src/icu/source"

echo "==> 配置 (prefix=$prefix)"
( cd "$srcdir" && ./runConfigureICU Linux --prefix="$prefix" \
    --disable-tests --disable-samples --disable-extras --disable-layoutex --disable-tools ) \
    > "$build/configure.log" 2>&1 || { tail -30 "$build/configure.log"; exit 1; }

echo "==> 编译 ($(nproc) 线程)"
make -C "$srcdir" -j"$(nproc)" > "$build/make.log" 2>&1 \
  || { tail -40 "$build/make.log"; exit 1; }

echo "==> 安装到 $prefix"
rm -rf "$prefix"
make -C "$srcdir" install > "$build/install.log" 2>&1 \
  || { tail -30 "$build/install.log"; exit 1; }

# ---- 校验 ----
for lib in libicuuc.so.${ICU_PKGVER} libicui18n.so.${ICU_PKGVER}; do
  [[ -f $prefix/lib/$lib ]] || { echo "缺少产物: $prefix/lib/$lib" >&2; exit 1; }
done
echo
echo "ICU $ICU_PKGVER 运行库已安装到 $prefix/lib:"
ls -la "$prefix/lib"/libicu{uc,i18n}.so.${ICU_PKGVER}
