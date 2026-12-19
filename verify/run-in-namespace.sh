#!/bin/bash
# 在私有挂载命名空间里验证 deb：让机器"看起来"真的装好了这个包，然后运行它。
#
# 本机的 /usr 是只读的（磐石系统），无法真的 dpkg -i。做法：
#   1. 事先用 dpkg --root 把 deb 解到一个假根目录 ($V/root)
#   2. 在本脚本里 (由 unshare -Urm 启动) 用 tmpfs 重建 /usr/lib 和 /usr/bin：
#      把真实目录的每个顶层条目 rbind 进来，再叠加包里的文件
#   3. 把重建的目录 rbind 回 /usr/lib、/usr/bin
# 所有挂载在脚本退出时消失，不影响真实系统。
#
# 用法: unshare -Urm bash run-in-namespace.sh <verify-dir>
set -e
V="$1"

prep() { # $1 = 真实目录, $2 = 挂载点 (scratch 里的 tmpfs), $3... = 不镜像的真实子目录 (由假根里的版本替代)
  local real=$1 mnt=$2 skip=""
  shift 2
  for s in "$@"; do skip="$skip|$s"; done
  mkdir -p "$mnt"; mount -t tmpfs tmpfs "$mnt"
  for c in "$real"/* "$real"/.[!.]*; do
    [ -e "$c" ] || [ -L "$c" ] || continue
    cb=$(basename "$c")
    case "|$cb" in "$skip") continue ;; esac   # 真实系统上已装了旧版时，跳过它，用假根里的新版
    if [ -L "$c" ]; then cp --no-preserve=ownership -P "$c" "$mnt/$cb"   # 符号链接原样保留
    elif [ -d "$c" ]; then mkdir -p "$mnt/$cb"; mount --rbind "$c" "$mnt/$cb"
    else cp --no-preserve=ownership "$c" "$mnt/$cb"; fi
  done
}

S=$V/scratch; rm -rf "$S"; mkdir -p "$S"
prep /usr/lib "$S/lib" opencode
prep /usr/bin "$S/bin" opencode
# 叠加包的文件 (opencode 来自本项目；ripgrep 等依赖按假根里实际有的内容叠加)
cp -r --no-preserve=ownership "$V/root/usr/lib/opencode" "$S/lib/opencode"
for f in "$V"/root/usr/bin/*; do cp --no-preserve=ownership "$f" "$S/bin/$(basename "$f")"; done

# rbind 而不是 bind：非递归的 bind 不会带上子挂载
mount --rbind "$S/lib" /usr/lib
mount --rbind "$S/bin" /usr/bin

echo "[inside] /usr/lib/opencode: $(ls /usr/lib/opencode | tr '\n' ' ')"
echo "[inside] system libs reachable: $(test -e /usr/lib/loongarch64-linux-gnu/libc.so.6 && echo yes || echo NO)"
echo "[inside] commands on PATH: opencode=$(command -v opencode || echo MISSING) rg=$(command -v rg || echo MISSING)"
echo "[inside] opencode --version -> $(/usr/bin/opencode --version)"

cd "$V/proj"
echo "[inside] starting TUI..."
CAPTURE="$V/capture.bin" SECS="${SECS:-15}" python3 "$V/tui-verify.py" /usr/bin/opencode
echo "[inside] rendered rows: $(strings -n 6 "$V/capture.bin" | grep -cE '^\[48;2;')"
echo "[inside] renderer load errors: $(strings -n 8 "$V/capture.bin" | grep -ciE 'does not exist|OpenTUI native library|error while loading')"
echo "[inside] visible text: $(python3 "$V/visible-text.py" "$V/capture.bin")"
pkill -x opencode-bin 2>/dev/null || true
sleep 1
echo "[inside] leftover processes: $(pgrep -xc opencode-bin || true)"
