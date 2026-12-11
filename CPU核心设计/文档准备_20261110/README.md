# r5.2 核心文档准备稿

本版修正准备稿封面的版本与日期，补齐两种板级顶层的统计边界、62例72段运行的含义及新复跑索引，并修正过时的PPT页码引用。ISA v1.5、默认AC1、五级流水时序、RTL、约束及已验收bit/ltx均保持原样。原r5定稿及r5.1准备稿保留。

`word_sources/` 保存本版JSON与编译器。封面版本和日期由 `architecture.json` 的 `edition_label` 和 `edition_date` 生成，避免再次出现文件名与封面不一致。`rebuild_word.py` 使用指定Git仓库的只读验证环境，先检查两份验证辅助模块与已审查副本一致，再加载本版文档源；不需要修改仓库中的正式r5源文件。

复建底稿为 `Digital-Electronics-s-16bit-CPU` 的 `6dac3859716e46447eb682aecd86b153bb715a69`，并保留既有Git历史、图源、冻结CSV及实板记录。用本机Python运行：

```text
python -B -X utf8 rebuild_word.py <Git仓库根目录> build --independent-run <CPU核心设计/验证记录/cpu_ac1_independent_h8o0ack7的绝对路径> --output <新的docx路径> --proof-output <新的proof.json路径>
python -B -X utf8 rebuild_word.py <Git仓库根目录> validate --document <docx路径> --proof <proof.json路径>
```

随后沿用仓库 `CPU核心设计/系统/render_word.vbs` 更新目录、引用和页码，并导出PDF检查全部页面。编译器的通过状态只代表源与正文绑定，不能替代Word原生渲染检查。本次准备稿已完成这些步骤，仍为59页、51表、12图。

本轮新增采样证据在课程目录 `CPU教师查阅材料/工程/验证记录/cpu_teacher_pc_review_20261110/`。11月9日ROSS记录保留在 `cpu_teacher_ross_20261109/`；11月10日采样复跑使用XSim命令行，两者执行身份分开。
