# 英文采图失败定位与harness调整

2026-11-29。失败运行：
[46253647783](https://github.com/Zhangsfish/eBOOK/actions/runs/46253647783)，
失败artifact15307112029由Root保留在忽略目录。Shipping reader固定为
`06c10399132e8bc82845345b22bc0e656baea417`。

## 已知事实与定位边界

Root实际读回：iPhone的Release编译/安装通过，采图UI步骤exit65；
`last_capture_scene=files-original-book`，
`StoreShowcaseCaptureTests.swift:10`为`XCTAssertTrue failed - native-control`。
尚未执行到iPad，也没有本轮完整7图成功记录。

对照`cef52c0c3e5d1bb89e6c3d951489f3e645df63fd`的先前成功测试与06c：
`fileCell.tap()`及其`else file.tap()`分支早已存在，本轮未改变。
不能据此认定本次引入了错误的图标/行点击。此前新增的是context/scene标记和设备范围。

在原有控制流中，这个scene之后仍有两个默认context的existence等待：
`ready(fileCell)`与末尾`ready(library.book,40)`。现有安全失败信息无法区分二者。
没有实际UI树证据，因此本报告不判断是否停在预览、选择态、Open或App错误弹窗。

## 仅调整采图harness

- 保留原系统Files导入、List模式、确切原创文件与原有cell/文件名点击分支；
  不改App，不注入书库，不使用导入后门。
- cell等待改为`files-original-cell`；最终书架书籍出现改为明确的
  `library-import-completion`断言，可见性另记`library-import-visible`。
- 点击文件后有界等待12秒，观察“实际书架条目出现”“原生Open可点”或“真实alert出现”。
  仅在条目尚未出现、没有alert且Open真实可点时执行Open；其后保留40秒条目等待。
  这替代固定2秒Open探测，未证明最初失败就是该时序造成。
- 增加`files-ready-original-cell`、`files-activate-original-cell`、
  `files-activate-filename`、`files-await-native-outcome`、
  `files-open-selected-book`、`files-await-library-book`精确scene标记。
- 只导出选择前、激活后、导入等待后的白名单布尔观察：是否实际点cell/文件名/Open、
  App是否前台、确切文件/书籍/文件列表/Open/alert是否存在或可点、导入标签是否存在。
  不导出label、书籍正文、路径、标识或全UI树。
- Python失败摘要只接受三个固定step和已列明的bool字段，拒绝多余文本/类型/未知step，
  最多保留最后6条。原始日志仍私密；7张成功原图及实际结果门保持不变。

## 本机检查与后续实际范围

Python AST、白名单摘要正例及额外字段/整数替代bool/未知step/坏JSON/数量边界检查通过。
静态核对确认原cell激活分支保留，Open必须可观察；`git diff --check`通过。
相对06c的`git diff --exit-code -- Sources`退出0，Shipping源码未动。

本机没有Xcode，调整后的Swift/XCTest为**NOT_RUN**。Root接下来只重跑采图，优先
`--device ipad13m4`并显式固定reader06c，采图工具使用新提交；不用为harness重跑
未改变的Shipping21方法。签名上传使用独立桥，与此次取图分开记录。
下一次若通过，只按实际来源记录通过，不能反推已唯一查明原失败原因。
