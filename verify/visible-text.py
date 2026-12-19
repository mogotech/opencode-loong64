#!/usr/bin/env python3
"""从 TUI 的捕获输出里提取可读文字，用来确认界面真的画出来了。"""
import re
import sys

data = open(sys.argv[1], "rb").read()
# 去掉 ANSI 转义序列 (CSI / OSC / DCS)，保留可见字符
text = re.sub(rb"\x1b\[[0-9;?]*[ -/]*[@-~]", b"", data)
text = re.sub(rb"\x1b\][^\x07\x1b]*(\x07|\x1b\\)", b"", text)
text = re.sub(rb"\x1b[()][A-Z0-9]", b"", text)
text = re.sub(rb"\x1b[>=]", b"", text)
text = re.sub(rb"\x1bP.*?\x1b\\", b"", text, flags=re.S)
text = re.sub(rb"\x1b.", b"", text)
words = sorted(set(w.decode() for w in re.findall(rb"[A-Za-z][A-Za-z0-9_.:/ -]{3,40}", text)))
print(", ".join(words[:30]))
