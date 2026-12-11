# r5.1 文档复建输入

此目录保存本次准备稿使用的 `architecture.json` 和 `content.json`。原 r5 核心 Word、正式文档源和 CPU 实现保持原样。

本次只在第 4.4 节补入 2026.1 行为仿真交叉复跑说明，未改变 ISA、流水时序、RTL 或验收镜像。Word 已更新目录、引用和页码，完成 59 页原生渲染检查。

复建时，以 Git 仓库 `Digital-Electronics-s-16bit-CPU` 的 `6dac3859716e46447eb682aecd86b153bb715a69` 为底稿，在独立工作副本中用本目录的两份 JSON 替换 `CPU核心设计/文档源/` 内的同名文件，沿用既有 `build_core_document.py`、图源、校验器和冻结基准。编译器需要 Git 元数据，不宜直接从 OneDrive 镜像目录启动。

编译器使用 `--independent-run` 指定本次实际运行目录 `CPU核心设计/验证记录/cpu_ac1_independent_h8o0ack7`，用 `--output` 和 `--proof-output` 输出到新路径。编译后应通过既有 Word 静态校验，再用 Word 更新域与目录、重新渲染检查；本目录不替代这一步。

62 例 ROSS 复跑和独立 48 例的证据集中位于课程目录的 `CPU教师查阅材料/工程/验证记录/cpu_teacher_ross_20261109/`。两套用例有交叠，不将数量相加。2025.2 的布局布线、功耗估计及 EES-331 实板记录仍保留原执行身份。
