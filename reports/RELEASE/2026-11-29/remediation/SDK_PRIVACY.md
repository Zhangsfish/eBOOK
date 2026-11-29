# SDK 隐私材料处置

2026-11-29，任务：`tasks/OWNER_RELEASE_REMEDIATION.md`。
**已实现可复用的最终包核对及真实上游Abseil材料分发；公开审核SDK隐私闭环仍BLOCKED。**
本次文档更新未修改模型/SDK二进制、升级依赖或触发CI。Root已完成下列真实归档与
签名IPA检查；不将Apple VALID作为合规结论。内部phone可继续。

## 已落地

- [audit_sdk_privacy.py](E:/myself/eBOOK-s02b/tools/suxin/scripts/audit_sdk_privacy.py)：
  直接读取真实`.app`或IPA的arm64 Mach-O、所有清单和私有link map，输出安全JSON。
  不提取/读取模型、书籍、音频；不联网、不签名。检查固定ORT ZIP SHA；分开报告供应包
  组件定义、最终exe定义和map活跃/已dead-strip符号。API probes记录stat/fstat等引用及
  指定ObjC selector；sysctl/clock_gettime只列待用途审查，不能凭符号认定收集或跟踪。
- `tools/suxin/privacy/AbseilPrivacy.bundle/`：原样分发Abseil20250814.0的上游清单，
  commit `987c57f325f7fa8472fa84e1f885f7534d391b0d`；381字节；
  SHA-256 `f232217ae9edf2ab6a541a28eff50cfe05303c2b4756fff95cca72eccbc3b898`。
  声明无跟踪、无收集、无required API；只代表Abseil，不代表ORT总包。bundle Info.plist
  是本项目资源元数据，不冒充供应方签名。
- `scripts/generate_xcode_project.py`和生成的`eBOOK.xcodeproj/project.pbxproj`显式增加
  这个小型资源bundle，未改变链接器参数、依赖版本或主App逻辑。
- `tools/suxin/privacy/upstream.json`记录版本、不可变URL/hash；`ort-deps-33ca962.txt`
  原样保存固定ORT的依赖声明。它是版本证据，不是可复现构建/完整BOM。

