# 真实 Release 采图

本目录仅为 2026-11-29 商店宣传图提供原创书籍 fixture 和隔离 XCUITest。
固定 reader `59e68cf42d7e0b42eb637e59cc6049281c24577d`，CI 在临时副本的
`Tests/UITests` 加入本目录测试后重新生成工程，使用 Release 编译。正式 Sources、
tests 和工程文件不变；不用 Debug 导入、重置或测试数据开关。

- `make_fixtures.py`：确定性生成四份原创短故事（2 EPUB + 2 TXT）；不含第三方书籍。
- `fixtures/`：采图原件，只复制到已发现的系统 Files LocalStorage provider，
  然后由实际系统 picker 导入。绝不直接写 App 书架、偏好或阅读位置。
- `StoreShowcaseCaptureTests.swift`：六个核心场景和一张额外真实朗读面板原图。
- 上级 `scripts/capture_release.py`：临时测试准备、Sources 完整性、Release 构建、
  顺序设备采图及按附件逻辑名严格导出。只输出原 PNG、哈希和脱敏 provenance。
  失败时另输出最多 8 条经过 UDID/runner 路径/邮箱清洗的 Swift/XCTest 消息，
  不发布完整 UI 树或原始日志。
- `.github/workflows/store-showcase-capture.yml`：当前分支仅该 workflow 自身变动触发，
  免费 macos-15；无 Secrets，不上传 App、模型、音频、xcresult 或原始运行日志。

场景 03 是真实“阅读设置”的苏心与语速；场景 05 是同一设置的字号/行距/主题。
正式“朗读”sheet 并没有调速控件，不拼造它们同屏。附加 07 为其真实参考。
英文海报复用真实中文 UI；没有英语 App 本地化的声明。
本地校验不代表 macOS 实际采图成功；实际 run/源码/设备/尺寸须由输出 manifest 验收。
