# eBOOK：撤回结果与重新送审前审查

2026-11-29，Asia/Shanghai。**WITHDRAWN / AUDIT_COMPLETE / REMEDIATION_PENDING / NOT_RESUBMITTED / NOT_LIVE**。

本轮按机主最新指令，先撤回旧申请，再完整阅读两份其他 App 的上架交接，核对当前
源码、发行记录和 Apple 后台。没有改 App、触发新构建、签名上传、重新送审或发布。
检查基线为 `10c216ec2fa1e1f63d7806e9666bf21a8e41dc69`；本轮后续提交只记录审查结果。

## 一、撤回已完成

- App：eBOOK Reader Lab；Apple 数字 ID `6838578846`；Bundle ID `com.zhangsfish.ebook`。
- 原申请：iOS **1.0（52.1）**，2026-11-28 23:48 北京时间提交，撤回前为 Waiting for Review。
- 操作：实际点击“将此版本从审核中移除”，在版本 1.0 确认框点击“移除”。
- 结果：提交列表对应一项显示 **“已移除”**；后续 App 导航显示 **“1.0 被开发者拒绝”**。
  这是主动撤回后的状态，不是 Apple 审核拒绝结论。
- 所选 build 仍为 52.1；发布方式仍为 **MANUAL**。本轮没有删 App、旧 build 或素材。
- 销售范围当前仅选 **美国**，价格 **USD 0.00**。中国大陆尚未入选，不代表中美同步已就绪。

后台事实来自本轮已登录官方页面的 CUA 实际读回；公开留档只含脱敏摘要：
[asc-readback.json](asc-readback.json)。不保存登录态、私密联系人、支持案例标识或签名。

## 二、两份经验怎样用于本 App

已完整阅读（不是只读索引）：

| 参考 | 字节 | SHA-256 |
| --- | ---: | --- |
| `E:/Elapse/docs/knowledge-transfer/release-compliance-2026-11-29/Everwhile_上架合规与关键坑_交接.md` | 24755 | `faa8c28959a09e1ef3abaec17b1c86bb5ba35b3f41d6057acc2df0393cee043a` |
| `E:/myself/lecture_asset/handoff/app-store-compliance-2026-11-29/APP_STORE_COMPLIANCE_HANDOFF.md` | 15312 | `2b52b8dfdaf101eae54ba5c1ab85063bca113bc1f1c49e343fde5a0e20ba8f77` |

可复用的是核验方法：源码、实际包、Apple VALID、送审、批准与地区可下载分别取证；
审核备注、视频、样本和截图必须对应最终包；法律答复与其他 App 的批准不能直接继承。
eBOOK 没有 Photos、Family Controls 或年龄保证功能，不复制别的 App 为那些功能准备的流程。

## 三、发现的缺项和分工

| 优先级／事项 | 现状与需要补什么 | Agent 能完成 | 需要机主／外部主体 |
| --- | --- | --- | --- |
| P0 隐私清单漏项 | `SuxinSpeechProvider.swift:38/89` 调用 `systemUptime` 计算 App 内首段等待；manifest 只有文件时间和 UserDefaults 两类，缺 SystemBootTime。 | 按实际计时用途补 `NSPrivacyAccessedAPICategorySystemBootTime / 35F9.1`，核对新归档和最终签名包。 | 无需你填资料或另买服务。 |
| P0 公开隐私政策事实不符 | 中英文政策声称“在阅读设置管理朗读缓存”，实际没有此入口；本轮匿名访问仍能看到。 | 改页面和生成器，保留真实本地存储／删除说明，明确主动邮件与外部网页边界，再核对线上正文。 | 现有事实无变化时，无需重新提供联系人或承诺。 |
| P0 最终包尚未形成 | 52.1 是旧中文签名送审包；新英文 53.1 只是无签名候选，不是 Apple 已可选 build。 | 先修已确认缺项，再复用现有签名桥；核对精确源码、IPA 哈希、双语资源、模型、通知、profile、资格和实际 build；选择后保存并重开读回。 | 仅遇到新法律协议或签名权限问题才需本人处理，不需重新索取已用密钥。 |
| P1 第三方 SDK 隐私材料 | 固定 ORT 原 XCFramework ZIP 没有 privacy manifest；Apple 列名 SDK 的实际链接及重新打包适用性需要定向核对。不能因 VALID 就写全部通过。 | 用现有 binary、link map、固定上游源码核对并明确待补材料。见 [专项检查](third-party-privacy-audit.md)。 | 当前不需要机主填表。若需上游材料，先列清具体内容。 |
| P1 审核演示和当前包手机证据 | 现场附件只有旧原创 EPUB/TXT ZIP，没有视频。新英文包的真机英语发声、苏心、后台／锁屏尚未验证。 | 已写录制方案、时间点和 Notes 草稿；可整理样本、检查音轨、压制和附到私密审核材料。 | 新包可安装后，用真实 iPhone 操作并录到实际声音。Windows 上无法代替你操作这台手机；不卸载、不清书库。 |
| P1 中英／iPad 材料一致性 | 英文 iPhone 新图已本地完成，未传 ASC；新英文 iPad 实测与原生截图尚无。旧中文图来自 52.1，必须保留来源区别。 | 做定向 iPad 验证与英文采图，整理双语原创样本及最终 Notes，按实际新包上传／读回素材。 | 不要求购买 iPad；没有物理设备就不声称真机 iPad 已测。 |
| 中国大陆合规 | 后台 **AIGC 和安全评估均“缺少信息”**；ICP／纯离线 TTS 的本 App 适用性还没有可据以关闭的答复。 | 整理本 App 技术事实、标识和具体问题，依据真实答复准备对应文件。此前支持咨询记录保留；本轮没有新查邮箱，不声称没有新回复。 | 若被要求亲签、法定身份或模型备案／具名授权／安全评估记录，需要本人或真实权利／主管主体提供。普通手写说明、MIT 和其他 App 例外不能替代这些材料。 |

