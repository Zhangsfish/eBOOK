# eBOOK 上架缺项审查：许可、隐私、年龄与地区

审查日期：2026-11-29（Asia/Shanghai）。只读核查基线为
`10c216ec2fa1e1f63d7806e9666bf21a8e41dc69`的源码与已取得发行证据。后台状态现已
补入Root同日官方UI现场读回；本文件作者未操作ASC、私人邮箱或账户。

已完整阅读两份用户指定交接：

- `E:/Elapse/docs/knowledge-transfer/release-compliance-2026-11-29/Everwhile_上架合规与关键坑_交接.md`
- `E:/myself/lecture_asset/handoff/app-store-compliance-2026-11-29/APP_STORE_COMPLIANCE_HANDOFF.md`

采用其分层核验方法，不继承任何别的App的备案例外、年龄结论或审批。以下OK仅覆盖
所述证据，GAP是已找到的具体缺项，UNKNOWN是本App适用性或当下账号状态尚未确认。
52.1的签名、已发布隐私答复和历史送审不能替代53.1的新包证据。

## 本轮Root现场读回

- **撤回已完成**：1.0(52.1)已从submission移除，导航显示`Developer Rejected`。
  这不是删除构建、提交新包或公开发布。
- 年龄为4+；Shared Location=No、Dating and Relationships=No、Age Assurance=No、
  Parental Controls=No。问卷只读查看后取消，没有保存或改动回答。
- App Privacy已发布No Data Collected；简中及英文两个商店locale均已保存隐私政策URL。
- 当前USA是唯一选择地区，价格免费$0，发布方式MANUAL。中国大陆未被重新加入。
- 中国App Compliance的Security Assessment和AIGC仍均为缺少信息。
- 本轮没有检查810账号层页面，也没有新查支持邮件；不得把这两项写成已完成或无新回信。

证据来源为Root现场操作/读回，详细受控记录与总览由Root在[本轮发行审查总览](RELEASE_READINESS_AUDIT.md)归档；
本草稿仅同步其结论，不重复进行任何后台动作。

## 优先结论

当前至少有两项agent可以直接补的真实缺项：**App使用systemUptime但缺用途声明**；
**公开隐私政策声称有不存在的缓存管理入口**。中国区仍缺本App适用性答复或相应真实
材料。年龄问卷和美国地区法律义务应分开判断，不为规避问题自动增加或删除年龄功能。

