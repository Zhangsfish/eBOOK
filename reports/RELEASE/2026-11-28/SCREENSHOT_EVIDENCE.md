# 原生测试与截图来源核查

实际源码：`59e68cf42d7e0b42eb637e59cc6049281c24577d`。本次只整理既有CI产物，
未重跑、修改App、编辑图片或上传App Store素材。

## 原生方法和归档

| 平台 | 实际run / native job | GitHub状态 | 实际方法 | unsigned arm64归档 |
| --- | --- | --- | --- | --- |
| iOS18.5 / Xcode16.4 / iPhone16Pro模拟器 | [46157221972](https://github.com/Zhangsfish/eBOOK/actions/runs/46157221972) /141016432478 | completed/success；更新于2026-11-28 15:06:00 UTC | 2PASS /0FAIL /0SKIP，方法集合精确相同 | PASS，6项模型资源+2份同源码声明 |
| iOS26.5 / Xcode26.6 / iPhone17ProMax模拟器 | [46157218227](https://github.com/Zhangsfish/eBOOK/actions/runs/46157218227) /141016420675 | completed/success；更新于2026-11-28 15:11:33 UTC | 2PASS /0FAIL /0SKIP，方法集合精确相同 | PASS，6+2，且执行原始device打包入口 |

两run的completed/success均从GitHub只读run API重新确认；native job和所有steps
也实际completed/success。原始test summary、逐方法日志、test-details树与coverage
交叉核对一致。方法仅为：

- 空书架进入许可列表，逐项读取五份本地许可/源码说明、包含Eigen固定源码/补丁。
- 原创EPUB实际导入、阅读首章、目录选择第二章、重启后验证目录选中位置。

`s02b-build.log`和`s02b-test.log`分别有真实`TEST BUILD SUCCEEDED`和
`TEST EXECUTE SUCCEEDED`标记。归档中的模型SHA256仍为
`5dbe3500e7d36835e073dad4f3502a579ae497f62c0a6574c736345237e1e7aa`。
机器可读的白名单证据及原始文件哈希见[native-ios18.json](native-ios18.json)和
[native-ios26.json](native-ios26.json)。未复制原始截图索引、模拟器标识或私人书籍资料。

此范围不代表新的完整回归、神经语音合成、签名上传、物理iPhone验收或公开上架。

## 原始截图

PNG实际读取尺寸：iOS18四张均为1206×2622、RGB；iOS26四张均为1320×2868、RGB。
阅读内容来自原创`Tests/Fixtures/compat_void.epub`，许可页来自实际随包文本。
已视觉核读选中的阅读/许可图；阅读页中的“原创段落”“测试结束”和纯色插图是该原创
测试书的实际内容，未修饰成营销示意图。许可图为本地界面的真实初始视口，源码全文
的存在由UI方法检查；截图本身未展示全部Eigen段落。

| 分组 | 已复制的语义文件名 | 来源 |
| --- | --- | --- |
| 必填中屏候选，1206×2622 | `01-original-reading.png`、`02-original-second-chapter.png` | iOS18.5 /run46157221972 |
| 可选大屏候选，1320×2868 | `01-original-reading.png`、`02-original-second-chapter.png`、`03-open-source-licenses.png`、`04-source-notice.png` | iOS26.5 /run46157218227 |

图片只在Git忽略的本次release工作区内，分别位于
`store-screenshots/iphone-medium/`与`store-screenshots/iphone/`；各目录的
`source-manifest.private.json`记录源文件、具体测试、尺寸、bytes和SHA256。
副本与原始PNG逐字节相同；没有缩放、裁切、重绘、遮盖或添加文案。

**两run均没有目录视口截图附件。** 第二章截图只表明实际目录跳转后的阅读结果，
不能将其重命名为目录截图。是否采用这些候选、是否已上传和App Store媒体验收由
发布主任务另记；本子任务没有执行上传。

## 发布主任务实际上传回读

ASC已实际接收中屏iPhone的02-original-second-chapter.png和iPad的
original-html-void-second-chapter.png，各对应组显示1/10，均为CI原始PNG。
上传对话明确复用选中的其他同平台尺寸和语言版本。未上传首章纯色插图或许可文本
图；未制造目录截图。iPad来自afc5fa8/run46159218467，2064×2752 RGB，
shipping Sources/runtime与59e68cf相同；完整实测见IPAD_CAPTURE_CI.md。
最终送审校验不再报告截图或隐私网址缺失，只报告中国安全评估和AIGC两项。