上游依据：[ORT固定deps](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/deps.txt)、
[Abseil精确版本清单](https://github.com/abseil/abseil-cpp/blob/987c57f325f7fa8472fa84e1f885f7534d391b0d/PrivacyInfo.xcprivacy)。

## Bridge调用及输出契约

从固定reader仓库根目录运行，ZIP由既有prepare获得：

```text
python3 tools/suxin/scripts/audit_sdk_privacy.py --app APP_PATH --link-map PRIVATE_MAP --runtime-archive .local-test-data/s02b/downloads/onnxruntime-ios-1.28.2.zip --output ARCHIVE_JSON
python3 tools/suxin/scripts/audit_sdk_privacy.py --ipa IPA_PATH --link-map PRIVATE_MAP --reference ARCHIVE_JSON --runtime-archive .local-test-data/s02b/downloads/onnxruntime-ios-1.28.2.zip --output IPA_JSON
```

`--reference`要求私有map SHA、LC_UUID及代码/数据sections SHA相同，容许归档→IPA重签名
改变签名字节。初次map由bridge负责与真实配对归档关联，脚本不会把文件名相同当成
独立的密码学证明。私有map/完整IPA不上传，JSON只写包内相对位置、hash、计数、探针
名单和阻碍，不写绝对home路径、UDID、原始map或账号数据。

默认输入/资源契约成功退出0，同时明确`public_status: BLOCKED`；这允许内部phone准备。
`--strict-public`在未闭环时退出2。输入、manifest缺失/被改、ZIP越界/重复、代码reference
不匹配退出1，stdout只有受控`EBOOK_SDK_PRIVACY_ERROR`原因。正常stdout为
`EBOOK_SDK_PRIVACY`短JSON，完整安全证据写`--output`。

## 真实本地与CI验证

环境：Windows，既有`C:/conda_envs/myenv/python.exe` Python3.11.11，标准库，未安装。

| 验证 | 结果 |
|---|---|
| `python tools/suxin/scripts/test_sdk_privacy.py` | 18/18 PASS；用明确标注的合成Mach-O/ZIP测试解析及拒绝行为，不能当iOS编译证据 |
| 固定真实ORT ZIP经新脚本runtime_evidence解析 | PASS：SHA匹配；Abseil2876、Protobuf5339定义符号；0清单/0签名目录；stat/fstat探针；没有读取模型 |
| `python scripts/generate_xcode_project.py --check` | PASS |
| iOS18.5/26.5对应真实Release arm64归档 | 均PASS_UNSIGNED_RELEASE_ARM64；两份SDK检查均验证主App清单及Abseil原始清单hash。未提供map且最终符号已剥离，所以这两份单独证据的组件最终存在仍UNKNOWN，不能当未链接 |
| 新候选bridge配对归档与SDK audit | 实际1.0(53.1)成功；no-map/with-map归档exe SHA相同。活跃map证明ORT静态链接，且ORT来源Abseil2865、Protobuf5338个活符号；组件最终存在已证明 |
| 最终签名IPA与archive reference audit | 实际执行完成；IPA/reference的LC_UUID、代码/数据sections SHA及同一私有map SHA一致；两份清单的包内路径/hash均通过。公开SDK隐私状态仍BLOCKED |
| Xcode隐私报告/Apple识别这个SDK补充资源bundle | NOT_RUN，不以资源存在冒充识别通过 |

测试覆盖真实上游清单hash、缺失/被改拒绝、manifest类型、Mach-O截断/FAT边界、定义/
导入区分、ObjC uptime、sysctl用途不臆测、重签名section稳定性/代码变化、dead-strip
分离、错误reference拒绝、IPA路径越界/重复拒绝、不读模型和不解压。

当前实际构建源码为`06c10399132e8bc82845345b22bc0e656baea417`，bridge为
`34a57fdf9a3e2a1234ae6f37a334e3168c4db0f6`；
[run46254895528](https://github.com/Zhangsfish/lecture-asset/actions/runs/46254895528)
实际SUCCESS，版本1.0(53.1)。签名IPA为69,170,555字节，SHA-256
`b0dcfcb02d5268f89ca629db22b2d347720315b69f599c8fdc127a7440a2ab0f`；
上传前后3次digest一致。Apple读回VALID/APP_STORE_ELIGIBLE，但没有重提审或公开发布。

归档/IPA共有LC_UUID为`9837cdc0dcce380d95d9908aa9069285`，代码/数据sections SHA-256
为`b7a0b4d68858b0485c709754b116d5e5762382fa8b4428362074b43ea95d57d7`；
两份检查使用的私有map SHA-256均为
`4d5bf6cb56b6dc39d862e8ebe0963b925d430d045107b0bbeeb2529f5aec7b13`。
IPA检查记录`REFERENCE_UUID_AND_CODE_SECTIONS_MATCH`。初始map与归档的关联仍依赖
bridge真实配对归档流程，脚本不声称map本身具有独立签名。

所有实际最终包均检出`_stat`/`_fstat`及`systemUptime`；主App三类原因分别为
FileTimestamp/C617.1、SystemBootTime/35F9.1、UserDefaults/CA92.1，主清单SHA-256
`dba4ec9f8d57a60579b47d5e8badb824423d5436ae0f96679f5c337213a25106`。
这些是主App的包内声明和探针结果，不验证ORT/SDK实际用途。`_sysctl`、`_sysctlbyname`、
`_clock_gettime`继续列为需上下文核查，不从符号直接推定具体行为。

安全证据：[SIGNED_UPLOAD.json](E:/myself/eBOOK-s02b/reports/RELEASE/2026-11-29/remediation/SIGNED_UPLOAD.json)、
[18.5 SDK检查](E:/myself/eBOOK-s02b/reports/RELEASE/2026-11-29/remediation/evidence/ios18.5/s02b-sdk-privacy.json)、
[26.5 SDK检查](E:/myself/eBOOK-s02b/reports/RELEASE/2026-11-29/remediation/evidence/ios26.5/s02b-sdk-privacy.json)、
[bridge归档检查](E:/myself/eBOOK-s02b/reports/RELEASE/2026-11-29/remediation/evidence/signed/sdk-archive.json)、
[签名IPA检查](E:/myself/eBOOK-s02b/reports/RELEASE/2026-11-29/remediation/evidence/signed/sdk-signed-ipa.json)。
原始私有map、IPA和账号材料未写入本报告；phone实测和视频仍NOT_RUN。

## 仍不能由agent制造的材料

1. **Protobuf精确版本清单：BLOCKED。** ORT deps固定v21.12（commit
   `f0dc78d7e6e331b8c6bb2d5283e06aa26883ca7c`）；对应上游根PrivacyInfo路径404。
   没有改用v31.1的空清单，也没从主App复制理由。当前检查不是声称整个仓库所有位置
   都不存在清单；需要供应方给出对应发行物的准确材料。
2. **ORT自己的API实际用途/清单：BLOCKED。** 固定分发ZIP无清单；固定源码两个合理
   根/objectivec路径检查404。新归档/IPA已证明stat/fstat引用与组件活跃链接，但SDK
   实际用途仍未验证，不能让Abseil空声明或主AppC617.1掩盖。
3. **供应方SDK签名：BLOCKED。** ZIP无可见_CodeSignature材料，未取得macOS供应方签名
   验证；不能用App Distribution签名补充供应方身份。未自行重签SDK冒充上游。
4. **Apple资源识别：BLOCKED。** 真实归档/IPA已验证独立资源bundle及原始清单hash，
   但这不能证明Apple隐私报告已识别或重打包SDK已满足全部要求；公开重提审前需获得
   完整适用材料及正确分发/签名方案，并验证隐私报告。内部安装测试不代表公开清关。

规则依据：[Apple列名/重打包/二进制签名要求](https://developer.apple.com/support/third-party-SDK-requirements/)、
[SDK不能借宿主清单代报API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)、
[静态SDK资源分发](https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk)、
[供应方XCFramework签名](https://developer.apple.com/documentation/xcode/verifying-the-origin-of-your-xcframeworks)。
本脚本是有界证据检查，不是完整静态分析器；默认输出保留上述BLOCKED，不声称公共审核已可通过。
