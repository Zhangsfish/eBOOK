# 英文iPad采图与双语审核样本准备

2026-11-29；任务`tasks/OWNER_RELEASE_REMEDIATION.md`。此文件记录准备完成，
**本子任务没有commit、触发CI、签名、上传或手机运行**。实际结果由Root另行追加。

## 当前采图入口

沿用`.github/workflows/store-english-capture.yml`，扩展dispatch参数与原有窄push入口。
只在当前分支修改该workflow自身并push时自动运行；这用于其尚未在default branch
注册时避免无效dispatch。Root应在所有生产输入完成后统一commit/push一次。

- `reader_sha`可传精确40位SHA；留空使用此次`github.sha`。checkout与脚本再次核对
  实际HEAD、初始干净工作区和前后Sources哈希，不复用旧冻结c0c源码。
- `device=both / ipad13m4 / iphone16pro`；push默认both。只从真实已安装设备类型与
  不新于SDK的可用runtime中精确匹配，不安装、不回退到其他型号。
- iPad为iPad Pro 13-inch (M4)，要求原生2064×2752 PNG；iPhone16Pro为1206×2622。
- `unsigned_build`默认53.1，仅为模拟器Release标记。最终签名/上传build来自独立桥
  的实际run counter，须另行读回，不从这里推断可安装版本。
- 免费标准macos-15，无Apple secrets；只运行一个实际英文UI方法/设备，涵盖真实
  Files导入4本原创书、阅读、当前目录、英语设置及翻页菜单，不跑历史全套/压力测试。
- 每设备输出7张未改像素的原图和CAPTURES.json；全选范围均通过后写PROVENANCE。
  原始日志、xcresult树、模拟器路径/标识、App/模型/音频均不发布。

独立命令形式（由Root固定实际参数，不在本子任务执行）：

```sh
python3 marketing/store-english-20261129/scripts/capture_english.py \
  --reader /absolute/disposable/reader --reader-sha FINAL_40_HEX_SHA \
  --device ipad13m4 --unsigned-build 53.1 --output /absolute/english-showcase
```

XCTest仍是`StoreShowcaseCaptureTests/testCaptureSixAuthenticReleaseScenes`。
Files关键定位新增受控step名称及断言context，若大屏选择器与手机不同，FAILURE可
指出实际失败的步骤。保留既有“真实系统选择器/强制List/确切原文件/实际控件”门，
不使用导入后门、不在测试中往App书库直接填书，也不跳过失败来制造通过。

如果both范围中仅手机成功，整体仍FAIL；单设备CAPTURES可以保留真实结果，不能
称iPad已通过。实际英文字号/目录、最终图源SHA/runtime和视觉核验由Root据下载产物
记录；模拟器与真机状态分开。这里只为iPad验证/取图，不证明手机音频或签名可安装。

## 双语原创审核样本

`make_review_samples.py`只读现有原创素材与各自FIXTURES清单，输出Git忽略目录：

- English：Letters by the Lighthouse.epub、The Bookshop After Rain.txt。
- 简中：灯塔边的来信.epub、雨停后的书店.txt。
- 双语README和SAMPLES.json，含来源、实际字节/SHA及用途；不夹带模型、音频或私人小说。

EPUB保持原始字节，逐成员CRC/XML检查；TXT新副本统一UTF-8 LF，明确来源工作副本
与规范化结果的不同哈希。生成器固定ZIP creator/权限/排序/时间，检查重复生成、
每成员字节和CRC。旧样本包不改动，新输出如已存在且不同则拒绝覆盖。

```sh
python reports/RELEASE/2026-11-29/remediation/make_review_samples.py \
  --reader-sha FINAL_40_HEX_SHA --build ACTUAL_READBACK_BUILD \
  --output-dir .local-test-data/release-20261129/remediation/review-samples-FINAL_BUILD
```

签名build未知时不传`--build`，会明确写PENDING_APPLE_READBACK，不能当作已安装证据。
手机操作和真实视频稿见`PHONE_TEST_AND_RECORDING.md`，交付时由Root填写准确build。

## 本次本机准备结果

以真实准备上下文`cef52c0c3e5d1bb89e6c3d951489f3e645df63fd`生成只含样本的包，
候选绑定明确不作声明，build仍为PENDING_APPLE_READBACK。不是新包安装/测试通过。
忽略副本：`.local-test-data/release-20261129/remediation/review-samples-preparation/`。
按新增授权，逐字节复制到`docs/app/review/owner-trial-samples.zip`，未覆盖旧包。
ZIP为20,502bytes，SHA-256：
`b8af35f0ef9e062afff29fe5e70980ae81a381531ab301e18c2bfc1e0b4e201e`。
4本书、2份README和1份SAMPLES.json，共7成员；CRC/逐成员/重复生成通过。
公开HTTPS200、下载后ZIP和ASC附件接收仍由Root执行，本子任务不宣称已经发布。

## Root后续实际记录

上述为worker准备快照。Root现已匿名HTTPS200逐字节/ZIP验收（PUBLIC_READBACK.json），
并将owner-trial-samples.zip实际上传到ASC审核附件。App已由既有桥接签名为1.0(53.1)，
实际AppleVALID/APP_STORE_ELIGIBLE并向原机主内部组开放；见DELIVERY.md和SIGNED_UPLOAD.json。
新iPad采图的前两次失败保留，后续实际结果单独追加；准备检查不能替代采图通过。
