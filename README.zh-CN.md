<a id="readme-top"></a>

<div align="center">

<h1>HerdrPulse</h1>

<h3>AI Coding 的最佳伴侣</h3>

不用再盯着 Thinking，也不用反复切换窗口看它做到哪了。<br>
HerdrPulse 替你盯着每个任务的进度，你不再分心，效率自然更高。

<p>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme-agents-dark.zh-CN.png">
  <img src="docs/assets/readme-agents-light.zh-CN.png" width="963" alt="支持 Codex、Claude Code、DeepSeek Harness、WorkBuddy 和 Antigravity，更多工具即将支持">
</picture>
</p>

HerdrPulse 基于 [Codex Pacer](https://github.com/RyanZhangNTU/codex-pacer) 开发。Mac 版支持 Apple 芯片与 Intel 机型，也可以[从源码构建](docs/development.md#build-run-and-demo)。Windows 按钮指向上游 Codex Pacer。

<a href="https://github.com/wassryan/Herder-Pacer-Plugin/releases/latest"><img src="docs/assets/download-mac.zh-CN.png" height="56" alt="免费下载 macOS 版"></a>
&nbsp;
<a href="https://github.com/RyanZhangNTU/codex-pacer/releases/latest"><img src="docs/assets/download-windows.zh-CN.png" height="56" alt="免费下载 Windows 版"></a>

[HerdrPulse Releases](https://github.com/wassryan/Herder-Pacer-Plugin/releases)

![macOS 14 及以上](docs/assets/badge-macos.svg)
![Windows 10 及以上](docs/assets/badge-windows.svg)
[![MIT 许可证](docs/assets/badge-license.svg)](LICENSE)

[功能](#features) · [支持的工具](#supported-agents) · [安装](#install) · [使用指南](docs/guide.zh-CN.md) · [交流群](#community) · [English](README.md)

<p><img src="docs/assets/readme-hero.zh-CN.png" width="100%" alt="HerdrPulse（演示数据）：Antigravity、Codex 和 Claude Code 的任务，图标外各有一圈进度圆环，旁边是速度和模型；Claude 任务下方列出它的两个子代理"></p>

</div>

> [!TIP]
> **4.10 新功能：灵动岛空闲时可以自动隐藏**，藏进 Mac 的刘海或缩成一条细线。**灵动岛会自动弹出提醒**，任务结束或需要你时短暂显示它的状态。[看看怎么用](#features)

## 为什么用 HerdrPulse

| 以前 | 现在 |
| --- | --- |
| 盯着“Thinking…”，猜它还要多久 | 圆环走到 56%，先去忙别的 |
| 切回去才发现，它等你批准等了十分钟 | 灵动岛变成琥珀色，点一下就回去 |
| 额度用光了才知道 | 用得太快，提前就知道 |

<a id="features"></a>

## 不用再守着终端

Codex、Claude Code、DeepSeek Harness、WorkBuddy 和 Antigravity 会报告你的请求完成了多少，显示为任务图标外的一圈圆环；折叠栏还能显示平均进度。图标里的圆会随着对话用掉的上下文越填越满。

在展开面板的双行任务列表里，Codex、Claude Code 和 Antigravity 子代理各自显示进度环和上下文水位。

<img src="docs/assets/readme-rings.zh-CN.png" width="100%" alt="任务的五种状态：刚开始时是绕圈的彗星，进行中是一段圆弧，等后台时是月亮，需要你时是琥珀色的手，做完了是对勾">

## 该你出手时，它会举手

任务等你批准或回复时，灵动岛变成琥珀色，这个任务排到最前。做完的任务会一直留着，直到你看过。点一下任务，就回到它所在应用里的对话。

灵动岛收起时可以藏进 Mac 的刘海，或在其他屏幕上只留一条细线，任务结束或需要你批准、回复时会短暂弹出提醒。

<img src="docs/assets/readme-attention.zh-CN.png" width="100%" alt="展开的灵动岛：最上面是等待审批的任务，显示为琥珀色，下面是两个正在运行的任务">

<a id="supported-agents"></a>

## 几个 AI 一起跑，也不乱

本机、SSH 主机、WSL 和 Claude 云端项目里的任务都在一个列表里，各自显示阶段、模型、速度和本轮用时，子代理显示在所属任务下方。

<table>
<thead>
<tr>
<th></th>
<th><img src="native/Sources/PacerCore/Resources/provider-codex.png" width="32" alt=""><br>Codex</th>
<th><img src="native/Sources/PacerCore/Resources/provider-claude.png" width="32" alt=""><br>Claude&nbsp;Code</th>
<th><img src="native/Sources/PacerCore/Resources/provider-deepseek.png" width="32" alt=""><br>DeepSeek&nbsp;Harness</th>
<th><img src="native/Sources/PacerCore/Resources/provider-workbuddy.png" width="32" alt=""><br>WorkBuddy</th>
<th><img src="native/Sources/PacerCore/Resources/provider-antigravity.png" width="32" alt=""><br>Antigravity</th>
</tr>
</thead>
<tbody>
<tr><td nowrap><b>进度圆环</b></td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td></tr>
<tr><td nowrap><b>需要你时提醒</b></td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td></tr>
<tr><td nowrap><b>速度与模型</b></td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td></tr>
<tr><td nowrap><b>点一下就回去</b></td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">✅</td><td align="center">打开应用</td></tr>
<tr><td nowrap><b>用量</b></td><td align="center">5 小时和每周额度、配速、预测、重置券</td><td align="center">5 小时和每周额度、配速、预测</td><td align="center">余额、今天每小时的花费、预算</td><td align="center">本月积分、额外积分、到期提醒</td><td align="center">按模型组显示短期和每周额度</td></tr>
<tr><td nowrap><b>每轮花费</b></td><td align="center">—</td><td align="center">—</td><td align="center">估算金额</td><td align="center">积分</td><td align="center">—</td></tr>
<tr><td nowrap><b>任务来源</b></td><td align="center">应用、CLI、SSH、WSL¹、Dot 任务</td><td align="center">应用、CLI、SSH、WSL¹、云端项目</td><td align="center">应用、CLI</td><td align="center">WorkBuddy 和 WorkBuddy AI</td><td align="center">应用</td></tr>
<tr><td nowrap><b>协作</b></td><td align="center">被 Claude 调用</td><td align="center">调用 Codex</td><td align="center">—</td><td align="center">—</td><td align="center">—</td></tr>
</tbody>
</table>

<sub>¹ Windows 上。</sub>

<details>
<summary><b>各家第一次怎么设置</b></summary>
<br>

第一次打开 HerdrPulse 时，欢迎引导会带你完成这些。

| | 只需一次 |
| --- | --- |
| **Codex** | 在 Codex 里允许名为 **Codex Pacer** 的插件运行 hooks。额度不需要额外设置。 |
| **Claude Code** | 开启 Claude 模块，把正在运行的会话重启一次，就能看到本机任务。要查看额度，请在 HerdrPulse 窗口里登录 Claude。 |
| **DeepSeek Harness** | 在 HerdrPulse 窗口里登录 DeepSeek 开放平台，或填入 API key，才能看余额。 |
| **WorkBuddy** | 在 WorkBuddy 里信任 HerdrPulse 的进度工具，HerdrPulse 会一步步告诉你点哪里。登录后能看积分。 |
| **Antigravity** | 在 Antigravity 中允许 HerdrPulse 的进度工具，即可显示任务进度。 |
| **SSH 主机** | 需要免密码连接，主机上需安装 Python 3。在「远程」页可以单独开关每台主机的监测，HerdrPulse 会记住选择。 |

</details>

### 在 Mac 上使用 Herdr

打开 Herdr，在 HerdrPulse 的**远程**设置里开启**监测 SSH 主机上的任务**，灵动岛就会显示 Herdr 中正在运行或等待输入的远端任务。查看远端 Codex 任务需要开启 Codex 模块。

通过 Herdr 查看远端 Claude Code 任务，无需在 HerdrPulse 里登录 Claude。关闭 Claude 模块时，HerdrPulse 会移除它添加到本机 Claude Code 的 hooks。Herdr 中的远端 Claude 任务仍会显示，已读状态也会保留。

点击任务可切回对应终端。跳转失败或中途断连时，完成卡会保留。展开面板下方的 **Herdr** 列表还可以打开本地和空闲终端。共享屏幕前，开启**通用 → 隐藏项目名称**，列表就会隐藏终端标题、主机、工作区、标签页和终端地址。

## 额度还剩多少，用得快不快

Codex 和 Claude 一个圆环同时看 5 小时和每周额度，刻度告诉你比匀速快还是慢，还会预计重置时剩多少。DeepSeek 显示余额和今天每小时的花费，也能设预算。WorkBuddy 显示本月积分，以及额外积分什么时候到期。Antigravity 按模型组显示短期和每周额度。

<img src="docs/assets/readme-quota.zh-CN.png" width="100%" alt="Codex、Claude 和 Antigravity 的额度并排显示：每个圆环同时显示 5 小时和每周额度及配速刻度，Codex 下方显示重置券">

<a id="collab"></a>

## Claude 调用 Codex（Beta）

在“设置 → 协作”里打开“Claude 调用 Codex”，然后直接跟 Claude 说，比如“让 Codex 审一下这次改动”。每次 Codex 运行都显示在发起它的 Claude 任务下面，有自己的进度、速度和模型，悬停就能停止。

<img src="docs/assets/readme-collab.zh-CN.png" width="100%" alt="一个 Claude 任务下面挂着两次 Codex 运行，各自有进度圆环、速度和模型">

## 放在哪、长什么样，随你

可以作为灵动岛留在屏幕顶部中央，也可以拖到任意位置，靠近边缘会自动吸附。悬停或点击都能展开。纯黑、石墨或液态玻璃，四种大小，折叠栏显示什么也由你定。每块屏幕单独记住位置。

<img src="docs/assets/readme-forms.zh-CN.png" width="100%" alt="折叠栏的三种摆法：浮在窗口上、吸附在屏幕侧边、吸附在屏幕底部">

<a id="install"></a>

## 安装

<table>
<tr>
<td width="50%" valign="top">

<a href="https://github.com/wassryan/Herder-Pacer-Plugin/releases/latest"><img src="docs/assets/download-mac.zh-CN.png" height="48" alt="免费下载 macOS 版"></a>

退出旧版，打开 DMG，将 **HerdrPulse.app** 拖入「应用程序」。首次启动会复制旧版常用设置，保留原有文件。

<sub>macOS 14 及以上，支持 Apple 芯片与 Intel。此版本采用本地签名，未经 Apple 公证。</sub>

</td>
<td width="50%" valign="top">

<a href="https://github.com/RyanZhangNTU/codex-pacer/releases/latest"><img src="docs/assets/download-windows.zh-CN.png" height="48" alt="免费下载 Windows 版"></a>

上游 Codex Pacer 提供 Windows 版。运行 `x64` 安装包，ARM 电脑用 `arm64`。无需管理员权限。

<sub>Windows 10 2004 及以上，x64 或 ARM64。</sub>

</td>
</tr>
</table>

> [!NOTE]
> Windows 安装包暂未做代码签名。如果出现 SmartScreen 提示，点**更多信息 → 仍要运行**。

首次打开时，简短的引导会帮你选择摆放方式和要追踪的工具。Mac 版可在「查看最新版本」中打开 GitHub，手动下载更新。需要已安装并登录 Codex、Claude Code、DeepSeek Harness、WorkBuddy 或 Antigravity 中的至少一个。液态玻璃需要 macOS 26 或 Windows 11 22H2。

<a id="community"></a>

## 隐私

- **没有账号，不做统计上报。** HerdrPulse 读取代理本来就会写下的日志，只保留灵动岛要显示的内容：任务标题、阶段、时间和 token 数，从不保存你的提示词或回复。
- **登录只在 HerdrPulse 里。** Claude、DeepSeek 和 WorkBuddy 在 HerdrPulse 自己的窗口里登录。HerdrPulse 不读取其他应用的密码或浏览器 Cookie。
- **不留痕迹。** HerdrPulse 添加到代理设置里的内容，关闭对应功能时会一并移除。共享屏幕时，“隐藏项目名称”会把任务标题从屏幕上隐去。

## Star 趋势

<div align="center">
<a href="https://star-history.com/#RyanZhangNTU/codex-pacer&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=RyanZhangNTU/codex-pacer&type=Date&theme=dark">
    <img alt="Codex Pacer 的 Star 趋势" src="https://api.star-history.com/svg?repos=RyanZhangNTU/codex-pacer&type=Date" width="720">
  </picture>
</a>
</div>

## 参与贡献

想从源码构建或提交 PR，请先阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。安全问题请按 [SECURITY.md](SECURITY.md) 私下报告。

<div align="center">
<br>

<sub>[MIT](LICENSE)。HerdrPulse 是独立项目，与 OpenAI、Anthropic、DeepSeek 和腾讯无关。<br>Codex、Claude、DeepSeek 和 WorkBuddy 是其各自所有者的商标。HerdrPulse 包含 [Zstandard](https://github.com/facebook/zstd) 的解压部分（BSD 许可）。</sub>

<sub>[回到顶部 ↑](#readme-top)</sub>

</div>
