# Pre1 至 Pre5 实验资料

每次实验保留原有目录名。查找汇报材料用中间一列，复核设计或测试结果用右侧入口。

| 阶段 | 汇报与讲稿 | 设计与验证 |
| --- | --- | --- |
| Pre1 · CPU 技术规格 | [规格 PDF](Pre1_CPU技术规格/16位流水线CPU技术规格_课件核对版.pdf) · [可编辑稿](Pre1_CPU技术规格/16位流水线CPU技术规格_课件核对版.docx) | [交付说明](Pre1_CPU技术规格/交付说明.md) · [模型核对](Pre1_CPU技术规格/模型核对) |
| Pre2 · 加法器 EDA | [PPT](Pre2_加法器EDA/Pre2_Adder_EDA.pptx) · [讲稿与答辩](Pre2_加法器EDA/四页定稿版英文讲稿与答辩提示.md) | [原始波形与分析](Pre2_加法器EDA/新素材原件) · [分段穷举记录](Pre2_加法器EDA/全量完成证据) |
| Pre3 · ISA 与部件 | [PPT](Pre3_ISA与数据通路模块/pre3_g2.pptx) · [C 部分讲稿](Pre3_ISA与数据通路模块/Pre3_C_英文讲稿_正式排练版.docx) | [文件导航](Pre3_ISA与数据通路模块/00_当前文件导航.md) · [CLA 与标志更新](Pre3_ISA与数据通路模块/设计更新_20260923) · [Vivado 验证](Pre3_ISA与数据通路模块/Vivado验证) |
| Pre4 · 数据通路 | [PPT](Pre4_数据通路设计与验证/Pre4_group2%282%29.pptx) · [英文讲稿](Pre4_数据通路设计与验证/docs/英文逐页讲稿.md) | [实现说明](Pre4_数据通路设计与验证/00_实现说明与阅读导航.md) · [操作指南](Pre4_数据通路设计与验证/Datapath_Lab_20261011/使用说明.md) · [Vivado 工程](Pre4_数据通路设计与验证/Vivado) |
| Pre5 · 控制单元 | [英文 PPT](Pre5_控制单元设计/Pre5_Group2_CU_EN.pptx) · [教师版](Pre5_控制单元设计/Pre5_第2组_教师查阅完整版.pptx) · [讲稿](Pre5_控制单元设计/Pre5_英文讲稿与答辩.docx) | [交付说明](Pre5_控制单元设计/README.md) · [分工指南](Pre5_控制单元设计/分工与准备指南.md) · [Vivado 工程](Pre5_控制单元设计/Vivado) |

## 版本与复核

Pre4 使用 v1.4 编码。AND/OR、LDR/STR 的操作码在 v1.5 中发生了对调，解读旧机器字时请使用[当时的指令表](Pre4_数据通路设计与验证/docs/ISA_v14.md)。当前实现见[核心规格](../CPU核心设计/README.md)。

[2026 年 10 月 31 日清单](../docs/archive/上传快照清单.json)按迁移前的路径记录了这五个目录的 1,197 个文件。运行 [校验脚本](../tools/verify_coursework.py) 时，脚本自动补上 `lab/` 前缀。原始日志中的绝对路径保留运行时的写法。

后续的 [Pre6 集成与上板](../Pre6_CPU集成与验证/README.md)和[期末实验报告](../docs/final-report/README.md)各有独立入口。
