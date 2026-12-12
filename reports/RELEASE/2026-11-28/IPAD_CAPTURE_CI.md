# iPad 截图 CI 入口与原创夹具准备

2026-11-28，基于 `59e68cf42d7e0b42eb637e59cc6049281c24577d`。
本子任务覆盖 CI 设备选择、原创测试数据与实际 iPad 模拟器取图。实际运行及截图校验见下方追加记录；ASC 栏位和图片上传状态由主任务另行核实。

## CI 设备选择

- `.github/workflows/s02b-ios.yml` 的手动 `device` 选择新增 `iPad Pro 13-inch (M4)`。
- `tools/suxin/scripts/ci_integration.py` 保留 `auto` 的原有 iPhone 行为；显式 iPad 名称仅从 `simctl list devices available --json` 的真实可用 iOS 设备中精确匹配，仍受已安装 SDK 版本约束。找不到即失败，不安装、不猜 UUID、不回退其他型号。
- `licensing` 仍选择原有两个实际 UI 方法：`LicenseUITests.testBundledLicensesAndEigenSourceAreReadableFromEmptyShelf` 与 `ReaderUITests.testHTMLVoidEPUBImportsReadsAndRestoresChapterNavigation`。本次未修改测试方法或断言。

## Testdata-only 调整

主任务明确授权后，仅将 `scripts/generate_epub_compatibility_fixtures.py` 的第二章原创尾段从 `range(16)` 增至 `range(64)`，重新生成同名 14 份 `Tests/Fixtures/compat_*.epub`。

既有阅读器按视口顶端的真实可见位置报告 anchor，并将滚动目标约束在内容可滚动范围内。较大视口可能让过短末章无法滚到顶部；加长原创尾段为既有目录选择/恢复断言提供足够可滚动内容。这是夹具覆盖范围调整，尚不构成实际 iPad 故障或兼容性通过证据。

Shipping `Sources/`、Swift 单元/UI 测试、模型、许可文本和工程文件均未修改。未重写第一章、目录、元数据或错误输入形式，未放宽既有断言。无需因同名资源重生修改 PBX 工程。

## 本机实际检查

环境：Windows；复用 `C:\conda_envs\myenv\python.exe`，无安装。

| 检查/实际命令 | 结果与边界 |
|---|---|
| `python.exe -X utf8 -`，对 AST 提取的实际设备选择代码运行 7 个合成正/负用例 | PASS：auto 仍选 iPhone，显式 iPhone/iPad 精确匹配；错误型号、不可用设备、新于 SDK 的 runtime、auto 仅有 iPad 均拒绝。这是本机逻辑检查，不是模拟器运行。 |
| `python.exe scripts/generate_epub_compatibility_fixtures.py` | PASS：生成 14 份原创 EPUB，总计 32,946 bytes。 |
| `python.exe -X utf8 -`，逐 ZIP 比较 HEAD 与当前版本、验 CRC，并重复运行上项生成命令 | PASS：14 份 CRC 全部正常，成员名不变；仅 `OPS/Text/two.xhtml` 的原创尾段恰好 16→64，其余成员字节不变；重复生成逐文件 SHA-256 相同。 |
| `python.exe scripts/generate_xcode_project.py --check` | PASS：工程仍与确定性生成器一致。 |
| `git diff --exit-code -- Sources Tests/CoreTests Tests/UITests tools/suxin/NOTICE.md tools/suxin/scripts/prepare_resources.py tools/suxin/scripts/inspect_runtime.py tools/suxin/manifests eBOOK.xcodeproj scripts/generate_xcode_project.py` | PASS：本次 Shipping/Swift 测试/模型声明生成器与工程无差异。 |
| `git diff --check` | PASS。 |

## 准备时尚未执行（提交前快照）

- 初始准备时未 commit、push 或 dispatch。实际可用 iPad 型号/runtime 尚未观察。
- iPad 的两个 UI 方法、unsigned arm64 archive、资源校验、截图像素尺寸均 `NOT_RUN`。
- ASC 截图要求和图片接收状态由主任务另行确认；本报告不宣称已有合格 iPad 商店截图。

## 实际 iPad 运行与产物（后续授权执行）

