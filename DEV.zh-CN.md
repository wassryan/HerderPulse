# 在 macOS 上编译和运行 HerdrPulse

HerdrPulse 支持 macOS 14 及以上版本（Apple 芯片与 Intel 机型）。仅安装 Command Line Tools 即可执行 `make build`、`PACER_UNIVERSAL=1 make build` 与 `make dmg`；运行完整 `make test` 需要安装 Xcode 26 或更高版本（提供 `XCTest`）。首次编译需要联网下载依赖。

**启动前请先退出正在运行的 HerdrPulse 和 Codex Pacer。** 两者共用单实例锁。如果旧版还在运行，新编译的应用可能会直接退出。收起灵动岛不会退出应用。

## 一次编译并启动

在终端进入仓库根目录（包含 `Makefile` 的目录）。如果仓库位于 `~/Project/HerdrPulse`，可以直接运行以下命令。

```zsh
cd ~/Project/HerdrPulse &&
  APP_PATH=$(make build | tee /dev/stderr | sed -n 's/^App: //p') &&
  test -d "$APP_PATH" &&
  open -n "$APP_PATH" --args --expanded
```

这段命令会显示编译日志，从最后的 `App:` 行提取应用路径，然后启动本次构建并展开灵动岛。开发版放在 `/private/tmp` 下，不会覆盖「应用程序」里的版本。

## 分步编译和启动

如果想先检查构建结果，在仓库根目录运行以下命令。

```zsh
make build
```

编译成功后，终端会输出类似下面的路径。

```text
App: /private/tmp/codex-pacer-build.ABC123/HerdrPulse.app
```

每次编译都会生成新目录。把下方示例路径换成这次输出中 `App:` 后面的完整路径，再启动应用。

```zsh
APP_PATH="/private/tmp/codex-pacer-build.ABC123/HerdrPulse.app"
open -n "$APP_PATH" --args --expanded
```

## 用模拟任务预览界面

退出正在运行的应用后，在刚才的终端窗口中执行以下命令，无需重新编译。

```zsh
open -n "$APP_PATH" --args --demo
```

演示模式会展开并固定灵动岛，使用模拟数据展示任务和额度。按 `⌘1` 到 `⌘4` 可依次查看思考、调用工具、回复和完成状态。

更多启动参数见[开发说明](docs/development.md#launch-arguments)。
