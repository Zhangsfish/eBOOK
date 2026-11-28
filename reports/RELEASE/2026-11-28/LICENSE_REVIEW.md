# 首次公开分发：模型、前端与运行库许可核查

日期：2026-11-28（Asia/Shanghai）。授权入口：
[APP_STORE_FIRST_RELEASE](../../../tasks/APP_STORE_FIRST_RELEASE.md)。
初始修复基线 HEAD：`82d456157fd2ba5f9d60dcb8e326748881d2d05a`；下方本地验证
在该基线加当时尚未提交的许可修复上执行。后续同日原生验证的准确提交另见下节。
现有手机内部50.1的 reader 为 `dfbcc0f9204a47960e16bb4a3270c9811a7da697`。

## 结论与适用边界

苏心作者的 MIT 声明明确包含模型权重；当前原生 App 没有打包 Piper/eSpeak
程序。已找到的明确整改项是 Eigen/MPL 2.0 的源码取得告知，现已补入随包说明，
并由另一工作项增加用户可达的本地许可入口。本地准备和故障注入验证通过；
后续原生归档/界面证据见下节，签名/上传和公开分发审查仍须分别记录。
本报告不把素材检查等同于 Apple 审核或完整权利保证。

## 同日补充：使用和改名是否有授权依据

针对owner询问“苏心这样使用是否违法；否则是否改名AM”，再次独立读取了官方
固定revision和当前`main`的API、README、LICENSE，以及实际准备manifest和两轮
原生构建的运行库provenance。当前`main`实际仍为
`5ee2da546f3635da263602842d238d8624cb7a81`，README和LICENSE的bytes/SHA与
本报告所列固定版本逐字相同，没有新许可或额外NOTICE文件。

**可向用户说明的准确结论：** 按已核验的作者公开MIT许可，把该固定模型用于
本App并随包分发有明确授权依据；可以商业使用，不需要因为使用行为本身而改名。
应保留完整作者版权和许可通知，目前已经随App提供。没有依据把它简单判为
“用了GPL架构就违法”。这也不等于已审计全部训练数据或保证所有法域的法律事项。

MIT通知义务针对版权和许可文本，不要求阅读器中的声线显示名必须固定为“苏心”。
官方README和LICENSE中未发现额外商用审批、付费、强制冠名或禁止另设显示名的
条款。因而“AM”可以是App自定的显示名，但不能用改名替代授权、删除作者通知或
把原模型来源改写成自研。若保留原名也只是标识实际使用的模型，不代表作者背书。
本次没有进行任何名称的商标注册检索；MIT文本不是额外商标/人物声音权利的保证。

完整训练文本、参考声音授权链和确切教师版本仍未由作者披露，保持“未完整核验”
边界。本次未找到具体限制当前苏心权重商用/再分发的相反条款，因此不将这项未知
自动改写为“已证明不能发布”，也不把作者的MIT声明扩张为对所有第三方权利的担保。

