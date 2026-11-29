# eBOOK 审核材料缺项与分工草稿

2026-11-29。**REVIEW_WITHDRAWN_BY_ROOT / AUDIT_DRAFT / NO_NEW_UPLOAD / NO_RESUBMISSION**。
本子任务只读核对源码、既有产物与公开Apple文档，没有访问ASC、撤回提交、运行CI、
录制视频、上传素材或操作签名账户。仓库核对快照为
`10c216ec2fa1e1f63d7806e9666bf21a8e41dc69`；最新App实现是
`c0c0a3aab58d0e7021b9a97a34c863ca9310ead9`。

完整阅读两份参考：

- `E:/Elapse/docs/knowledge-transfer/release-compliance-2026-11-29/Everwhile_上架合规与关键坑_交接.md`
- `E:/myself/lecture_asset/handoff/app-store-compliance-2026-11-29/APP_STORE_COMPLIANCE_HANDOFF.md`

本轮最需要补的是**新英文实现与最终送审包、审核备注、实际设备证据的对应关系**。
旧52.1签名成功、新53.1模拟器成功、历史手机音色认可，分别保留各自证据范围。
状态已同步主任务Root本轮实际ASC操作与读回：原2026-11-28 23:48的
`1.0(52.1)`提交已成功撤回，提交表中已移除，版本导航显示`DeveloperRejected`。
当前所选build仍为52.1；未选择、签名或上传新英文候选。本子任务没有亲自浏览ASC，
上述后台事实来源为Root本轮观察，其具体留证由主报告统一引用。

## 一、目前究竟有什么

| 项目 | 可核验的现状 | 本轮仍缺什么 |
| --- | --- | --- |
| 已上传/历史送审包 | `1.0(52.1)`，源码`59e68cf...`；历史签名/Apple接受/`VALID / APP_STORE_ELIGIBLE`证据保留；Root本轮已撤回原提交，表中移除，导航`DeveloperRejected`，当前仍选52.1 | 新英文候选尚未签名上传或替换所选build；旧Waiting for Review仅是11/28历史状态 |
| 新英文候选 | `1.0(53.1)`是**无签名**构建标识；`c0c0a3a...`的iOS18.5/26.5各21/21及arm64归档、编译双语资源通过 | 新实现的最终分发IPA、实际上传编号、Apple处理、可安装状态及最终版本关联，均未执行 |
| 新英文iPhone宣传图 | 同一`c0c0a3a...`实际Release采图1/1、7原图；英文正文/Library/Settings/Chapters/Menu均真实；六图与像素检查、离线预览已完成 | 素材仍是本地预览，没有上传ASC；最终选择新包后需对应英语本地化核验接收状态 |
| 中文宣传图 | 新素材包保留52.1/59e真实中文底图，来源单独标记，13张中文导出/联系图与前次哈希一致 | 不能称为53.1采图；最终候选确定后，核对所展示界面仍一致再决定复用 |
| iPad | 工程`TARGETED_DEVICE_FAMILY=1,2`；旧59e/iPad13 M4/iOS18.5真实2/2、2064×2752原图已有；旧ASC记录接收1张 | **新英文实现的iPad界面/导入/目录实测及真实英文13英寸素材尚无**；旧iPad中文图不能作为新英文截图证据 |
| 审核备注 | Root本轮读回确认Notes仍是旧内容；对应11/28 `store-metadata.json`的导入、无账号、本地中文朗读及背景播放说明 | 未更新新英文行为、自动Apple语种选择、准确最终build/设备测试范围；本报告草稿未保存ASC |
| 审核附件 | Root本轮读回确认附件只有旧`eBOOK-original-review-samples.zip`；本机原件含原创EPUB/TXT、README、来源清单 | 新英文原创书尚未整理为复审双语附件；本子任务未从Apple端重新下载附件 |
| 演示视频 | Root本轮确认审核附件没有视频；本地本次检索也没有可定位的审核demo成片 | 当前候选真实视频、音轨、时间点、设备/OS/build及播放验证尚未形成；未上传视频 |
| 真机 | 旧内测有机主认可语音的历史反馈；50.1已有真实可安装记录 | 新英文候选安装/升级、英语实际发声、中文苏心、隐藏面板/锁屏继续播放尚为NOT_RUN；不需把旧功能全部重测 |
| 隐私字段 | Root本轮读回确认No Data Collected标签已发布，中英Privacy Policy URL均已保存 | 本轮无需重复发布标签或索取已填字段；页面缓存管理表述的事实修正见第七节 |
| 地区/价格/发布方式 | Root本轮读回确认USA为唯一选区、USD0、MANUAL | 不等于已公开发布或中国区准入；本轮没有改地区、价格或发布方式 |

