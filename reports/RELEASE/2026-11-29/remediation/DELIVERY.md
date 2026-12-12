# 1.0（53.1）手机试用交付

2026-11-29。**TESTFLIGHT_AVAILABLE / WAITING_OWNER_FEEDBACK / PUBLIC_READINESS_BLOCKED / NOT_RESUBMITTED / NOT_LIVE**。
现有机主内部组已实际显示1.0（53.1）“正在测试”、有效90天。可直接在TestFlight更新，
保留原书库；机主是否已安装、本build实际朗读/锁屏/录屏仍为**NOT_RUN**，等待反馈。
旧52.1审核申请保持已移除；当前1.0草稿为“准备提交”，保留手动发布，未重新送审。

## 精确版本及可核查证据

| 项目 | 实际结果 |
| --- | --- |
| 已编译、测试和上传的App源码 | `06c10399132e8bc82845345b22bc0e656baea417` |
| 签名桥接源码 | `34a57fdf9a3e2a1234ae6f37a334e3168c4db0f6`，仅eBOOK公开候选脚本与安全证据保留 |
| 实际IPA | 69,170,555bytes；SHA-256 `b0dcfcb02d5268f89ca629db22b2d347720315b69f599c8fdc127a7440a2ab0f` |
| Apple处理 | 2026-11-29 19:06:56北京时间API回读：VALID、APP_STORE_ELIGIBLE |
| 内测组 | 后续真实ASC界面已将53.1加入原机主组，1位现有测试者；“正在测试” |
| PR | 继续[eBOOK PR12](https://github.com/Zhangsfish/eBOOK/pull/12)，未合并 |

App源码与后续采图脚本/报告提交分开记录。后续文档或harness提交不代表重新编译了App；
本包始终绑定06c。精确交付记录提交SHA由最终回复及Git历史提供，不伪造自引用SHA。

[真实签名/上传CI](https://github.com/Zhangsfish/lecture-asset/actions/runs/46254895528)
成功，旧内部0.1.0分支job跳过，没有为本任务改Lecture Asset正式App。
[SIGNED_UPLOAD.json](SIGNED_UPLOAD.json)保留实际stdout合同、配对归档、资源、同IPA三次摘要及Apple回读。
额外保留[evidence/signed](evidence/signed/ORIGIN.json)的真实安全产物；私钥、profile、IPA、
私有link map和完整日志不入Git。签名导出audit实际stage成功；没有把未导出的详细audit JSON
当作已留存文件。archive、IPA和资源验证各自的证据边界保持明确。

## 修正与真实验证

此次补齐App实际systemUptime计时所需SystemBootTime/35F9.1声明；FileTimestamp/C617.1、
UserDefaults/CA92.1保留。归档/签名桥接强制检查三类声明；添加固定上游Abseil原清单资源bundle。
模型、声音、Swift阅读器和现有书库行为未改。隐私政策改为真实缓存处理方式并说明主动反馈，
移除不存在的“在阅读设置管理缓存”入口。公开中英文政策已实际匿名HTTP200并核对Git原字节。

[真实双系统CI](https://github.com/Zhangsfish/eBOOK/actions/runs/46253647653)：

| 环境/范围 | 结果 |
| --- | --- |
| Xcode16.4 (16F6)，iOS18.5，iPhone16Pro模拟器，AppleM1 | 21 PASS / 0 FAIL / 0 SKIP |
| Xcode26.6 (17F113)，iOS26.5，iPhone17Pro模拟器，AppleM1 | 21 PASS / 0 FAIL / 0 SKIP |
| 两套arm64 Release设备归档 | 6模型资源、2 notices、3隐私类别、4编译本地化表均PASS |
| portable包装合同 | 13/13 PASS，不能代替iOS运行 |
| SDK证据解析/拒绝合同 | 18/18 PASS，明确合成Mach-O/ZIP测试，不能代替真实SDK或手机 |
| 实际桥接配对归档 | 有/无map的App可执行文件摘要完全一致；静态ORT链接证明PASS |
| 实际最终签名IPA | UUID、代码/数据sections及私有map SHA与reference一致；签名/分发合同、3次IPA摘要一致性PASS |
| 本build新的实际神经音频生成 | NOT_RUN；此次21项是既定本地化/阅读聚焦回归，不冒称模型性能测试 |
| 真机安装、首声、长听、温度/电量、视频 | NOT_RUN，待机主提供 |

原始日志/xcresult保存在忽略目录；[evidence/ORIGIN.json](evidence/ORIGIN.json)及各系统安全JSON
记录实际源与产物出处，没有把模拟器数据写成iPhone实机。

## 商店及审核材料

- 原创中英文EPUB/TXT共四本已打包，并实际上传到ASC审核附件。下载
  [owner-trial-samples.zip](https://zhangsfish.github.io/eBOOK/app/review/owner-trial-samples.zip)，
  20,502bytes，SHA-256 `b8af35f0ef9e062afff29fe5e70980ae81a381531ab301e18c2bfc1e0b4e201e`。
  七成员、ZIP CRC及HTTPS原字节核对PASS；没有商业小说或音频。
  ZIP内SAMPLES保留准备上下文cef52c0/build PENDING_APPLE_READBACK，只证明样本来源，
  不充当53.1运行结果；本交付的实际包绑定由上述签名/Apple证据提供。
- 英文商店描述、准确53.1审核说明已保存，说明中文苏心/英文Apple声音的区别，以及实机/视频尚待。
  原文见[REVIEW_NOTES_SAVED.txt](REVIEW_NOTES_SAVED.txt)、[EN_DESCRIPTION_SAVED.txt](EN_DESCRIPTION_SAVED.txt)。
- 中英文iPhone商店截图各六张，实际ASC各显示6/10；英文第一张实际预览验证为英文文案、
  英文书籍和原生英文UI。中文旧单张仅从该组移除，素材库及原始本地来源保留。
- 英文iPhone素材沿用此前真实c0c0a3a采图；相对06c的App Sources只有PrivacyInfo改变，
  没有宣称是06c新采图。详见[STORE_IPHONE_REUSE.json](STORE_IPHONE_REUSE.json)。
- 当前英文iPad采图为**BLOCKED_CAPTURE**；实际最后运行已越过菜单定位，但最后原创TXT
  未观察到导入完成，失败原因尚未唯一定位。四次失败保留，不并入21项结果，也不当成功素材。
  没有完整七图/新的英文iPad商店上传；原素材保留。[真实结果及停止点](IPAD_CAPTURE_RESULT.md)。
- [ASC_PREPARATION_READBACK.json](ASC_PREPARATION_READBACK.json)记录真实草稿状态；无视频附件，未Add for Review。

## 留给机主与仍未闭环事项

机主现在只需按[手机测试/录屏卡](PHONE_TEST_AND_RECORDING.md)更新、试读和录真实声音；
不卸载、不清库、不录私人书目。先试录10秒并回听，若系统录屏没有真实朗读音轨，
用另一台设备拍手机及真实声音。视频私下传回，不进公开仓库。

公开再提审仍有三类独立缺口：

1. **SDK材料仍BLOCKED。** 实际最终静态链接证明Abseil2865、Protobuf5338活符号；
   Abseil原清单已随包，但ORT供应方签名、Protobuf精确版本清单、ORT API用途/声明及
   Apple资源识别未核实。Apple VALID不等于这些已通过。[具体证据/边界](SDK_PRIVACY.md)。
   这是agent与上游的技术材料工作，不让机主靠手机录屏代替。
2. **中国区仍待本App适用性答复/真实申报材料。** 现有eBOOK案例保持，不新建付费服务，
   不制造备案号或复制别的App签字。只有收到相关答复或明确补件后再准备对应文件。
   [只需机主配合的具体三项](CHINA_OWNER_ITEMS.md)。中美同步发行目标尚未达成。
3. **英文iPad完整流程/素材BLOCKED_CAPTURE。** 最后一轮真实失败保留，菜单问题有推进，
   最终选择/导入原因未闭环，未上传替代英文iPad图。由agent继续负责，机主iPhone录屏不能代替。

到手机反馈及真实视频返回前，停止新增功能、换模型、重复签名上传和再次送审。
不自行合并/发布；可复用的上架经验skill留到真正公开发行并核对区域后沉淀。
