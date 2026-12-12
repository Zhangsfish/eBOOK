# ORT 第三方隐私材料：有界只读检查

检查日：2026-11-29。此文件保留修复前的检查结果；后续处置见
[SDK_PRIVACY.md](E:/myself/eBOOK-s02b/reports/RELEASE/2026-11-29/remediation/SDK_PRIVACY.md)。

结论：**不能签发第三方 SDK 隐私合规通过结论，也不能仅因 notices 提到库名就判违规。**
本轮实际解析固定二进制，已证明 ORT 供应包含 Abseil/Protobuf 的代码符号；
最终52.1具体保留的组件符号、SDK用途声明及供应方签名尚未闭环。

## 官方要求

Apple 当前清单列出 Abseil、Protobuf，未直接列 ONNX Runtime；要求也覆盖重新打包
清单内 SDK 的 SDK，以及二进制依赖的签名。因此不能仅凭“ORT没有直接列名”排除要求。
这是适用规则，不等同于本 App 已被判定违规。
[Apple SDK requirements](https://developer.apple.com/support/third-party-SDK-requirements/)。

隐私清单还要说明实际 required-reason API 用途；SDK 不能用宿主 App 或其他 SDK 的清单
代替自己的用途声明。静态库的资源分发需特别核对，Apple 文档提供静态 framework 方案。
[Required-reason API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)、
[静态库/清单位置](https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk)。

## 实查证据

| 对象 | 实际结果 | 结论边界 |
|---|---|---|
| 固定 ORT ZIP | 33,821,118字节；SHA-256 `2c2299acbb461d26d4bac4bc85985d40e7c7177ed6072703ae0846d88b0b4599`；46个ZIP成员；0个PrivacyInfo.xcprivacy；0个_CodeSignature成员 | 缺少供应包清单和可见签名材料已证实；不是完整macOS签名验证 |
| arm64 slice | SHA-256 `45f514c9eeb397c1047af5e00050c8e84ecd37c75c7db12854bdef48e86b2be4`；FAT容器内静态ar含索引及prelinked_objects.o | 未运行SDK、未读取模型 |
| 组件符号 | 排除STAB调试记录后，Mach-O符号表中已定义名字分别有2876个匹配Absl、5339个匹配Protobuf；示例`_AbslInternalMutexYield_lts_20250814`、`__ZN6google8protobuf…` | 已超出notices名称证据；统计为符号名字匹配，不是完整BOM或调用链 |
| API引用 | 同一预链接对象有未定义`_stat`、`_fstat`；另有`_sysctl`、`_sysctlbyname`、`_clock_gettime` | 后三者需实查用途/参数，不能自动推定为启动时间API或跟踪 |
| 52.1既有safe合同 | 59e68cf源码；1.0(52.1)；`ACTIVE_STATIC_ARCHIVE_LINK_MAP`证明活跃_OrtGetApiBase来自ORT静态归档；配对exe SHA相同 | 未保存组件级活跃符号摘录，不能证明上述全部符号在最终dead-strip后保留 |
| 本次检索位置 | 在eBOOK-s02b/.local-test-data内按IPA、map、LinkMap及eBOOK二进制文件名检索未找到最终52.1产物 | 仅表示本次检索位置未找到，不断言其他私有目录不存在IPA |
| 主App清单 | 检查时当前文件与59e68cf字节相同，SHA `171965a46dd33a6ba8198de138b178648639e503083d80fc78642c80842d1a2b`；无收集/跟踪；FileTimestamp C617.1、UserDefaults CA92.1 | 不是SDK自己的API/收集用途验收；后续App修复不回写本历史结论 |

私有实查路径（内容不复制进公开报告）：

- `E:/myself/eBOOK-s02b/.local-test-data/s02b/downloads/onnxruntime-ios-1.28.2.zip`
- `E:/myself/eBOOK-s02b/.local-test-data/s02b/bundle/NativeNotices/runtime-provenance.json`
- `E:/myself/eBOOK-s02b/.local-test-data/s02b/bundle/NativeNotices/ONNXRuntime-ThirdPartyNotices.txt`
- `E:/myself/eBOOK-s02b/.local-test-data/release-20261128/bridge/upload-46158631882.log`

安全历史证据：[public-upload.json](E:/myself/eBOOK-s02b/reports/RELEASE/2026-11-28/public-upload.json)。
Apple validate/upload/VALID/APP_STORE_ELIGIBLE 是已发生的处理结果，不证明SDK清单/签名完备。
App自身Distribution签名通过也不能替代供应方XCFramework签名验证。
[Apple XCFramework来源验证](https://developer.apple.com/documentation/xcode/verifying-the-origin-of-your-xcframeworks)。

## 剩余验收

用新候选真实最终归档和IPA，核对活跃map/最终符号、组件所用API及其来源/用途，
核对每份清单的包内实际位置和内容、Xcode隐私报告识别、供应方签名来源。
无法证明的条目标UNKNOWN/BLOCKED；不可从主App复制理由制造SDK声明。

本只读阶段使用既有Python标准库ZIP/ar/Mach-O/plist解析；无安装、CI、SDK修改或上传。
账户现状由Root实际观察：52.1已撤回，DeveloperRejected/Removed；NoData标签和中国
AIGC/security缺材料属于另外的证据层，不被本检查变成通过。
