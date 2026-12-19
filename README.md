# opencode-loong64

[opencode](https://opencode.ai) 的 loongarch64 (loong64) 移植，打包为 **Deepin 25** 上可安装的 deb。

opencode 是开源的 AI 编程助手，带终端界面。官方没有发布 loong64 版本，本项目的 deb 来自
[Arch Linux loong64 社区](https://github.com/lcpu-club/loongarch-packages) 的预编译包，
并补充了 Deepin 25 运行它所需的 ICU 78 运行库。

## 安装

从 [Releases](../../releases) 下载 deb，然后：

```bash
sudo apt install ./opencode_<版本>_loong64.deb
```

`apt install` 会一并安装依赖（主要是 `ripgrep`）。之后直接运行 `opencode`。

校验下载的文件：

```bash
sha256sum -c SHA256SUMS
```

系统要求：Deepin 25 (loong64)。磁盘占用约 250 MB。

## 为什么需要这个包

| 问题 | 本项目的处理 |
|---|---|
| 官方没有 loong64 构建 | 使用 Arch loong64 社区的预编译包，主程序不做修改 |
| 主程序链接 ICU 78，Deepin 25 自带 ICU 74 | 包内自带 ICU 78 运行库，由启动脚本通过 `LD_LIBRARY_PATH` 加载 |
| Arch 的 ICU 78 包要求 GCC 14 的 libstdc++ | 在 Deepin 25 自带的工具链上重新编译 ICU 78 |

## 已知限制

这些限制来自 Arch loong64 构建本身（bun 的 loong64 版本没有 JIT 和 WebAssembly），
不是打包方式造成的。

- **不要运行 `opencode upgrade`。** 它会下载官方发布版，而官方没有 loong64 版本。
  界面提示有新版本时请忽略，升级请安装本项目发布的新版 deb。
- **配置不会自动热加载。** 修改 `~/.config/opencode/` 下的配置后，运行 `opencode reload`
  或重启 opencode。日志里会看到 `watcher backend not supported`。
- **PTY 相关功能不可用。**
- **`ripgrep` 必须由系统包提供。** 找不到 `rg` 时 opencode 会尝试从 GitHub 下载，
  那里没有 loong64 版本。deb 已声明这个依赖。

详细说明见 `/usr/share/doc/opencode/README.Debian`。

## 从源输入重新构建

在 Deepin 25 (loong64) 上，需要 `g++`、`make`、`curl`、`dpkg-deb`、`xz`：

```bash
git clone https://github.com/mogotech/opencode-loong64.git
cd opencode-loong64

./scripts/fetch-inputs.sh   # 下载并校验 Arch loong64 的 opencode 和 icu 包
./scripts/build-icu.sh      # 编译 ICU 78 运行库（约 5 分钟）
./scripts/build-deb.sh      # 组装并构建 deb

# 产物在 dist/ 下
```

下载的输入、中间产物都在 `work/` 下，可以随时删除后重跑。

### 升级到新版本

Arch loong64 仓库发布新版本后，修改 `scripts/versions.sh` 里的版本号和校验和。
校验和取自镜像上的仓库数据库：

```bash
curl -sO https://mirrors.wsyu.edu.cn/loongarch/archlinux/extra/os/loong64/extra.db
tar -xOf extra.db 'opencode-<版本>-<修订>-loong64/desc' | grep -A1 '^%SHA256SUM%'
```

## 目录结构

```
scripts/
  versions.sh       版本号和校验和
  fetch-inputs.sh   下载并校验输入
  build-icu.sh      编译 ICU 78 运行库
  build-deb.sh      构建 deb
packaging/          deb 的元数据和随包文件（control、copyright、启动脚本、手册页）
verify/             在只读系统上验证 deb 能否运行（见 verify/README.md）
```

## 许可证

本仓库的打包脚本采用 MIT 许可，见 [LICENSE](LICENSE)。

deb 包含的组件各有自己的许可证：
- opencode：MIT，Copyright (c) 2025 opencode contributors
- ICU 78.3：Unicode License v3，Copyright © 2016-2025 Unicode, Inc.

完整文本见 [`packaging/copyright`](packaging/copyright)。

## 相关项目

- [anomalyco/opencode](https://github.com/anomalyco/opencode) — 上游项目
- [lcpu-club/loongarch-packages](https://github.com/lcpu-club/loongarch-packages) — Arch Linux loong64 补丁
- [Arch Linux for Loongarch64](https://loongarchlinux.lcpu.dev/) — 预编译包的来源
