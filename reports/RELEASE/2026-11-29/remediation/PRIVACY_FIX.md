# 确定隐私缺项修复

日期：2026-11-29（Asia/Shanghai）。任务：`tasks/OWNER_RELEASE_REMEDIATION.md`。
基线：`cef52c0c3e5d1bb89e6c3d951489f3e645df63fd`。
状态：**IMPLEMENTED / LOCAL_CHECKS_PASS / NATIVE_ARCHIVE_PENDING / PUBLIC_READBACK_PENDING**。

## 变更

1. `Sources/eBOOK/PrivacyInfo.xcprivacy`增加
   `NSPrivacyAccessedAPICategorySystemBootTime`及理由`35F9.1`。
   `SuxinSpeechProvider`使用`systemUptime`测量App内首段等待，符合此计时间隔用途；
   不改模型、计时实现、朗读状态或用户数据。
   [Apple API与用途理由](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)。
   原FileTimestamp/C617.1、UserDefaults/CA92.1、无跟踪、空收集声明保持不变。
2. 修正`docs/app/privacy.html`中英政策与其原始生成器
   `reports/RELEASE/2026-11-28/scripts/prepare_materials.py`：移除不存在的“阅读设置管理缓存”
   入口，改为书架移除书籍/进度、App自动限制缓存大小及iOS管理卸载数据；说明用户
   主动发邮件时开发者会收到所发送地址和消息用于回复，App不自动附上书籍、音频、
   日志，邮件服务与网站托管方按各自政策处理消息/普通访问记录。
   没有新增App采集、网页埋点或缓存管理功能，未改既有No Data Collected后台答复。
3. 生成器新增`--privacy-only`，只生成政策，提前返回而不生成其他页面或私人声明。
   本轮政策更新时间为2026-11-29；历史审查结论及旧签名声明未改写。
4. 在共用`validate_resources(app, expected_root=None)`入口强制调用新函数
   `validate_privacy_manifest(app)`，解析**实际App根目录**的资源，核对三项精确用途、
   无跟踪及空收集；不是仅查文件存在或只查Source。既有device/integration归档入口
   和使用该validator的签名桥会继承此检查，无需本子任务改workflow。

`validate_privacy_manifest`返回字段为`privacy_manifest_sha256`、
`privacy_required_reason_categories_verified`、`privacy_required_reasons`。
`validate_resources`保留原6项模型和2份运行库通知校验，并带回上述元数据。
该函数只检查App自身manifest，不限制其他SDK资源bundle内的独立`.xcprivacy`；
SDK材料另由专门检查处理，不把本修复当作整个第三方依赖的隐私审计通过。

## 实际本机检查

环境：Windows、既有`C:/conda_envs/myenv/python.exe`，Python3.11.11；无新安装。

| 命令或检查 | 实际结果 |
| --- | --- |
| `python -m unittest discover -s Tests/Packaging -v` | **13/13 PASS**，零失败；原11项加2项隐私缺失/错误用途/跟踪故障注入方法 |
| 真实源manifest经新解析器检查 | **PASS_SOURCE_ONLY**，3类别；不是归档或IPA检查 |
| `python reports/RELEASE/2026-11-28/scripts/prepare_materials.py --privacy-only` | **PASS**，实际执行两次 |
| 双语政策事实断言 | **PASS**，虚假缓存入口两种语言均消失；邮件收件、IP访问边界及英文区块存在 |
| 重复生成政策 | **PASS**，SHA256两次相同：`3a112e6ba664700ffb2a9d17b3338998bd0ef5855818a31e6a69b7692d3c4c26` |
| 非政策网页保护 | **PASS**，support/open-source/index/.nojekyll生成前后哈希不变 |
| `git diff --check` | **PASS**，仅有已有换行规范提示 |

测试使用小型原创建包fixture，不冒充真实模型、iOS运行或实际App归档。
本机未触发CI、未签名、未上传、未操作ASC或发布网站；新的归档/最终IPA必须实际
通过上述断言，线上政策也须在Root发布后匿名读回。已有52.1和无签名53.1的旧证据
不能替代本次manifest变更后的新包验证。Root统一提交、构建、签名与手机交付。