计时 API 的理由已从 Apple 官方文档 JSON 实际核对：`systemUptime` 属于 SystemBootTime，
35F9.1 用于 App 内事件间隔／计时。这是当前使用场景的对应判断，尚未实施或验证新包。
[Apple required-reason API 文档](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)。

## 四、年龄和已经完成的事项

- 本轮实际打开当前问卷读回：**4+；家长控制 No；年龄保证 No；共享位置 No；约会与人际关系 No**。
  其余公众 UGC、聊天、社交、通用网页访问和广告也为 No。只读后取消，未改答复。
  不用为这次审查重填这些字段，也不自动添加年龄 SDK。
- 隐私标签已 **Published / No Data Collected**；简体中文和 English (US) 均保存同一公开政策 URL。
  标签已保存不等于 manifest／政策正文也已完整正确。
- 旧第三方内容权利声明已保存；审核联系人仍有私密字段，本轮不公开值或重复索取。
- 作者固定版本 README／LICENSE 本轮重取哈希与旧许可核验一致，明确模型权重和推理代码
  MIT 使用许可仍有依据。不通过改名规避来源或监管；也不把 MIT 扩展成未披露训练／声音权利链担保。
- 当前范围只有美国，没有发现需要本轮去办理 EU 上架的任务。美国地区年龄义务的法律适用
  与 Apple 问卷分开记录为未闭环事项，见 [法律与隐私审查](review-legal.md)，不凭 4+ 推导豁免。

## 五、视频怎么补

为这次本地语音准备真实演示很有价值，但 Apple 没有规定所有 App 一律附实机视频。
Lecture Asset 的具体追问不能直接视为 eBOOK 已收到同样要求。Apple 对需要外设的 App
另有实机交互视频要求；eBOOK 当前没有专用外设。
[Apple 完整审核资料说明](https://developer.apple.com/help/app-review/before-submitting-for-review/complete-review/)。

建议等实际最终包进入 TestFlight 后录约 2–3 分钟：包版本、原创样书导入、同步目录、
左右点按翻页、英文系统语音、中文苏心、收起面板继续播放、后台／锁屏与暂停继续。
先做 10 秒试录确认真实音轨；若系统录屏录不到声音或锁屏，就用另一台设备拍摄。
保留真实等待，不用桌面 WAV 替换手机声音。更长的耐听／温度／电量试用另记结果。
详细操作卡和未发送的英文 Notes 在 [审核材料审查](review-materials.md)。

商店 App Preview 是另一个可选宣传素材，不能拿它与审核演示附件混为一项。
当前没有成片、上传附件或新的手机结果，均为 **NOT_RUN**。

## 六、验证范围与下一轮入口

本轮实际完成：撤回、后台设置读回、两份完整文档／源码／历史包证据审查、公开网页匿名
HTTPS 检查及官方规则核对。公开隐私／支持／许可页均 200；详情见
[public-checks.json](public-checks.json)。没有运行新的 iOS 构建或自动化测试。

保留既有真实结果：App `c0c0a3aab58d0e7021b9a97a34c863ca9310ead9` 的 unsigned 1.0(53.1)，
iOS 18.5 与 26.5 各 **21 PASS / 0 FAIL / 0 SKIP**；英文 Release 采图 1/1、7 PNG。
[英文交付](../../S02B/english-localization/DELIVERY.md)。这些结果不覆盖之后的隐私整改或最终签名包。

后续先补两项确定隐私缺项并关闭 SDK 材料问题，再形成实际签名候选；随后进行当前包
手机／录制和素材核验。中国事项单独等真实适用性答复或相应材料，不能用录屏替代。
新桥的 build 来自 run counter，**不要预先承诺下一次 Apple 上传仍叫 53.1**。

本轮在审查交付处停止，不自动重提审。原 11 月 28 日提交记录完整保留为历史。
待 App 真正批准、发布并核验目标地区公开可下载后，按机主要求将本 App 与两份经验
中已闭环的事实整理成“上架踩坑”skill；现在只记候选清单，不提前写成成功经验或创建定时追踪。
