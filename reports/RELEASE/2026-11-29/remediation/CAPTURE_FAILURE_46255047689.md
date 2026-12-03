# iPad原生Files菜单角色定位与失败截图保留

2026-11-29。Root实际运行
[46255047689](https://github.com/Zhangsfish/eBOOK/actions/runs/46255047689)表明：
iPad Release编译与安装通过，UItest退出65；断言context为
`files-required-list-view`，最后scene为`files-view-menu`，selection_states为空。
此次尚未点文件，不是已经观察到的导入完成失败。Shipping源码仍是
`06c10399132e8bc82845345b22bc0e656baea417`。

## 最小harness调整

- 保留buttons的`List/列表`精确label查询优先；随后查看menuItems、staticTexts及
  otherElements中同label的实际元素。每类最多检查8个匹配，只有exists且hittable
  的控件才可点击，20秒等待仍有界。没有坐标、导入后门或App改动。
- 选中后只打印四种受控role之一，实际结果的角色信息可以保留；没有观察到的角色
  不写成已确认。若新运行仍失败，不能声称已经证明具体原生角色。
- 对每个固定原创fixture，在点击More前与等待菜单后分别添加真实XCUIScreen截图。
  后图在List断言之前保存，因此该断言失败也不会丢失实际菜单现场。
- 每张使用`store-files-diagnostic-{固定fixture}-{before|after}`名称；不复用
  成功七图前缀，不重画或合成菜单。

UI步骤失败时，Python从该失败xcresult实际导出附件到runner私密目录，只挑当前
原创fixture严格命名的一对PNG。拒绝未知前缀变体、重复/缺失、越界路径、符号链接、
错误尺寸或PNG CRC/解码异常，再逐字节复制为：

```text
ipad13m4/diagnostic-files-menu-before.png
ipad13m4/diagnostic-files-menu-after.png
```

现有artifact的PNG通配已覆盖它们，没有修改workflow。文件名、尺寸、bytes、SHA
写入原FAILURE.json的diagnostic_capture；保留原exit/context及整体FAIL，明确
`successful_core_capture=false`。不导出全附件目录、UI树、路径或原日志，也不写入
CAPTURES成功七图。正常成功时这些额外诊断仅留在私密xcresult中，公共core仍恰为7张。

## 本机检查

Python AST、正常两张PNG原字节导出、排除非白名单自动失败附件，以及重复、未知名称、
路径越界、错误尺寸、损坏CRC五项拒绝检查通过；fixture/role日志白名单通过。
上述仅为导出器单元夹具，使用既有原创iPhone PNG作为解析数据，并未冒充iPad菜单。
记录在忽略目录`release-owner-20261129/harness-tests/menu-export-unit-*`。
`git diff --check`和相对06c的Sources无差异检查通过。

本机Swift/XCTest编译、新iPad菜单截图和本轮成功七图均**NOT_RUN**。下一次由Root
固定reader06c、只运行ipad13m4。手机可安装状态及签名/21×2结果独立保留，不因
采图失败改写或阻塞手机试用。
