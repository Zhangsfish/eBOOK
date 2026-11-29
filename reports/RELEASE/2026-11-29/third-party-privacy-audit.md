# 第三方运行库隐私材料：有界检查

2026-11-29。**PARTIAL_EVIDENCE / FINAL_PACKAGE_CHECK_PENDING**。
这是本轮发行审查的一部分，不是重新构建、签名核验或 Apple 审批。
未下载模型、安装工具、触发 CI、上传或修改 App。

## 实际可复核的结果

现有固定文件为
`.local-test-data/s02b/downloads/onnxruntime-ios-1.28.2.zip`。
用既有 Python 标准库 `hashlib.file_digest` 和 `zipfile` 只读核对：

| 项目 | 本轮结果 |
| --- | --- |
| ZIP 字节 | 33,821,118 |
| SHA-256 | `2c2299acbb461d26d4bac4bc85985d40e7c7177ed6072703ae0846d88b0b4599`，与 `tools/suxin/scripts/inspect_runtime.py` 固定值相同 |
| ZIP 成员数 | 46 |
| `.xcprivacy` 成员 | 0 |
| `_CodeSignature` 目录成员 | 0 |

固定发布来源为
[onnxruntime-libs 1.28.2](https://github.com/csukuangfj/onnxruntime-libs/releases/download/v1.28.2/onnxruntime-ios-static-xcframework-1.28.2.xcframework.zip)。
固定嵌入源码版本、通知来源和可复现构建限制在既有检查脚本中保留。
ZIP 内没有签名目录不等于已执行 macOS `codesign` 对最终二进制的检查。

并行只读检查还在 arm64 预链接对象符号表观察到 Abseil／Protobuf 的已定义符号。
这比通知中列出名称更强，但本轮尚未将这些符号与最终 App 的保留／裁剪结果对应，
不将其提升为完整分发材料验收或所有符号均被链接的结论。

既有脱敏发行记录 `../2026-11-28/public-upload.json` 真实记录了：

- `_OrtGetApiBase` 已定义且有活动静态 archive 的 link-map 证明；
- 最终 App 无动态 ORT 依赖；
- 带 map／不带 map 的可执行文件 SHA 一致；
- 52.1 同一个签名、验证、上传 IPA 的 SHA 为
  `058bf3dd53b2b8f480245176718e891465abad45d5be5a47302b6ec4f0c1ca5b`。

这些是历史 ORT 静态链接和包身份的证据，**没有逐个证明 Abseil／Protobuf 等
具体 SDK 的最终链接范围、隐私清单或 SDK 签名材料已经满足要求**。
不能仅凭旧 Apple VALID 或开源通知存在就关闭本项。

## 官方规则及剩余工作

Apple 当前列名 SDK 包含 Abseil 和 Protobuf，并说明重新打包所列 SDK 也在范围内；
ORT 本身未直接列名。根据当前材料，应保留为需要工程核验的问题，不能无依据写成
“ORT 不在列表，所以全部不适用”，也不能只从 ZIP 没有文件推导最终 App 已违法。
[Apple 第三方 SDK 要求](https://developer.apple.com/support/third-party-SDK-requirements/)。

下一次准备最终包时，agent 可以完成：

1. 定位与签名 IPA 同一可执行文件的完整 link map 和实际 symbols，列出保留的组件。
2. 盘点这些组件的 required-reason API 使用、上游 manifest／signature 材料及版本绑定。
3. 依据实际包含范围处理缺项；若上游材料不足，准确记录，不用复制主 App 的声明冒充 SDK 材料。
4. 检查修复后最终归档／IPA 中实际随包文件及签名，分别记录 App 与 SDK 结论。

本轮未重跑新最终包的上述验收，没有新增用户填表、密钥或签字需求。
App 自身 `systemUptime` 漏声明是另一个已确认缺项，见
[总审查](RELEASE_READINESS_AUDIT.md) 与 [法律／隐私审查](review-legal.md)。
