# eBOOK 中英宣传图预览交付

2026-11-29。状态：**OWNER_REVIEW_PENDING / NOT_UPLOADED**。

本次交付为iPhone中英各6张。采用用户提供的Everwhile与Lecture Asset制作经验：
真实完整界面、独立宣传层、统一设备几何、大标题、纸白与墨绿柔光。英文翻译的是
外围宣传文案；手机内保留现有真实中文UI。没有改动正式App、签名版本或商店截图。

## 打开材料

- `output/preview.html`：语言切换、六张总览、全尺寸图片链接。
- `output/CONTACT-iphone-zh-Hans.png`、`CONTACT-iphone-en.png`：中英联系表。
- `output/eBOOK-bilingual-store-preview.zip`：解压后打开其中preview.html，无需联网。
- `output/masters/iphone/`：1320×2868母版，每种语言6张。
- `output/upload/iphone-medium/`：1206×2622导出，每种语言6张。

导出目录被Git忽略；源码、原创素材、精选真实底图和可核验溯源记录保留在本目录。
完整复现依赖现有Windows Pillow/NumPy、微软雅黑/Segoe UI和系统sRGB配置文件。

## 实际采图证据

Reader源码：`59e68cf42d7e0b42eb637e59cc6049281c24577d`。
Sources树：`ec6fcef6f9466baf2bf3e25e92fc18bec3d6bb05`，本任务未改动。
采图工具：`8d1cea52d0b690e564455d40232c5da8b63ba1a8`。
[实际运行46228771605](https://github.com/Zhangsfish/eBOOK/actions/runs/46228771605)。

该运行的Release构建通过；iPhone16Pro / iOS18.5 / Xcode16.4执行采图方法1/1通过，
零失败、零跳过，实际导出7张1206×2622原图。使用真实Files选择器导入4本原创书，
实际选择苏心与1.00倍语速、第三章当前目录、字号/行距及书架翻页菜单后采图。
版本检查为1.0(52.1)，Release测试构建开启testability但DEBUG条件为空。
截图不等于签名IPA逐字节一致性，也不表示执行了新的真机或朗读性能测试。

**整体Actions结论是FAIL，不能写成整轮通过。** 后续额外iPad方法在ready断言失败，
未交付可核验iPad图。本次显式限定iPhone范围，不以拉伸手机图填补iPad，也不把
iPad失败掩饰为通过。更早的46228199908在首次模拟器外观设置超时，没有生成图；
8d1的采图工具调整初始化顺序后，该外观设置及iPhone整套流程实际通过。

## 实测结果

| 检查 | 结果 |
| --- | --- |
| 原图SHA/bytes、固定Reader树、Release/noDEBUG、实际1/1方法 | PASS，限iPhone |
| 中英两套母版及中屏导出，4组各01–06，共24PNG | PASS |
| 独立固定尺寸、PNG完整解码、RGB无alpha、嵌入sRGB | PASS |
| 原生界面全部不透明像素与等比缩放原图比较 | PASS，改变0像素 |
| 中屏版本整张母版缩放及上下各1背景边缘行 | PASS，逐像素一致 |
| 标题边界、完整设备、标签字形居中、语言冻结 | PASS |
| 故意改动1个原生像素的负向检查 | PASS，检测到1像素差异 |
| 独立重复渲染全部24图与2张联系表 | PASS，26PNG哈希一致 |
| Chrome实际预览：中英切换、按钮状态、12个全图点击与解码 | PASS |
| ZIP解压后同样浏览器流程，另12个实际全图点击 | PASS |
| 两次浏览器流程的JS错误/外部资源请求 | 0 / 0 |
| ZIP全部16成员CRC及相对图片链接 | PASS |
| iPad、用户视觉确认、ASC替换上传 | FAIL未完成 / PENDING / NOT_RUN |

浏览器核验复用Playwright1.62.1和既有系统Chrome、独立临时profile；无新安装，
未访问ASC。完整本机证据在忽略目录`.local-test-data/store-showcase-20261129/`；
输出含RENDER_MANIFEST、VALIDATION、REPRODUCIBILITY以及语言FREEZE哈希清单。

ZIP SHA-256：`04ac834fb65e22e7c9e1d9eedc33a5ecbdcc19c7a2c478214acfc4b6010993b5`。

## 复现入口

先按captures/INPUTS.json核对原图，再运行：

```powershell
python -X utf8 marketing/store-showcase-20261129/scripts/render_showcase.py --captures marketing/store-showcase-20261129/captures/INPUTS.json --output marketing/store-showcase-20261129/output
python -X utf8 marketing/store-showcase-20261129/scripts/validate_showcase.py marketing/store-showcase-20261129/output --negative-check
node marketing/store-showcase-20261129/scripts/check_preview.cjs --preview marketing/store-showcase-20261129/output/preview.html --output .local-test-data/store-showcase-20261129/browser-new --expected-devices iphone
```

`browser-new`须为新的目录以保留旧证据。安装路径可通过脚本参数覆盖。
当前只等待用户看稿；不因宣传图撤回审核、替换上传、重新签名或发布App。
