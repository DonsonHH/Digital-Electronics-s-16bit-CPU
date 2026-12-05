# EES-331 上板演示与复建

本示例采用 Vivado 2026.1、EES-331 和 `xc7z020clg484-1`。板壳、约束、用例和观测脚本取自 2026 年 12 月 4 日的演示包。配对的 bit/ltx 来自 11 月 10 日实板提频归档。复建时从仓库 [CPU 核心 RTL](../../CPU核心设计/Vivado/rtl) 复制 13 份正式源码，连同外围逻辑、数据、约束和 Testbench 一起暂存到工作目录。

## 仿真与实现

在装有 Vivado 2026.1 的主机上，从本目录运行。为输出指定一个尚不存在的英文路径。

```text
vivado -mode batch -source build_board.tcl -tclargs 100 sim C:/CPU_DEMO/sim100
vivado -mode batch -source build_board.tcl -tclargs 100 build C:/CPU_DEMO/build100
```

- 频点可选 `100`、`110`、`115`。`project` 只建立工程，`sim` 再运行 XSim，`build` 在仿真通过后综合、布线并生成新的 bit/ltx。
- 仿真检查两路 IP 输出的周期、测频窗口逻辑和 62 例套件。生成的工程与日志留在指定工作目录。
- [归档镜像](images)及其 IP 配置读回用于复核 11 月 10 日的实板记录。新生成的文件按本次报告保存。
- 用 Python 3.11+ 执行 `python verify_package.py` 检查归档文件与核心 RTL 的 SHA-256。

## 板上操作

接好并上电的 JTAG 目标应为 EES-331。在 Vivado Tcl Console 从本目录载入脚本，根据需要选频点烧录归档镜像。默认演示使用 f100。

```tcl
source board_demo.tcl
cpu_demo::program 100
```

将拨码高四位设为 `0000`，按 S1 锁存选择。待 PASS 亮后读取结果。

```tcl
cpu_demo::read
cpu_demo::verify all62
cpu_demo::clock 10
```

物理拨码选择用例后按 S1 重新锁存，再读取结果。高四位 `1100` 选择 checksum，低四位 `0010` 读 R1（期望 `05021232`），`0101` 读周期（期望 `05050055`）。高四位 `0000` 选择全套，低四位 `1101`、`1110` 分别读通过与目标数，`1111` 读覆盖位图。用 `cpu_demo::watch_s1 all62` 观测实物 S1 的按住和释放。200 MHz 支路用于独立诊断计数。[实验记录](../../docs/verification/README.md)

## 复建记录

2026-12-05 用本仓库入口重跑 100、110 和 115 MHz 的 XSim，各通过 62 例。100 MHz 另完成综合、布局布线和 bit/ltx 生成。实板与配套时序数据见 2026-11-10 归档。
