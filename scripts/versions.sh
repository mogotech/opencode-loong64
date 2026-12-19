# 所有脚本共用的版本与校验和。
#
# 升级到新版本时：改这里的版本号，并把 Arch loong64 仓库数据库 (%SHA256SUM%) 里的
# 新校验和填进来。校验和可在镜像上的 extra.db / core.db 中查到：
#   tar -xOf extra.db 'opencode-<ver>-<rel>-loong64/desc' | grep -A1 '^%SHA256SUM%'

# Arch loong64 的 opencode 预编译包
OPENCODE_PKGVER=2.5.1
OPENCODE_PKGREL=1
OPENCODE_SHA256=212e360b9a5725375e076b9758bf23a7881a79612c179269dfe1a031727705d3

# Deepin 打包修订号 (deb 版本为 <OPENCODE_PKGVER>-deepin<N>)
DEBIAN_PKGREL=1

# Arch loong64 的 icu 包：只取 libicudata (ICU 数据库)
ICU_PKGVER=78.3
ICU_PKGREL=1
ICU_SHA256=e06f90b310e8cc9ae2b51fa94bc4b6efc6cf9e2e93161b278d7c75909d760cf3

# ICU 源码：使用 Debian 的原始源码包 (GitHub release 的大文件下载不稳定)。
# 校验和与 Debian 的 icu_78.3-2.dsc 中 Checksums-Sha256 一致。
ICU_SRC_SHA256=3a2e7a47604ba702f345878308e6fefeca612ee895cf4a5f222e7955fabfe0c0
ICU_SRC_URL="http://deb.debian.org/debian/pool/main/i/icu/icu_${ICU_PKGVER}.orig.tar.gz"

# Arch Linux loong64 镜像，按顺序尝试。
ARCH_MIRRORS=(
  https://mirrors.wsyu.edu.cn/loongarch/archlinux
  https://mirrors.pku.edu.cn/loongarch-lcpu/archlinux
  https://mirrors.nju.edu.cn/loongarch/archlinux
  https://mirror.iscas.ac.cn/loongarch/archlinux
  https://loongarchlinux.lcpu.dev/loongarch/archlinux
)
