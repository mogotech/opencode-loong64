# 验证 deb

这组脚本回答一个问题：**这个 deb 装上之后真的能跑吗？**

Deepin 25 的磐石系统里 `/usr` 是只读的，没法真的 `dpkg -i` 来试。这里用两种办法绕开，
都不改动真实系统。

## 1. 解包到假根目录

`dpkg --root` 本来就支持把包装到任意目录：

```bash
V=../verify-work          # 任意可写目录
mkdir -p $V/root $V/admindir
dpkg --force-not-root --root=$V/root --admindir=$V/admindir \
    --log=$V/dpkg.log -i dist/opencode_<版本>_loong64.deb
```

输出里出现“依赖关系问题 - 仍未被配置”是正常的：假根的数据库里没有 `libc6` 等依赖包的记录。
状态显示 `install ok unpacked` 即表示解包成功。

## 2. 在挂载命名空间里运行

`run-in-namespace.sh` 在一个私有的挂载命名空间里，用 tmpfs 重建 `/usr/lib` 和 `/usr/bin`，
把真实系统的内容绑定进去，再叠加假根里的包文件。在命名空间内部，机器看起来就像真的装好了 deb。
所有挂载在脚本退出时消失。

```bash
unshare -Urm bash verify/run-in-namespace.sh "$PWD/../verify-work"
```

脚本会启动 TUI（`tui-verify.py` 负责回应 OpenTUI 的终端查询，否则界面不会开始渲染），
然后通过 `/proc/<pid>/maps` 列出进程实际加载的、位于包安装路径下的文件。

期望的输出：

```
[inside] opencode --version -> opencode v<版本>
files mapped from package install paths:
   /usr/lib/opencode/icu/libicudata.so.78.3
   /usr/lib/opencode/icu/libicui18n.so.78.3
   /usr/lib/opencode/icu/libicuuc.so.78.3
   /usr/lib/opencode/libopentui.so
   /usr/lib/opencode/opencode-bin
[inside] rendered rows: <一个较大的数字>
[inside] renderer load errors: 0
```

如果真实系统上已经装了这个包（任何版本），脚本会跳过真实的 `/usr/lib/opencode` 和
`/usr/bin/opencode`，改用假根里的版本，所以可以用来验证一个尚未安装的新版本。

## 这些脚本验证不到的部分

- 真实的 `dpkg -i` 安装、配置和卸载流程
- 依赖是否由 apt 正确解析
- 需要配置模型 API 才能触发的功能（对话、工具调用）
