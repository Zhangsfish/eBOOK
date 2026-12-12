# 固定源码变体的隐私声明（2026-11-30）

这两个资源包由本项目为自行构建的 iOS CPU 变体撰写，不是恢复出的供应商
原件，也不适用于既有预编译 ZIP。当前只是待构建证据确认的声明：不代表 SDK
签名、Xcode 隐私报告识别或公开上架合规已经通过。包内只有两份 plist，无可执行文件。

## 版本、来源与用途

ORT 固定为 `1.28.2` / `33ca9628233dc8f002435e868d4c2e9f82766ca1`，
依赖声明 [cmake/deps.txt](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/deps.txt)
SHA-256 为 `894bd3f342b9fa570301f1a62830751e50657ec98a22b210d176b7dbb354ccc2`。

- `ONNXRuntimePrivacy.bundle`：`FileTimestamp / C617.1`。
  iOS 的 [CMake 选择 POSIX 实现](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/onnxruntime_common.cmake#L53)。
  [env.cc](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/onnxruntime/core/platform/posix/env.cc#L357)
  的 `fstat` 读取文件长度并校验映射边界，`stat`（475、483 行）检查文件类型。
  本 App 向 ORT 传入包内 `Suxin/model.onnx`，用途为加载内部模型，未对用户展示文件日期。
  [model.cc 779–783 行](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/onnxruntime/core/graph/model.cc#L779)
  的完整 ONNX 加载路径先由 ORT 取得长度，再建立 Protobuf 文件流。
  这些是 ORT 自用的文件元数据操作，不是提供给宿主调用的隐私 API 包装器。
- `ProtobufPrivacy.bundle`：预期没有 Apple 列出的 required reason API。
  只限 `v21.12` / `f0dc78d7e6e331b8c6bb2d5283e06aa26883ca7c` 的
  **ORT 已打补丁的 libprotobuf-lite 子集**。ORT 完整运行时并不表示启用完整
  Protobuf；[USE_FULL_PROTOBUF 默认 OFF](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/CMakeLists.txt#L134)，
  [依赖配置据此选择 lite](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/external/onnxruntime_external_deps.cmake#L262)。
  原版 [map.h 1157 行](https://github.com/protocolbuffers/protobuf/blob/f0dc78d7e6e331b8c6bb2d5283e06aa26883ca7c/src/google/protobuf/map.h#L1157)
  用 `mach_absolute_time` 生成哈希种子，不能把它描述为 App 事件计时。
  ORT 自带 [protobuf_cmake.patch](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/patches/protobuf/protobuf_cmake.patch#L32)
  将其替换为 `clock_gettime_nsec_np(CLOCK_UPTIME_RAW)`，引用
  [Protobuf 上游修复](https://github.com/protocolbuffers/protobuf/commit/76d05d4cb9200c371c8894df21f37ba4060bdc8a)。
  补丁 SHA-256：`15c25dc027cdae5fabe907d1ca9d9372c654277e82c50c3c706d4f5946a6933d`。
  未打补丁的原版以及完整 `libprotobuf` 不在这个空 API 声明范围内。
- Abseil 保留上级 `AbseilPrivacy.bundle` 的精确上游声明：`20250814.0` /
  `987c57f325f7fa8472fa84e1f885f7534d391b0d`，381 字节，SHA-256
  `f232217ae9edf2ab6a541a28eff50cfe05303c2b4756fff95cca72eccbc3b898`。
  该 [上游清单](https://github.com/abseil/abseil-cpp/blob/987c57f325f7fa8472fa84e1f885f7534d391b0d/PrivacyInfo.xcprivacy)
  的 API、收集数据及跟踪域列表均为空，跟踪为 false。iOS arm64 的
  [CRC 检测](https://github.com/abseil/abseil-cpp/blob/987c57f325f7fa8472fa84e1f885f7534d391b0d/absl/crc/internal/cpu_detect.cc#L306)
  与 [随机引擎检测](https://github.com/abseil/abseil-cpp/blob/987c57f325f7fa8472fa84e1f885f7534d391b0d/absl/random/internal/randen_detect.cc#L207)
  查询 CPU 指令能力；不能仅凭 `sysctlbyname` 符号把它们归为启动时间查询。

两份本项目声明均为 `NSPrivacyTracking=false`，收集数据和跟踪域列表为空。
这以本 App 的本机推理、关闭 ORT 遥测且不向外传输内容的配置为前提；不是对上游
所有构建选项或所有使用方的通用声明。未直接复制 ORT React Native 包的清单，
因为其 UserDefaults 等用途不能自动代表此 C++ 变体。

## 打包与仍须完成的验收

[Apple 的 SDK 要求](https://developer.apple.com/support/third-party-SDK-requirements/)
覆盖 Abseil、Protobuf 的所有版本和重新封装；源码构建不取消清单义务。
[required reason API 说明](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
要求 SDK 描述自身调用，不能借用宿主 App 清单。
[API 与理由定义](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
将 `stat/fstat` 列在 FileTimestamp 类别；`C617.1` 包括内部文件的大小与其他元数据。
当前已核实用途不支持额外填入 UserDefaults、磁盘可用量或随机种子的启动计时理由。

1. 每个实际设备/模拟器构建须验证精确源码、依赖下载哈希、`Patch_FOUND`、
   `onnxruntime_USE_FULL_PROTOBUF=OFF`、关闭遥测，以及实际选中 lite 目标。
   检查构建目录的 Protobuf `map.h` 已有替换且不含 `mach_absolute_time`；仅仓库里
   存在补丁不够。ORT 在找不到 Patch 时可以留下空 `PATCH_COMMAND`。
2. 以编译输入、所选对象、最终 link map 与符号/调用来源确认声明。完整 Protobuf
   的 `compiler/importer.cc` 含 `stat`，但不在 lite 源文件列表中。若选择完整
   Protobuf、增加新调用或不能解释最终符号，须重新审核本声明。
3. 按 [Apple 静态 framework 打包说明](https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk)
   把 ORT 清单置于每个 iOS framework 根，并保存组件资源；独立 `.a` 不能携带资源。
   builder/generator 负责明确复制白名单；最终 archive 与 App 要逐项验证资源哈希和
   Xcode 隐私报告识别，不把源码目录中的文件存在视作已交付。
4. 若输出作为二进制 XCFramework 依赖使用，仍须完成真实 SDK 包签名及身份核验。
   [Apple 允许切换到自行构建并签名的版本](https://developer.apple.com/documentation/xcode/verifying-the-origin-of-your-xcframeworks)，
   但必须如实标识自己的分发身份；App 的签名不代表上游给 SDK 签名。
   签名后须重新验证最终包、App/IPA 和隐私资源，完成原生推理及既有行为回归。

资源白名单为每包的 `Info.plist`、`PrivacyInfo.xcprivacy`；本 README、AGENTS 及
目录属性文件不应复制进二进制包。真实原生构建、最终链接与签名尚待主任务验收。
