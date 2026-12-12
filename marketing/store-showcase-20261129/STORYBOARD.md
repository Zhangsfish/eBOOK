# eBOOK 六张中英宣传图分镜

2026-11-29，供首轮预览使用。文案数据以[copy.json](copy.json)为准；本文件说明
每张图应证明什么，以及需要哪种真实界面。这里只编排文案和画面，不代表素材已齐、
已上传或已通过商店审核。

## 叙事顺序

前三张依次说明阅读价值、开始动作和读听结果：把自己的书带在身边，选文件导入，
需要时听中文朗读。后三张补齐续读、阅读外观和翻页习惯。每张只说一件事，共用
品牌、两行标题、灰色辅助说明和完整手机的位置，不把六张做成重复的功能列表。

| 图 | 中文两行标题 | English headline | 一句辅助说明：中文 / English |
| --- | --- | --- | --- |
| 01 安静阅读 | 把喜欢的书<br>留在手边 | Your books.<br>A quiet place. | 一本书，一段只属于阅读的时间。<br>A clear page, with room to keep reading. |
| 02 导入开始 | 选好文件<br>从这一页开始 | Bring a book.<br>Begin a chapter. | 从文件中导入 EPUB 或 TXT，开始阅读。<br>Import an EPUB or TXT file from Files. |
| 03 中文听书 | 眼睛歇一歇<br>故事接着听 | Rest your eyes.<br>Listen in Chinese. | 苏心中文朗读，语速随你调。<br>Listen with Suxin's Chinese voice at your pace. |
| 04 目录续读 | 读到哪一章<br>下次接着读 | Find your chapter.<br>Keep your place. | 目录标出当前章，阅读进度自动记住。<br>Return to your saved reading place. |
| 05 阅读外观 | 字号与行距<br>按习惯来调 | Set the text size.<br>Give it some space. | 主题、字号、行距，按习惯调整。<br>Adjust the theme, text size, and line spacing. |
| 06 翻页方式 | 向下读<br>也能左右翻 | Scroll down.<br>Or turn the page. | 上下滚动或左右翻页，在书架选择。<br>Choose your reading mode from the bookshelf. |

## 真实底图与外部画面

| 图 | 手机内应使用的真实状态 | 手机外可做的简洁辅助 |
| --- | --- | --- |
| 01 | 原创书籍的完整正文，护眼主题、控件收起；让正文成为主角。 | 少量纸页或书页线条，呼应阅读；不堆应用徽章。 |
| 02 | 书架及导入入口，或真实系统Files选择器中的一个原创EPUB/TXT。 | 两张轻量文件卡，分别标EPUB、TXT，指向同一书架；不暗示批量导入。 |
| 03 | 真实阅读设置内的苏心中文音色及语速；播放器是另一个面板，不拼成同一界面。 | 小型装饰音频线条表达听书，不添加正在播放的伪状态。 |
| 04 | 真实目录里当前章节已选中并可见。 | 一条简洁进度线或书签形状，说明续读；不画App没有的独立书签库。 |
| 05 | 真实阅读设置，主题、字号和行距都可识别。 | 手机外用Aa、水平行线和三种主题色点表达三项功能，不遮住真实控件。 |
| 06 | 优先用书架设置中两个真实翻页选项；若用横向阅读页，保留完整真实屏幕。 | 手机外画上下、左右两个轻量方向符号，不加不存在的动画或手势控件。 |

同一套原创书名、章节和正文贯穿六图。界面必须来自可追溯的真实构建；缺少目标
状态时先补齐实际取图，不能用涂改、拼贴控件或生成式图像把状态补进手机。
所有`capture_mapping_status`现为`VERIFIED_IPHONE_RELEASE_CAPTURE`，对应实际iPhone
Release7张原图中的6张核心场景。确切哈希与范围见captures/，iPad未完成不在交付中。

## 中英文与排版

中英标题分别断行，固定两行；英文辅助说明也独立写成自然短句。两套宣传层可以
使用不同语言，手机内目前仍展示真实中文UI，不能把英文海报说成完整英文界面。
正文和按钮不翻绘，不将截图里的中文替换成英文。

最终手机母版标题统一84px、行高126px、辅助说明39px；iPad分别为108px、140px、
46px。第二行使用墨绿色强调，配纸白和淡绿柔光。字号和几何整套共用，不为单张
长文案缩小。两套语言共用设备坐标和装饰比例，具体配置见render_showcase.py。

排版前用既有Pillow测过标题的90px字宽：中文微软雅黑粗体、英文Segoe UI Bold。
第三张`Listen in Chinese.`约732px；六张英文中的最大行宽为第五张
`Give it some space.`，约810px。42px灰字的最大宽度约887px。全部低于1000px；
实际渲染仍需按最终字体复测边界，并查看约330–360px宽的整套联系表和单张原图。

最终展示只采用本版已有功能。不加入首声“无等待”、苏心英语朗读、所有EPUB均可
兼容、云端书库或已经上架的承诺。上述边界属于制作审查，不变成海报上的大字提示。

## 参考方法

- `E:/myself/lecture_asset/handoff/app-store-screenshots-2026-11-29/APP_STORE_SCREENSHOT_HANDOFF.md`：
  六图价值/动作/结果叙事、统一标题和手机几何、前三图优先、尺寸和真实采图分开核验。
- `E:/Elapse/docs/knowledge-transfer/store-screenshots-2026-11-29/Everwhile_App_Store截图制作_KnowHow.md`：
  手机内真实界面与外部营销层分离、按语言自然断行、先审整体方向、技术校验和视觉判断各自记录。

参考两案的制作方法和版式节奏，保留eBOOK自己的产品叙事；不移植旧App功能、
系统身份、审核状态或旧截图的采图证明。
