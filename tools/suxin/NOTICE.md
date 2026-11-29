# 开源许可与源码

eBOOK 使用以下离线语音资源和开源组件。完整许可原文与本说明随 App
分发，可在“书架设置 → 开源许可”中阅读。下列源码链接由用户主动打开。

## 苏心（Suxin-Light）与中文前端

苏心模型和推理规则来自 Zongping He 发布的 TEQUILA123/suxin-light，
固定版本为 5ee2da546f3635da263602842d238d8624cb7a81。作者明确将权重与
推理代码以 MIT 许可发布。完整版权和许可见 author-LICENSE.txt。

模型与作者说明：
https://huggingface.co/TEQUILA123/suxin-light/tree/5ee2da546f3635da263602842d238d8624cb7a81

App 的原生中文前端适配作者规则，并使用 pypinyin 0.55.0 的通用汉字和词组
数据。pypinyin 的完整 MIT 许可见 pypinyin-LICENSE.txt；项目来源：
https://github.com/mozillazg/python-pinyin/tree/v0.55.0

作者注明训练架构采用 Piper VITS、教师语音来自 Fun-CosyVoice3；英文前端
可通过 Piper 使用 eSpeak-ng。此 App 不包含 Python、Piper 或 eSpeak-ng
程序，也不包含教师权重；超出原生中文前端支持范围的文本使用 Apple 系统语音。
这些来源说明不改变各自原有许可。

## ONNX Runtime

App 静态链接 ONNX Runtime。Microsoft MIT 许可与第三方许可全文分别见
ONNXRuntime-LICENSE.txt 和 ONNXRuntime-ThirdPartyNotices.txt。

二进制发布项目的固定版本：
https://github.com/csukuangfj/onnxruntime-libs/tree/8ebc5ebf92190903c274a7621ba4c96a732335ec

与二进制内嵌版本标记对应的 ONNX Runtime 完整源码：
https://github.com/csukuangfj/onnxruntime/tree/33ca9628233dc8f002435e868d4c2e9f82766ca1

## Eigen 源码取得方式

ONNX Runtime 使用 Eigen。Eigen 的相关源码按 Mozilla Public License 2.0
（MPL 2.0）提供；许可全文包含在 ONNXRuntime-ThirdPartyNotices.txt 中。
你可以通过以下固定链接免费取得源码及上游构建所用的修改，保留 MPL 对这些
源码的权利；eBOOK 未另行修改 Eigen 源码。

Eigen 固定版本 1d8b82b0740839c0de7f1242a3585e3390ff5f33 的完整源码 ZIP：
https://github.com/eigen-mirror/eigen/archive/1d8b82b0740839c0de7f1242a3585e3390ff5f33/eigen-1d8b82b0740839c0de7f1242a3585e3390ff5f33.zip

ONNX Runtime 对 Eigen 应用的上游补丁 s390x-build.patch：
https://raw.githubusercontent.com/csukuangfj/onnxruntime/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/patches/eigen/s390x-build.patch

上游补丁 s390x-build-werror.patch：
https://raw.githubusercontent.com/csukuangfj/onnxruntime/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/patches/eigen/s390x-build-werror.patch

固定依赖和补丁应用方式：
https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/deps.txt
https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/external/eigen.cmake

Eigen 原始 MPL 2.0 许可：
https://raw.githubusercontent.com/eigen-mirror/eigen/1d8b82b0740839c0de7f1242a3585e3390ff5f33/COPYING.MPL2

上述说明只涉及随 App 分发的组件，不授予任何导入书籍、第三方人物声音或商标
的权利。导入书籍由用户自行选择并保存在设备本地。