| 项目 | 状态与证据 | agent可补 | owner或外部主体需要做 |
| --- | --- | --- | --- |
| App隐私清单：计时API | **GAP**。`SuxinSpeechProvider.swift:38/89`用`ProcessInfo.processInfo.systemUptime`计算首段等待；`PrivacyInfo.xcprivacy`只有FileTimestamp/C617.1及UserDefaults/CA92.1。Apple明确将systemUptime列为SystemBootTime用途API；App内事件间隔对应35F9.1。[Apple API及理由](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype) | 补`NSPrivacyAccessedAPICategorySystemBootTime`及真实理由35F9.1，增加用途/最终包断言，重新出新包；不必删模型或计时算法。 | 不需要用户填字段或购买服务。普通工程修复可由agent完成。 |
| 公开隐私政策真实性 | **GAP**。`docs/app/privacy.html`中英均写“在阅读设置管理朗读缓存”，当前ReaderSettings没有该入口。本轮匿名HTTPS实际200，线上仍有这句。政策对主动邮件收件及网页托管边界也可更明确。 | 删除不存在的操作说明；写明主动邮件可由开发者收到地址/内容供回复，外部托管按实际处理普通访问请求。核验中英在线正文及ASC保存URL。不要为一句政策增造缓存功能。 | 只有真实支持数据处理方式与既有证据不同、需要新事实时才向owner求证。 |
| App数据流与App Privacy | **OK（源码及本轮后台读回）**。当前无账户、广告/分析SDK、App HTTP上传客户端、云TTS或内嵌浏览器；书籍、进度和Suxin推理在设备内，外部邮件/主页由用户主动开启。本轮Root已读回已发布No Data Collected及两个商店locale的已保存政策URL。新英语界面未增加上传行为。Apple不将仅设备内处理作为标签意义上的收集。[Apple定义](https://developer.apple.com/app-store/app-privacy-details/) | 继续复核新包与第三方运行库、修正在线政策正文；已读回字段不必重复发布。政策/manifest/ASC答复分别核验，不用其中一项替代其余。 | 既有相同答复的确认继续有效，无需让owner重复承诺；若实际数据处理变化才更新答复。 |
| 第三方运行库隐私材料 | **UNKNOWN，需定向补查**。固定`onnxruntime-ios-1.28.2.zip`本轮列目录未发现任何`.xcprivacy`。ONNX Runtime未直接列于Apple常用SDK名单，但其依赖相关Abseil/Protobuf在名单中，重新打包所列SDK也在要求范围；通知列表不能证明它们全部实际链接。[Apple SDK规则](https://developer.apple.com/support/third-party-SDK-requirements/) | 对最终Mach-O/link map、实际依赖、required-reason调用及包内manifest/signature作对应盘点。依据真实包含情况决定SDK材料；不能只复制主App理由或凭VALID写“全部通过”。 | 不需要先要求owner提供新密钥或签署通用保证。若确需上游技术材料，再整理具体缺口。 |
| 苏心模型许可 | **OK（明确条款）/完整训练与声音权利链UNKNOWN**。作者固定revision声明权重和推理代码为MIT；本轮从作者官方resolve URL重取README/LICENSE，bytes/SHA与11月28日记录完全一致。实际原生App不带Python/Piper/eSpeak程序，且已有许可入口/通知。MIT不等于商标、未披露训练资料或中国监管备案保证。 | 新包继续核对6项模型资源、原始MIT/pypinyin通知、原生入口和来源；不因改显示名把来源改成自研，也不把一般MIT许可当监管备案文件。 | 目前没有证据证明须为一般MIT使用另向作者付费或审批。若中国申报另要求具名授权，按具体要求取得真实材料。 |
| ORT/Eigen开源义务 | **OK（已整改事项）/新签名包待验**。11月28日固定59e原生测试实际读过五份通知及Eigen源码/补丁入口；MPL源码取得告知已补入，不是尚未整改。53.1无签名归档6+2通过记录不能代替最终签名包。[MPL §3.2](https://www.mozilla.org/en-US/MPL/2.0/#distribution-of-executable-form) | 新最终包保留同源码通知和固定源码/补丁取得方式，核对随包可读入口；不要求公开整个App，也不从使用Piper架构直接推出App必须GPL。 | 无新增必填个人材料。完整未披露训练来源仍不能写成已核验。 |
| 年龄功能、问卷和4+ | **OK（功能事实及本轮只读问卷）**。App无年龄保证/家长控制SDK或entitlement，无公众UGC/聊天/约会/定位共享/内嵌通用浏览器。Root现场读回4+、Shared Location=No、Dating and Relationships=No、Age Assurance=No、Parental Controls=No；只读取消，没有保存。4+是问卷结果，不是可以强设的发布目标。[Apple年龄定义](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)、[11月19日更新](https://developer.apple.com/help/app-store-connect/release-notes/) | 本轮字段核对已完成，不需重填；后续仅在包功能变化时再核对。不把私人导入书籍当运营方公众内容库，不为问卷添加不存在功能。 | 不应要求owner重复填写已确认的功能事实。若后台出现新的法律承诺或实际功能差异，再具体处理。 |
| 美国年龄地区义务 | **UNKNOWN，本App适用性尚无结论**。Apple于2026-06-03公布Texas机制自6月4日起恢复，涉及开发者年龄及家长同意义务；现州法§121.054有开发者验证条文。免费、离线、4+和另一个App删年龄后上线，都不足以证明eBOOK自动豁免。[Apple公告](https://developer.apple.com/news/?id=sg176nne)、[Texas现行法条](https://tcss.legis.texas.gov/resources/BC/htm/BC.121.v3.htm) | 整理eBOOK实际功能、所用Apple API和地区义务问题；按当前官方规则和具体答复更新技术方案，不自行重新接入年龄SDK。 | owner结合主管/Apple说明及必要专业判断确定美国分发的义务与处理方式；本审查不替owner作法域保证。 |
| 中国ICP/出版许可 | **UNKNOWN，目标区缺证据闭环**。此前eBOOK专属支持咨询已提交，但现有材料未包含答复/例外批准；本轮未读私人邮箱。Apple对适用App要求ICP及部分内容许可，工信部通知按境内互联网信息服务范围规定备案。用户自有文件工具与运营书城应分别说明，不能复制Lecture Asset获批。[Apple地区资料](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)、[工信部通知](https://www.miit.gov.cn/jgsj/xgj/wjfb/art/2023/art_dd783a581c9644a4aee10afa582811db.html) | 归档eBOOK本案答复；先整理App数字ID、Bundle、技术/内容边界及对应申请草稿，确认究竟需要什么材料。 | 真正要求亲签、法定身份或主体证明时由owner提供/核准；若无已核实材料不能猜姓名或复制旧App签名。批准须来自Apple/主管部门。 |
| 中国AIGC/安全评估 | **本轮后台GAP：两项均缺少信息；适用性仍UNKNOWN**。Root已现场读回App Compliance的Security Assessment和AIGC均缺少信息。既有ASC问题包含生成“人声”；本机固定TTS没有因离线自动获准，无公众传播也不能由agent擅自判定整个申报No。[Apple中国合规](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information) | 继续依据本App实际服务向适用流程说明；若需Yes，核对备案名号、授权主体/受权方，以及passed安全评估证明/报告，不能把普通手写函当上述记录。 | owner/真实模型权利主体/主管机构提供相应真实记录或本App不适用答复。agent不能产生备案号、审批结果或公章。 |
| 内容权利、出口合规 | **OK（已确认/技术事实）+新包待验**。既有owner确认第三方内容权利Yes，App不发小说库、商业小说不在测试包。当前加密用途看到CryptoKit SHA256校验/指纹，plist为`ITSAppUsesNonExemptEncryption=false`，没有新保密通信功能。 | 核对最终包同版本声明、原创样书和资源；保留许可来源。52.1法律答复不表示owner拥有私人商业小说传播权。 | 只有需要新的准确法律确认时再请owner；不要泛化为让owner重新填所有旧表。 |
| 地区、价格与发布 | **OK（本轮现场读回）**。USA是唯一选择地区，免费$0、MANUAL；中国未重新加入，目标仍中美。Root已撤回52.1并读回Developer Rejected，未提交新包或发布。 | 保存当前状态；勿把美国审过当中国批准或自动改成公开发布。后续新构建、重新送审和公开发布分别核验。 | 已确认地区/价格/方式不必重填；如发行决策变化再取得明确指示。 |
| 810账号身份信息 | **UNKNOWN，本轮未查看**。810属于中国开发者账号信息申报，独立于本App中国可售状态，不能从本轮App页面推定账号已完成或缺件。[Apple810说明](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-information-for-state-council-decree-no-810/) | 如需继续发行准备，再读账号层页面是否实际要求信息，优先复用已有核准材料。 | 只有账号实际要求且既有资料不足时，owner核准身份证姓名/号码等真实身份材料；不公开这些值，不自动签协议或作税务判断。 |

## 中国事项不能混成同一张“手写申请”

Apple当前要求适用AIGC服务提供已批准备案；第三方技术还可能要求写明本开发者的
具名授权。安全评估则是平台通过证明及正式报告。普通ICP适用性函、MIT许可和这两类
记录分别处理。标识办法将音频列入生成合成内容，且有分发平台核验规定；但具体主体
适用要结合相关服务规定，不能仅从“产生音频”跳到本App必须全部备案的确定结论。
[标识办法](https://www.cac.gov.cn/2025-03/14/c_1743654684782215.htm)、
[生成式AI暂行办法第二条](https://www.cac.gov.cn/2023-07/13/c_1690898327029107.htm)、
[舆论属性/社会动员服务安全评估规定](https://www.cac.gov.cn/2018-11/15/c_1123716072.htm)。

另一项条件缺项是生成合成内容标识：当前Suxin菜单不等于已经验证满足显式/隐式标识
要求。若主管或Apple认定适用，再依据真实使用、缓存、是否有导出路径落实相应要求；
本次不未经确认就在用户阅读界面新增提示或额外日志。

## 本轮真实复核记录

- 作者官方README：7,963 bytes，SHA256
  `80713e4677a575de278166b98a91b620ba4fefabe919b7f4bcafe804482d28d4`。
- 作者官方LICENSE：1,353 bytes，SHA256
  `c00757a3751a61e3cf5229887e183d6aa11f6ce9a1aecb6a10e20505f5a4cb6d`。
  官方来源均固定在`5ee2da546f3635da263602842d238d8624cb7a81`的
  [README](https://huggingface.co/TEQUILA123/suxin-light/resolve/5ee2da546f3635da263602842d238d8624cb7a81/README.md)
  /[LICENSE](https://huggingface.co/TEQUILA123/suxin-light/resolve/5ee2da546f3635da263602842d238d8624cb7a81/LICENSE)。
  web解析器不能读取时，已用既有Python标准库从官方HTTPS实际取得并核对；没有下载新模型。
- 当前公开`privacy.html`、`support.html`、`open-source.html`均匿名HTTPS200；前两页有
  英文区块，许可网页目前主要中文原说明。200不代表后台已保存新URL或政策无缺项。
- 固定ORT原ZIP本机ZIP目录检查未发现privacy manifest；这是SDK材料待核查证据，
  不能仅凭目录缺文件就替实际最终链接做法律结论。
- Source查询未发现App上传客户端、分析/广告、DeclaredAge/FamilyControls或内嵌WebView；
  找到`systemUptime`两处、AppStorage及App缓存修改时间用途。
- 历史52.1签名/隐私/问卷/支持案例依据为`../2026-11-28/RELEASE_STATUS.md`、
  `asc-state.json`、`LICENSE_REVIEW.md`。新53.1无签名证据依据为
  `../../S02B/english-localization/DELIVERY.md`；不是新的签名合规或真机证据。

本审查子任务仅写此草稿与局部记忆。未改App/STATUS，未发送申请、安装、签字、上传、
发布或创建技能。后续整改完成后应逐项以实际新包、后台读回和本App答复关闭缺项。