证据入口：
[旧发布记录](../2026-11-28/RELEASE_STATUS.md)、
[旧ASC快照](../2026-11-28/asc-state.json)、
[实际52.1签名上传](../2026-11-28/public-upload.json)、
[旧iPad实测](../2026-11-28/IPAD_CAPTURE_CI.md)、
[英文交付](../../S02B/english-localization/DELIVERY.md)、
[英文实际结果](../../S02B/english-localization/ACTUAL_RESULTS.json)、
[50.1手机交付](../../S02B/epub-compatibility/PHONE_DELIVERY.md)。

旧附件本机只读核对：2718bytes，SHA-256
`7f481e39520f0bfc9d74a06350cfe7688212ad354b7e85a9bb8f0942fe28d263`。
其TXT是249bytes的CRLF版本，包内清单匹配；Pages清单的234bytes LF版另有来源。
两者不混用哈希。没有读取、打包或发送私人小说。

## 二、视频要求应怎样理解

Apple要求提供足够的复现资料，并针对需要硬件的App规定实机配对/交互视频。
eBOOK现有功能没有专用外设、账户或受限账号才能触发的路径；未发现Apple已经针对
eBOOK要求实机视频的证据。Lecture Asset因年龄功能收到的个案请求，不能迁移成
“每个App一律要交真机视频”。这是依当前实现与官方要求作出的适用性判断。
[Apple：完整审核资料](https://developer.apple.com/help/app-review/before-submitting-for-review/complete-review/)

应分开三个东西：

- **审核演示附件**：帮助审核员复现；可放文档/演示视频，与某次版本资料关联。
  [Apple附件资源](https://developer.apple.com/documentation/appstoreconnectapi/app-store-review-attachments)
- **商店App Preview**：面向用户的可选短视频；缺少它本身不是必填材料缺项。
  [Apple截图与预览说明](https://developer.apple.com/help/app-store-connect/manage-app-information/upload-app-previews-and-screenshots/)
- **机主当前包试用证据**：用于确认真机安装、发声、后台行为；模拟器截图或选声线
  单测不能代替。Apple也明确要求在可运行的设备平台上测试，而非只模拟环境。
  [Apple兼容设备测试](https://developer.apple.com/help/app-review/before-submitting-for-review/test-compatible-devices)

建议为这次本地TTS准备简短真实演示，以减少复现歧义；这是工程建议，非新增普遍
法定门槛。若Apple后续点名“真实设备视频”，则按该条消息、该最终build实际拍摄，
模拟器录像不能改名充当真机。

## 三、谁来补，按什么顺序

| 下一步 | Agent可准备/执行的部分 | 必须由机主或有设备的测试者完成 |
| --- | --- | --- |
| 本轮状态留证 | 已由Root完成撤回并读回当前52.1、旧Notes、唯一样本ZIP、隐私字段及USA/USD0/MANUAL；本子任务引用该事实，不重复操作 | 当前本项无新增机主操作；后续会话失效时再由本人在Apple页完成登录/2FA |
| 审核说明/样本 | 将下方草稿补成准确build；用现有原创中英样本整理ZIP、README、文件SHA、明确导入/发声步骤；不得加入商业小说 | 不需重新提供已保存的审核电话、密钥或重复填写普通字段；有实际事实错误时更正即可 |
| iPad缺项 | 后续授权后做当前源码的定向iPad验证和真实英文13英寸取图；不拉伸手机图、不修改图片内文字 | 若要宣称物理iPad已测，需要真实设备持有人操作；没有设备就保留NOT_RUN，不要求购买设备 |
| 新签名候选 | 后续批准执行时复用已有public bridge，固定完整源码SHA，检查最终包的双语资源/模型/声明/签名/profile与同一IPA哈希 | 无需重建证书、注册新设备或再次索取API key；新的协议/法律声明按实际规则由本人确认 |
| 手机小范围验收 | 准备仅原创样本、两种界面语言的操作卡和录制顺序；整理事实、音轨、时间点和可分享材料 | 安装/升级真实最终包，实际听英语Apple和中文苏心，检查隐藏面板、后台/锁屏、暂停继续与恢复位置 |
| 送审材料与读回 | 后续授权后完成精确build选择、备注/附件/两语言素材保存，重开页面核对接收状态及发布方式 | 机主确认事实与发行决定；不必让本人代点所有普通按钮。本轮不新上传、不重提审 |

iPad素材是具体缺项：Apple当前列明，支持iPadOS的App需至少1张13英寸截图；本项目
实际包含设备族1,2。现有中文旧图已满足旧包当时的槽位接收，不证明新英文素材完成。
新的本地化图应反映实际当前UI，且每个设备/本地化组合多数图片应展示App实际使用。
[Apple截图尺寸](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
 · [Apple截图审核说明](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/)

## 四、现有签名桥能复用，但新包还没交付

只读检查了`E:/myself/lecture_asset-ebook-device`的
`codex/ebook-device-installation@fe59897`。注册工作流已有独立
`public-prepare / public-upload / public-status-only`分支；public路径接收完整
`reader_sha`、固定marketing1.0，现有internal路径仍保留其旧冻结源码。
没有改工作流、读Secrets、触发运行或更换账号。

关键细节：`ebook_public_release.sh`使用实际
`GITHUB_RUN_NUMBER.GITHUB_RUN_ATTEMPT`生成build。**本地53.1只是当前unsigned候选；
后续上传build不保证也叫53.1。** 应记录实际新编号、源码、IPA SHA、签名核验与Apple
处理；需要时把同一个eligible包供内部测试。不能直接把53.1填进ASC，或重传已存在52.1。

旧52.1确实有签名/同一IPA三次哈希/Apple验证/接受与资格证据，这些不会自动成为
新源码的签名结果。新英文IPA的编译后en/zh资源也须在最终包确认。之后选择实际新包、
Save并重开读回；Apple每个平台版本只能关联一个build。
[Apple选择送审build](https://developer.apple.com/help/app-store-connect/manage-builds/choose-a-build-to-submit/)

## 五、最小真实演示方案（方案，不是已录视频）

建议一段约2–3分钟的连续真实操作，保留实际等待时间；若还需更长后台试用，另记
验收表，不把两分钟视频说成长期听书/温度/电量通过。录制对象必须是之后实际安装的
精确候选，不能把旧50.1手机画面或桌面WAV当作新英文包证据。

| 位置/约略时间 | 拍到的真实操作与结果 |
| --- | --- |
| 00:00–00:15 | 以TestFlight详情等可核验方式记录App版本/build；另记机型/iOS与界面语言，不展示Apple账号、设备序列号或私密书目 |
| 00:15–00:45 | 从只含原创样本的Files文件夹导入英文EPUB，打开真实英文正文；打开右下角控制，进入Chapters，选择/重新打开第三章看当前标记 |
| 00:45–01:05 | 展示英文Reading Settings的字号/行距/主题；从Library选Turn Pages并真实点/滑两侧；只在实际拍到时才写为覆盖 |
| 01:05–01:35 | 英文书选Default Voice或明确可用英语Apple声音，播放数秒、暂停/继续；中文原创样本选苏心，展示实际语速和真实出声，不另叠桌面生成音 |
| 01:35–02:10 | 隐藏朗读面板后声音继续；在真实手机切后台/锁屏片刻，记录可听结果；返回、重开样本并观察进度 |

机主现有书库必须保护，不为视频卸载App、清空书库或删除私人书。若可用设备无法避开
私人书目，缩小录像到已打开的原创样本，明确未拍导入全过程，另由实际模拟器材料
说明导入；不伪装成完整真机流程。录像前先做10秒音轨试录；若系统录屏未录到真实
朗读或锁屏过程，可由另一台设备拍摄手机和声音。若Apple明确要求外拍，就按其要求。

Agent可整理原始录制、注明设备/包/时间点、压制兼容播放副本和核验音轨，不改绘UI、
补录假操作、隐藏故障等待或替换TTS声音。优先用ASC私密审核附件；若Apple需要链接，
再选经授权且可匿名播放的HTTPS托管并验证。音频/视频、私人内容不提交公开GitHub。
目前没有成片、上传附件或可播放链接，全部**NOT_RUN**。

## 六、Review Notes更新草稿

以下仅为新包的英文草稿；方括号必须用真实结果替换后再保存。不能在签名上传或真机
步骤未完成时填“已完成”。Notes目前限制4000bytes，可写任意语言；它与面向用户的
描述、商店视频分别验收。
[Apple版本/审核字段说明](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)

```text
Candidate: version 1.0, build [ACTUAL SELECTED BUILD]. No account, login, purchase, or special peripheral is required.

This free reader opens EPUB and TXT files chosen by the user in Files. It does not provide a bookstore, book downloads, or a public content feed.

Original review samples: [EXACT ATTACHED ZIP NAME]. Save an EPUB or TXT to Files, tap + in Library, and import it. The sample stories were written for this project.

While reading, tap the bottom-right ellipsis for listening, chapters, text settings, and progress. In Chapters, choose a chapter; reopen the list to see the current chapter marker. Reading Settings adjusts text size, line spacing, and theme. Library settings choose scrolling or page turns; page mode supports swipes and side taps.

The interface follows the iOS app language: English or Simplified Chinese. This does not translate the imported book. With Default Voice, English text uses an available Apple English voice and Chinese text uses an Apple Chinese voice. Explicit voice choices take priority. Suxin (Chinese) is the bundled on-device Mandarin model, not an English model; unsupported spans can use the existing system-voice fallback with a notice. The app does not upload book text to a cloud TTS service.

Listening starts only when requested by the user. Hide closes the listening panel while playback continues; pause/resume and background audio are available. Use the separate original Chinese sample to review Suxin, and the English sample for Apple English speech.

Open Source Licenses is in Library settings. Feedback email and the optional website open externally only when requested. There is no in-app web browser, chat, ads, or runtime age-verification mechanism.

Simulator regression: iPhone 16 Pro/iOS 18.5 and iPhone 17 Pro/iOS 26.5. Physical-device checks: [ACTUAL DEVICE, iOS, BUILD, AND COVERED STEPS, OR STATE NOT RUN]. Optional demo attachment/link and timestamps: [ONLY IF ACTUALLY PROVIDED].
```

旧审核联系人已经私密填写；再次送审时只核对信息完整且仍有效，不重新索取或公开电话号码。
新英文功能、样本附件、设备范围和最后选择的包必须说同一件事。

## 七、额外发现的文案事实缺口

`docs/app/privacy.html`与11/28生成器写了“在阅读设置管理朗读缓存 / manage speech
caches in reading settings”，当前`ReaderSettings`没有缓存管理入口。下一次资料准备
应修正页面及生成器，保留真实的本地缓存/卸载说明；无需为一句文案新增功能。
本审查没有更改页面或App。许可/中国区AIGC、ICP、安全评估及其他声明由主任务
分别核对；样本ZIP或演示视频不能替代其适用材料。

待正式上架及目标地区公开核验完成后，再把真正闭环的做法沉淀成skill；本轮只记录
缺项和可执行分工，不将未执行步骤写成经验成功。