- 已提交并推送 CI/testdata 实现 `afc5fa887fff68bc1ceb18d8daeb092828489a80`。相对 `59e68cf42d7e0b42eb637e59cc6049281c24577d` 的 Shipping `Sources/`、runtime/model/notices、Swift 测试及工程文件保持无差异。
- 精确匹配该 HEAD、`push` event 和目标 workflow 后，取消自动 all run [46159179355](https://github.com/Zhangsfish/eBOOK/actions/runs/46159179355)。最终状态 `completed / cancelled`。
- 手动精准运行 [46159218467](https://github.com/Zhangsfish/eBOOK/actions/runs/46159218467)：`licensing / macos-15 / iPad Pro 13-inch (M4)`，最终 `completed / success`。实际 Xcode 16.4（16F6）、iOS 18.5、arm64 Apple M1 Virtual。
- 原始 `xcresult` 摘要、方法级日志及 source-declared scope 三方一致：**2 PASS / 0 FAIL / 0 SKIP**，无缺失、额外或未结束的方法。许可 UI 全文/Eigen 源码读取、返回空书架，以及 EPUB 导入/目录跳转/重启后当前章标记均通过。
- 实际 unsigned Release archive：arm64，6 模型资源文件和 2 精确来源 runtime notices 通过；`unsigned_executable_sha256=4fba471c48e2ab07aed6c020ed29f89da783e1c1a8996e0b82022660f0964b25`。此 run 的 archive 版本为 `0.1.0`；商店 `1.0` 签名上传由独立 public bridge 负责。

实际操作复用了既有 GitHub CLI 2.104.0，无安装。关键命令：

```text
git commit -m "Prepare exact iPad simulator capture and original EPUB tail fixtures"
git -c http.proxy= -c https.proxy= -c http.https://github.com.proxy= push origin HEAD:refs/heads/codex/s02b-suxin-ios-integration
gh run cancel 46159179355 --repo Zhangsfish/eBOOK
gh workflow run s02b-ios.yml --repo Zhangsfish/eBOOK --ref codex/s02b-suxin-ios-integration -f scope=licensing -f runner=macos-15 -f "device=iPad Pro 13-inch (M4)"
gh run download 46159218467 --repo Zhangsfish/eBOOK --dir .local-test-data/release-20261128/ipad-46159218467/artifacts
```

最初普通 `git push` 因本机既有 `127.0.0.1:7890` 代理不可达失败，之后仅对该次命令清空 proxy 成功；未修改 Git 全局配置。

## 截图核验与本地文件

原始下载位于忽略目录 `.local-test-data/release-20261128/ipad-46159218467/artifacts/s02b-licensing-afc5fa887fff68bc1ceb18d8daeb092828489a80/`。同根 `run.json`、`request.json`、`cancelled-automatic-run.json`、`artifacts.json` 和 `verified-artifacts.json` 留存操作/校验记录。

四张原生 XCTest 截图均为 **2064 × 2752 / RGB / 无 alpha**。仅按 attachment manifest 逐字节复制为友好文件名，未缩放、裁切或编辑；原件与副本 SHA-256 相同。四张均已实际视觉核读：原创第一/第二章、许可列表与本地源码说明正常显示，来源 URL 可见原生链接样式。

| 友好副本（位于该 run 根目录 `screenshots/`） | SHA-256 |
|---|---|
| `original-html-void-reader.png` | `b45d9dac4adaadd844fe869896b862bf4ac4f901cadb5ebcd044d89bfd2bbfd4` |
| `original-html-void-second-chapter.png` | `cdd2ede76fec0292f8a29ce794878aff6180d2707ffe46461ecc10718f2e60e9` |
| `licensing-local-notice-list.png` | `d0adf701e8be3c49635df0b393e633df2ff2d00275676f6fe6a94e3221ebb517` |
| `licensing-source-notice.png` | `57f54faf3c9eb386f4cb478e22609580fcd6590c073d4bd61fef9642941c7f91` |

本子任务未操作 Apple 浏览器或上传截图；ASC 图片接收、App Review、签名分发与物理 iPad 验收仍由主任务分别记录。
