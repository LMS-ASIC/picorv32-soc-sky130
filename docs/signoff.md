# 50 MHz 工程候选版验收

物理快照来自 2026-12-26 20:20 批量跳层版。20:36 复用同一网表及 SPEF 做 UART 异步约束对照，未重新布线。以下为已约束路径的工具结果，工艺条件 TT、1.80 V、25 ℃。

| RC | setup 最差 ns | hold 最差 ns | setup / hold TNS |
|---|---:|---:|---:|
| min | 6.905982 | 0.158491 | 0 / 0 |
| nom | 6.854037 | 0.160084 | 0 / 0 |
| max | 6.810726 | 0.161563 | 0 / 0 |

[最紧 setup](../evidence/setup_max_tt.rpt) 从 SRAM 下降沿发出，由 CPU 上升沿采集。最紧 hold 位于 UART 两级同步器之间。[约束](../reference/uart_rx_async.sdc) 仅排除异步输入到第一级 D，级间仍检查 setup 和 hold。

[汇总数据](../evidence/metrics.json) 中 sta 为定版分析，physical 为物理实现快照，功耗单位 W。KLayout 和 Netgen 采用验证副本，GDS 除时间戳外一致，第 49 步 DEF、网表及 ODB 匹配。顶层 LVS 的 SRAM 黑盒比对不包含宏内晶体管。Magic 使用实际 GDS，项目 magicrc 添加了 SRAM 辅助层映射。ERROR_ON_MAGIC_DRC=false 只控制流程退出，未消除错误。详见 [未关闭项](waiver.md)。
