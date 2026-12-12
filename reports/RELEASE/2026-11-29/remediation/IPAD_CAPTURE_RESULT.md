# 英文iPad素材：BLOCKED_CAPTURE

2026-11-29。现有可安装手机包1.0(53.1)、App06c及双系统21项回归保持原证据。
本项是另一个实际Release采图方法，**最终未通过**，不合并进21项PASS，也不声称
已经取得当前英文iPad的完整七张图或上传了六张英文iPad商店素材。保留原iPad素材。

## 已定位的菜单问题

[46257163674](https://github.com/Zhangsfish/eBOOK/actions/runs/46257163674)，
tool `8090e13ed3b33c4071b4986defd1f4fa4900d482`、固定reader
`06c10399132e8bc82845345b22bc0e656baea417`。真实iPad13 M4、iOS18.5，
Release编译及安装PASS，UI方法FAIL/exit65。原生List未找到。

失败xcresult导出的两张实际2064×2752 PNG已逐图核读：原入口点中了左侧三点，
其菜单只有Edit Sidebar；右侧四格才是视图入口。PNG摘要和安全原始失败字段在
[46257163674.json](evidence/capture-failures/46257163674.json)。没有凭空改图片或注入书库。

随后只改采图Swift：在已观察的1032×1376pt竖屏范围内，以实际图中四格中心
821/396.5pt查询包含该位置的、唯一且hittable的真实XCUI按钮，再调用元素tap。
没有直接坐标tap或猜label。这个定位只适用该固定采图环境，不是通用文件选择器实现，
也没有进入正式App。iPhone旧查询保持。

## 最后一轮真实结果

[46258055776](https://github.com/Zhangsfish/eBOOK/actions/runs/46258055776)，
tool `924ed4f8619da2fa9f02742025ea3392b1b3f904`、同一reader06c。
原始资源准备、Release编译、安装及Files启动PASS。**UI方法FAIL/exit65**，未超时。

- 原生List实际role为button，已越过之前的菜单失败。
- 最后fixture为原创`river`（A Sunday by the River.txt），失败context
  `library-import-completion`，最后scene `files-await-library-book`。
- 实际记录：file cell/label存在且可点，cell_tapped=true，picker仍在，
  book_exists=false；没有可点Open、alert或导入中标签，未观察到完成结果。
  前一fixture记录有book_exists=true；这不把失败方法改称完整导入/采图PASS。
- 这些状态还不能唯一确定最终是原生选择命中、激活还是App导入完成问题。
  不声称已修复，也不以另一份书替换失败样本来绕过。
- 只导出了本fixture的菜单前/后两张诊断PNG，**不是失败发生后最终界面的截图**，
  更不是七张core截图。没有生成CAPTURES/PROVENANCE成功记录或重画英文iPad图。

安全字段及实际PNG摘要见[46258055776.json](evidence/capture-failures/46258055776.json)。
下载ZIP736,932bytes，SHA-256
`5a2e31ef1d459537ec58bd317252fee274fb15fae9aa1b30069da18907b7768c`，
实际下载SHA/成员路径/CRC验收PASS。原图和完整日志只留忽略目录及原CI限时artifact。

前两次失败另见[首次记录](CAPTURE_FAILURE_46253647783.md)、
[第二次记录](CAPTURE_FAILURE_46255047689.md)。所有失败都保留，不能被本轮菜单推进覆盖。

## 当前停止点

手机已交付，停止新CI、App更改和签名上传，等待机主手机/视频反馈。
英文iPad素材与其最终选择/导入原因仍是agent的公开准备未闭环项，不能让机主仅录iPhone
来代替iPad成功，也不要求机主处理测试工具。重提审前应另行完成真实iPad流程及素材；
当前不提交审核或宣称商店材料全部完成。
