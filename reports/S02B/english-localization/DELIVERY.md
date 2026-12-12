# 英文界面与真实英文宣传图交付

2026-11-29。**READY_FOR_AUDIT / UNSIGNED_BUILD_VERIFIED / NOT_UPLOADED**。

完整英文界面已补齐，简中保留。界面跟随iOS设备/单App语言选择，其他界面语言回退
英文。设置、目录、教程、反馈、错误和VoiceOver文本共183键/语言；英文TXT新增
保守Chapter/罗马数字/Prologue/Epilogue目录识别。用户书籍、原TOC标题和已存进度不翻译。
现有系统英语/中文声线可选；自动Apple声线按当前有界文字选择中英，显式选择优先。
苏心模型保持中文，英文名称明确为Suxin (Chinese)。

## 精确版本与构建

- 编译/测试App源码：`c0c0a3aab58d0e7021b9a97a34c863ca9310ead9`。
- Sources树：`79ce063ad9452a2f815a5747ff000acffba6b229`。
- 新候选：**1.0(53.1)，无签名**；原52.1签名包/送审选择未操作。
- [真实双运行时CI46233559212](https://github.com/Zhangsfish/eBOOK/actions/runs/46233559212)：

| 环境 | 实际XCTest | 无签名arm64 Release归档 | 实际编译双语资源 |
| --- | --- | --- | --- |
| Xcode16.4 / iOS18.5 / iPhone16Pro | 21通过、0失败、0跳过 | PASS | 4表与源值一致 |
| Xcode26.6 / iOS26.5 / iPhone17Pro | 21通过、0失败、0跳过 | PASS | 4表与源值一致 |

严格方法集为资源3、Apple语种选择5、英文TXT3、分页5、双语UI2、旧EPUB/苏心UI2、
书架与书内外观独立1。实际method coverage均通过；这不是全库所有测试或真机测试。
两份归档均核验原6项模型资源、2份运行时声明和183+2键×2语言，模型SHA不变。
11项本机Packaging、翻译占位符/动态键及工程生成检查也通过。
真实JSON和精确unsigned executable SHA见[ACTUAL_RESULTS.json](ACTUAL_RESULTS.json)
及evidence/。完整命令/实现说明见[IMPLEMENTATION.md](IMPLEMENTATION.md)。

## 真正英文的宣传图

[真实英文Release采图46233681449](https://github.com/Zhangsfish/eBOOK/actions/runs/46233681449)
在同一c0c0a3a源码重建1.0(53.1)，iPhone16Pro/iOS18.5实际1/1方法通过，7张PNG。
使用真实Files导入4本原创英文书；正文、书架、设置、目录和翻页菜单均是原生英文。
采图工具提交0ce04b15a5e82980bb241adbec94efc680a891f2；Release启用testability，
DEBUG条件为空，Sources不变，未启动语音合成。不是在旧中文屏幕上翻绘文字。

新材料在`marketing/store-english-20261129/output/`：preview.html、英文六图联系表、
中英ZIP。中英各6张1320×2868母版及1206×2622导出，共24图；原中文52.1底图单独
保留来源，13张中文导出/联系图与原交付逐哈希一致，不冒称它们也来自新53.1。

实际验证：全部PNG解码/RGB/sRGB/尺寸/字形边界通过；原生屏幕不透明像素改变0；
1像素故意改动被检出；独立重复渲染26张PNG哈希一致。Chrome原目录和ZIP解压版
各实际点击12个全尺寸图，两次均PASS，无JS错误或外部资源请求。逐图视觉核验通过，
最终用户视觉确认仍待反馈。iPad新版宣传图未执行。

ZIP SHA-256：`8c2f72d873149422ebc00e1d621538957936c591c13b0a301bcbd2da9cbbfe05`。
fixture跨平台校验发现Windows/macOS默认ZIP creator字段和路径排序不同；已显式固定
UNIX creator/文件名排序，使本机4本fixture的SHA/bytes逐项复现实际CI。两份EPUB每个
解压成员与此前Windows包完全相同；旧包/旧本机核验记录保留在Git历史，不伪称旧容器
SHA与CI相同。不需要更改App源码或重新采图来修正这项容器元数据差异。

## 边界与剩余工作

53.1尚未签名、上传TestFlight或替换App Review构建，没有撤回审核、合并或发布。
真机安装/升级、英文真实发声/听感、iPad英文UI实测为NOT_RUN；5项语种测试只验证
声线选择逻辑，不能代替声音试听。苏心没有获得英语模型能力，模型和云服务均未变更。
停在本次代码/图片交付，等待审查或用户反馈。
