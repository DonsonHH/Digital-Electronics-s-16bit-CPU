# 16 位五级流水线 CPU

本项目在 EES-331 教学板上实现了顺序单发射五级流水线 CPU。默认实现是 **CPU v1.6 AC1、ISA v1.5**，目标器件为 `xc7z020clg484-1`。核心使用四个可写通用寄存器、独立的一拍同步 IM/DM、数据前递和加载互锁。STR 在 MEM 写一次，并在 WB 保留完成标签。

| 要做什么 | 入口 |
| --- | --- |
| 阅读期末实验报告 | [中文定稿 Word](docs/final-report/report-zh.docx) · [五人翻译与自审](docs/final-report/README.md) |
| 阅读正式规格和 RTL | [核心设计入口](CPU核心设计/README.md) · [r5 Word](CPU核心设计/16位流水线CPU核心设计文档_AC1候选版.docx) · [r5 PDF](docs/16位流水线CPU核心设计文档_AC1候选版.pdf) |
| 复建或演示 EES-331 | [板级示例](examples/ees331/README.md) |
| 核对实验结果 | [仿真、时序与实板证据](docs/verification/README.md) |
| 查阅阶段汇报和历史记录 | [Pre1 至 Pre6 与归档索引](docs/archive/README.md) |

## 验证结果

Vivado 2026.1 中，62 个不同系统用例的 72 个执行段通过。EES-331 分别使用 100、110、115 MHz MMCM 镜像，三频点均通过 62/62，并各追加 20 轮测试。**115 MHz 是本次板测通过的最高频点**，对应镜像的建立裕量为 +0.029 ns。物理 S1 清零与重跑在恢复的 100 MHz MMCM 镜像上验证。仿真逐拍、离线 STA、板端读数和按频率换算的时间见各自记录。[验证说明](docs/verification/README.md)

## 目录

- [CPU核心设计](CPU核心设计) 保存同一份生产 RTL、r5 规格、最小系统、工具入口及历史验收。
- [examples/ees331](examples/ees331) 保存板级外围、时钟 IP 构建入口、用例、观测脚本和归档镜像。复建从 `CPU核心设计/Vivado/rtl` 取核心源码。
- [docs](docs/README.md) 汇总期末文档、实验来源和历史索引。
- [配套成果](配套成果/Datapath_Lab网站源码) 保存交互式数据通路配套材料。
- Pre1 至 Pre6、[历史归档](历史归档)及[补充历史成果](补充历史成果/微信留存)保留对应阶段的源码和证据。

[冻结验收标签](https://github.com/DonsonHH/Digital-Electronics-s-16bit-CPU/tree/cpu-v1.6-ac1-ees331-verified) 记录 11 月 2 日的 CPU 和 EES-331 验收基线。r5 为同一实现的规范修订，11 月 10 日教师版验证补充在实验记录中。[历史版本说明](docs/archive/README.md)
