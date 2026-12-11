# 数据通路交互图

下载本目录后，用浏览器打开 [index.html](index.html)。选择模块查看接口与 RTL，点击连线追踪信号的来源和接收端。查看 Pre4 课堂版本可用[当时的操作说明](../../lab/Pre4_数据通路设计与验证/Datapath_Lab_20261011/使用说明.md)。

网页内嵌 2026 年 10 月 14 日的 AC1 模型。[来源记录](provenance.json)列出版本和原始指纹。[source](source) 保存对应的 RTL 快照。后来的 [正式核心](../../CPU核心设计/Vivado/rtl) 更新过 `datapath_core.sv` 和 `sync_memories.v`，板级工程从正式核心取源。

## 用当前 RTL 生成对照数据

从仓库根目录执行以下命令，脚本默认读取 `CPU核心设计/Vivado/rtl`。

```sh
python examples/datapath/sync_current.py
```

输出保存在新建的 `examples/datapath/build/` 中。`data/` 包含模型、SVG 与变动连线，`source/` 包含用于生成模型的 13 份 RTL。再次运行时可用 `--output` 指定另一个新目录。`--source` 接受包含 `Vivado/rtl` 的核心设计目录。

脚本根据既有 AC1 拓扑生成对照文件，保留随仓库发布的网页和快照。板级验证见 [EES-331 示例](../ees331/README.md)。
