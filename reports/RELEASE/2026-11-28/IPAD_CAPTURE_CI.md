# iPad 截图 CI 入口与原创夹具准备

2026-11-28，基于 `59e68cf42d7e0b42eb637e59cc6049281c24577d`。
本子任务只准备 CI 设备选择和测试数据；ASC 实际截图栏位、iPad 运行、截图尺寸与上传结果尚待主任务核实。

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
