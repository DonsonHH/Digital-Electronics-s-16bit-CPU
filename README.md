# 16 位五级流水线 CPU

这颗 CPU 在 EES-331 教学板（`xc7z020clg484-1`）上实现了顺序单发射五级流水。默认设计为 **CPU v1.6 AC1、ISA v1.5**。四个通用寄存器均可写，指令与数据存储器分别同步读出，延迟一拍。核心通过数据前递和加载互锁处理相关性。

[期末实验报告 · Word](docs/final-report/report-zh.docx) · [核心规格 r5 · PDF](docs/16位流水线CPU核心设计文档_AC1候选版.pdf) · [核心 RTL](CPU核心设计/Vivado/rtl) · [上板步骤](examples/ees331/README.md)

## 从哪里开始

| 目标 | 入口 |
| --- | --- |
| 阅读架构与指令集 | [核心设计](CPU核心设计/README.md) · [最小系统](CPU核心设计/系统/rtl/cpu_system.sv) · [数据通路交互图](examples/datapath/README.md) |
| 查找 Pre1 至 Pre5 的汇报、讲稿、源码和原始记录 | [五次实验索引](lab/README.md) |
| 演示 Pre6 的复制与校验和程序 | [汇报与波形](Pre6_CPU集成与验证/README.md) · [数码管页表与操作](Pre6_CPU集成与验证/板上可视化验证/README.md) |
| 复建期末 62 例套件 | [EES-331 板级示例](examples/ees331/README.md) · [仿真、时序与实板数据](docs/verification/README.md) |
| 查阅报告和版本变更 | [文档目录](docs/README.md) · [五人翻译与自审](docs/final-report/README.md) · [历史归档与旧路径](docs/archive/README.md) |

## 两套板级演示

| 版本 | 验证范围 | 结果 |
| --- | --- | --- |
| [Pre6 可视化演示](Pre6_CPU集成与验证/板上可视化验证/data/material_evidence.json) | Vivado 2025.2，单程序 `copy_checksum` | R1 = `0x1232`，55 个周期，8 次存储写入 |
| [期末 EES-331 套件](docs/verification/README.md) | Vivado 2026.1，62 个用例、72 个执行段 | 100、110、115 MHz 各通过 62/62，每个频点另做 20 轮复跑 |

115 MHz 是实板测试通过的最高频点，对应镜像的建立裕量为 +0.029 ns。物理 S1 清零与重跑在恢复的 100 MHz 镜像上完成。[原始采样与时序表](docs/verification/data)

## 按需下载

只复建期末演示时，可用 Git 的稀疏检出跳过历史工程和大批波形。校验脚本同时读取正式 RTL、板级示例和验证数据。请保留下列三个目录，并使用 Python 3.11 或更高版本。

```sh
git clone --filter=blob:none --sparse https://github.com/DonsonHH/Digital-Electronics-s-16bit-CPU.git
cd Digital-Electronics-s-16bit-CPU
git sparse-checkout set CPU核心设计/Vivado/rtl examples/ees331 docs/verification/data
python examples/ees331/verify_package.py
```

需要全部资料时，在同一仓库执行 `git sparse-checkout disable`。完整检出后运行 `python tools/verify_coursework.py` 可核对五次实验及 Pre6 上板材料的原始指纹。

[冻结验收标签](https://github.com/DonsonHH/Digital-Electronics-s-16bit-CPU/tree/cpu-v1.6-ac1-ees331-verified)保留 11 月 2 日的 CPU 和 EES-331 验收基线。核心 r5 沿用该实现，11 月 10 日的后续验证单独记录。
