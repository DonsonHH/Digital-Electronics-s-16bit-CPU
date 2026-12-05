# 2026.1 验证记录

这组记录形成于 2026 年 11 月 10 日。默认 CPU 为 v1.6 AC1，ISA 为 v1.5。此前的课程上板验收另见[11 月 2 日记录](../../CPU核心设计/验证/hardware_ac1_20261102_3dw9zgb5/result.json)。

| 证据 | 范围 | 文件 |
| --- | --- | --- |
| XSim 核心与系统仿真 | 九套核心回归、19 次工具调用、62 个用例的 72 段。九种注入错误均被检测 | [五程序逐拍](data/xsim/five_program_pc.csv) · [分段结果](data/xsim/teacher_frame_results.csv) · [显示仿真](data/xsim/board_display_2026_1.csv) |
| 100 MHz 直连验证顶层 STA | 建立 +0.683 ns、保持 +0.033 ns | [数值汇总](data/summary.json) |
| 离线时钟约束和复算 | 默认布线约 107.3 MHz，110 MHz 候选重新实现通过，125 MHz 候选建立违例。125 MHz 候选布线的固定路由估算约 118.6 MHz | [默认布线复算](data/sta/static_sweep.csv) · [候选布线复算](data/sta/candidate_sweep.csv) |
| 带 MMCM 的实板与配套 STA | 实际 CPU 时钟 100、110、115 MHz，每频点通过 62 例，各追加 20 轮。物理 S1 记录来自恢复的 100 MHz 镜像 | [VIO 原始记录](data/board) · [物理 S1](data/board/physical_s1.tsv) · [归档镜像](../../examples/ees331/images) |

每个 MMCM 频点的原始记录包括 45 条终态/套件观察、10 条测频记录和 41 条重复运行记录。测频用标称 100 MHz 的板载参考，50 ms 名义窗口，保守量化界 ±0.02048 MHz。独立诊断支路的目标为 200 MHz。115 MHz 为最高已测通过的 CPU 频点。

| CPU 镜像 | 建立裕量（ns） | 保持裕量（ns） | 板端样本范围（MHz） | 通过 |
| --- | ---: | ---: | --- | ---: |
| f100 | +0.724 | +0.045 | 99.994–100.004 | 62/62 |
| f110 | +0.367 | +0.026 | 109.998–110.008 | 62/62 |
| f115 | +0.029 | +0.032 | 114.995–115.005 | 62/62 |

all_ops、baseline、loop、memory_copy、copy_checksum 的执行周期依次为 25、17、30、15、55。三个频点的程序结果和周期计数一致。按标称频率计算的时间仅对应 CPU 执行窗口。原始资料的口径及复现入口见[中文报告](../final-report/report-zh.docx)和[板级示例](../../examples/ees331/README.md)。
