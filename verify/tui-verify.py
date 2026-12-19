#!/usr/bin/env python3
"""在伪终端里启动 opencode 的 TUI，回应它发出的终端查询，让它真正开始渲染，
然后通过 /proc/<pid>/maps 确认进程加载了哪些文件。

用法: CAPTURE=<输出文件> SECS=<秒数> tui-verify.py <要运行的命令...>
"""
import fcntl
import glob
import os
import pty
import re
import select
import signal
import struct
import termios
import time

cmd = os.sys.argv[1:]
out = os.environ["CAPTURE"]
secs = float(os.environ.get("SECS", "15"))

pid, fd = pty.fork()
if pid == 0:
    os.environ.update(TERM="xterm-256color", COLUMNS="120", LINES="40")
    os.execvp(cmd[0], cmd)

fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 120, 0, 0))

buf = b""
cursor_reports = 0
t0 = time.time()
while time.time() - t0 < secs:
    ready, _, _ = select.select([fd], [], [], 0.3)
    if not ready:
        continue
    try:
        data = os.read(fd, 65536)
    except OSError:
        break
    if not data:
        break
    buf += data
    # OpenTUI 启动时会探测终端能力；不回应它会一直等待
    if b"\x1b[6n" in data and cursor_reports < 40:
        os.write(fd, b"\x1b[1;1R")
        cursor_reports += 1
    if b"\x1b[c" in data:
        os.write(fd, b"\x1b[?62;22c")
    for m in re.finditer(rb"\x1b\[\?(\d+)(;\d+)*\$p", data):
        os.write(fd, b"\x1b[?" + m.group(1) + b";1$y")
    if b"_Gi=31337" in data:
        os.write(fd, b"\x1b_Gi=31337;OK\x1b\\")

with open(out, "wb") as f:
    f.write(buf)
print("captured %d bytes" % len(buf))


def mapped_files(p):
    try:
        with open("/proc/%d/maps" % p) as f:
            return f.read()
    except OSError:
        return ""


pids = {pid}
for d in glob.glob("/proc/[0-9]*"):
    try:
        with open(d + "/comm") as f:
            if f.read().strip() in ("opencode-bin", "opencode"):
                pids.add(int(d.rsplit("/", 1)[1]))
    except OSError:
        pass

text = "".join(mapped_files(p) for p in pids)
rows = sorted(set(re.findall(r"/\S+/(?:opencode-bin|libopentui\.so|libicu\w+\.so[\d.]*)$", text, re.M)))
print("processes inspected: %d" % len(pids))
print("files mapped from package install paths:")
for r in rows:
    print("  ", r)

os.write(fd, b"\x03")
time.sleep(1)
try:
    os.kill(pid, signal.SIGKILL)
except OSError:
    pass
try:
    os.waitpid(pid, 0)
except ChildProcessError:
    pass