**实际履行证据已有更新：** 源码
`59e68cf42d7e0b42eb637e59cc6049281c24577d`的iOS18.5
[run46157221972](https://github.com/Zhangsfish/eBOOK/actions/runs/46157221972)和iOS26.5
[run46157218227](https://github.com/Zhangsfish/eBOOK/actions/runs/46157218227)
均已实际completed/success，各2/2真实UI方法PASS、0fail/0skip；许可方法逐项读取
五份随包文本及Eigen版本/源码/补丁地址，归档严格6+2通过。两轮构建provenance的
`Integration-NOTICE.md`均为3,206 bytes、SHA256
`0af259f2dd9b4589e03cf45242f54b55748028867b91a55efd27540d3f624ac7`。
所以已查明的MIT通知和Eigen/MPL源码告知要求有实际归档及用户可读验证，
不能再将该具体缺口写成“尚未补入包”。详见[native-ios18](native-ios18.json)、
[native-ios26](native-ios26.json)和[截图证据](SCREENSHOT_EVIDENCE.md)。

**中国区申报是独立事项。** 模型版权/开源许可不能替代中国区AIGC、安全评估、
备案适用性或App Store Connect的真实声明。把显示名改成AM同样不会改变语音
生成的技术功能及申报事实；本报告不对这些监管事项作通过结论，沿发布主任务的
实际Apple支持答复和owner材料处理。

## 苏心权重和前端

- 固定来源：TEQUILA123/suxin-light，revision
  `5ee2da546f3635da263602842d238d8624cb7a81`。
- [固定作者 README](https://huggingface.co/TEQUILA123/suxin-light/blob/5ee2da546f3635da263602842d238d8624cb7a81/README.md)
  第188行明确：“权重与本推理代码为 MIT”。2026-11-28直接取得7,963 bytes，
  SHA256 `80713e4677a575de278166b98a91b620ba4fefabe919b7f4bcafe804482d28d4`。
- [固定作者 LICENSE](https://huggingface.co/TEQUILA123/suxin-light/blob/5ee2da546f3635da263602842d238d8624cb7a81/LICENSE)
  1,353 bytes，SHA256
  `c00757a3751a61e3cf5229887e183d6aa11f6ce9a1aecb6a10e20505f5a4cb6d`，
  与实际 `Suxin/author-LICENSE.txt` 一致。MIT允许复制、修改、分发和销售，
  条件是保留版权及许可通知。
- 模型为 `zh_en-suxin-light.int8-excldec.onnx`，67,260,202 bytes，SHA256
  `5dbe3500e7d36835e073dad4f3502a579ae497f62c0a6574c736345237e1e7aa`，未替换。
- 原生前端为 `Sources/ReaderCore/SuxinFrontend.swift`；准备脚本只消费作者模型/
  配置/许可及固定 pypinyin0.55.0 wheel中的通用字典。不执行wheel代码，不随包带
  Python、Piper、eSpeak或英语G2P程序。混读/不支持范围仍由现有Apple系统语音适配。
- [pypinyin0.55.0官方MIT许可](https://raw.githubusercontent.com/mozillazg/python-pinyin/v0.55.0/LICENSE.txt)
  实际随包为 `Suxin/pypinyin-LICENSE.txt`，1,105 bytes，SHA256
  `1e6c90014b4912815c296ee64bb6f6280af47e6d4c5d80e86232dfc5defe764c`。

作者列出的Piper VITS训练架构为GPL3，英文G2P可经Piper调用eSpeak；这与实际分发
GPL程序、模型作者对权重的MIT声明、教师输出训练来源是三个不同问题。
[Piper官方说明](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/LICENSING.md)
明确其引擎许可不自行授予或增加声音模型权利。不能仅因模型采用Piper架构而要求
整个App使用GPL或新增GPL源码要约，也不能由此替作者解除其权利义务。

作者注明Fun-CosyVoice3教师蒸馏，且未包含教师权重；当前
[官方教师模型页](https://huggingface.co/FunAudioLLM/Fun-CosyVoice3-0.5B-2512)
标Apache2.0。苏心所用确切教师版本、完整训练文本/参考声音链未披露，故没有完整
审计其来源的证据；本次未发现具体的非商业、禁止蒸馏或禁止苏心权重再分发条款。
此信息边界本身不构成已证明的分发禁止，也不升级为完整训练数据权利PASS。

## ONNX Runtime 和 Eigen 源码告知

固定SPM发布revision：`8ebc5ebf92190903c274a7621ba4c96a732335ec`；
[发布包定义](https://raw.githubusercontent.com/csukuangfj/onnxruntime-libs/8ebc5ebf92190903c274a7621ba4c96a732335ec/Package.swift)
指定iOS静态XCFramework，ZIP SHA256
`2c2299acbb461d26d4bac4bc85985d40e7c7177ed6072703ae0846d88b0b4599`。
原ZIP无许可通知，两slice均内嵌`git-commit-id=33ca962`。同一完整源码
`33ca9628233dc8f002435e868d4c2e9f82766ca1`的Microsoft MIT和ThirdPartyNotices
已按字节/SHA固定准备，保持原有两项声明：

| 文件 | bytes | SHA256 |
| --- | ---: | --- |
| ONNXRuntime-LICENSE.txt | 1,073 | `2f07c72751aed99790b8a4869cf2311df85a860b22ded05fa22803587a48922c` |
| ONNXRuntime-ThirdPartyNotices.txt | 325,054 | `0e07b95f3a8d6230037707c5c4a2b554d12c4cb67369669ac255635528ffcee2` |

历史Microsoft tag404、原ZIP零通知与“未重现二进制/非完整平台BOM”的边界继续保留在
既有S02B证据及`runtime-provenance.json`，不借本次修复改写历史结果。

实际device静态库可读到804条含Eigen的符号/字符串。同源码
[deps.txt](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/deps.txt)
钉住Eigen revision；[eigen.cmake](https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/external/eigen.cmake)
应用下面两份补丁。随包ThirdPartyNotices含MPL2全文，其第594–607行对应
[MPL2 §3.2](https://www.mozilla.org/en-US/MPL/2.0/#distribution-of-executable-form)，
要求使接收者可取得相关源码并告知取得方式。本次在`Integration-NOTICE.md`增加
完整固定URL，并明确源码的MPL权利、上游修改及eBOOK未另改Eigen；不要求公开整个App。

实际获取核对的源码与补丁如下；链接均可直接免费取得，无账号或付费步骤：

| 来源 | bytes | SHA256 |
| --- | ---: | --- |
| [Eigen固定源码ZIP](https://github.com/eigen-mirror/eigen/archive/1d8b82b0740839c0de7f1242a3585e3390ff5f33/eigen-1d8b82b0740839c0de7f1242a3585e3390ff5f33.zip) | 4,075,744 | `6a60d76351f97132669daeeb721d6bf14b008101883ad2d687a3201c5c461eb0` |
| [s390x-build.patch](https://raw.githubusercontent.com/csukuangfj/onnxruntime/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/patches/eigen/s390x-build.patch) | 17,794 | `6d41f4504f665bc591336c668a1aa16ffc5e0f02fe9c2f9c46c6f5660b54c849` |
| [s390x-build-werror.patch](https://raw.githubusercontent.com/csukuangfj/onnxruntime/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/patches/eigen/s390x-build-werror.patch) | 610 | `a1a7b0ca8382cb00542587b6bc725f59abd59ad5bb491825f7876ad6e344ef0b` |

Eigen ZIP的SHA1另与ORT deps.txt逐字匹配：
`05b19b49e6fbb91246be711d801160528c135e34`。原始
[Eigen MPL许可](https://raw.githubusercontent.com/eigen-mirror/eigen/1d8b82b0740839c0de7f1242a3585e3390ff5f33/COPYING.MPL2)
也有固定URL。

## 本次实现和验证

修改范围：`tools/suxin/NOTICE.md`、`tools/suxin/scripts/inspect_runtime.py`、
`scripts/verify_release_bundle.py`、`Tests/Packaging/test_release_bundle.py`及
就近任务记忆。本次未编辑App界面、CI分发脚本、版本、模型或签名流程。

准备脚本要求说明保留三条固定源码/补丁URL，将说明本身的bytes/SHA加入运行库
provenance；校验器继续要求六项精确模型文件、两项固定同源码通知和严格文件集合，
新增对源码说明哈希元数据的必需检查。未增加模型资源、改为宽松匹配或降低检查范围。
外部源码/补丁仅是取得入口，不作为App运行依赖。

环境：Windows，既有`C:/conda_envs/myenv/python.exe` Python3.11；无新安装。

| 命令/检查 | 结果 |
| --- | --- |
| `python -m unittest discover -s Tests/Packaging -v` | PASS，7/7；包含说明篡改、缺少说明哈希、模型篡改、运行库通知篡改及未列入资源/书籍/音频/密钥拒绝 |
| `python tools/suxin/scripts/inspect_runtime.py --archive .local-test-data/s02b/downloads/onnxruntime-ios-1.28.2.zip` | PASS，原ZIP SHA、两slice stamp、2项同源码通知重新核验；实际生成新版说明/provenance |
| `validate_resources(.local-test-data/s02b/bundle)` | PASS_PREPARED_RESOURCES：仍为6+2；模型SHA保持`5dbe3500…`；不是iOS归档验收 |
| 随包说明与canonical NOTICE逐字节比较 | PASS；本机准备时3,206 bytes，SHA256 `0af259f2dd9b4589e03cf45242f54b55748028867b91a55efd27540d3f624ac7`（实际构建会重新计算，换行字节以该构建为准） |
| `git diff --check` | PASS |
| 本次实际公共候选包iOS归档/许可UI/签名上传 | 本子任务NOT_RUN，由发布主任务记录，不使用旧50.1冒充 |

公共页面和许可UI应复用canonical NOTICE中的这些来源链接。新包必须重新运行严格
归档检查，并实测书架设置能打开完整许可和Eigen源码告知；独立审查仍由发布主任务处理。
