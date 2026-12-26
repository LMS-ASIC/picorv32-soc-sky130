# PicoRV32 SoC · SKY130A 物理实现与时序分析

**项目作者 · LMS**

基于开源 PicoRV32 的 50 MHz 数字后端项目。CPU 从 ROM 启动，利用 1 KiB SRAM 暂存 UART 数据后回传。使用 OpenLane 2.0.3 和 OpenROAD 做物理实现，重点研究宏接口负载、时钟树及布线后天线修复。

**工程候选版，未达到流片签核条件。** [实验对照](docs/experiments.md) · [验收范围](docs/signoff.md) · [豁免评审](docs/waiver.md) · [实测指标](evidence/metrics.json)

| 优化 | 实验结果 |
|---|---|
| CTS 聚类大小 25 → 10 | 扇出违规数 114 → 19，最终版为 18 |
| SRAM 读口近端缓冲，内部长网分支 | 电容违例 18 → 0，后续分支消除 8 个转换时间违例 |
| 天线跳层 ECO | 15 网 / 17 脚 → 0 / 0，批量阶段 42 项 [SPEF 连通性检查](evidence/connectivity.tsv) 通过 |

| 冻结结果 | 范围 |
|---|---|
| 最差 setup / hold | +6.811 / +0.158 ns，TT 三种互连角，TNS 均为 0 |
| 实例面积 / 利用率 / 估算功耗 | 301,297 µm² / 48.804% / 10.572 mW |
| 物理验证 | OpenROAD 布线 DRC、KLayout DRC 均为 0，DEF 提取的顶层 LVS 匹配，SRAM 按黑盒处理 |
| 未关闭 | 12 个 SRAM slew、18 个 fanout，批准豁免 0。Magic DRC 在 SRAM 区域有 2,832,133 个原始标记。缺少匹配的 SRAM SS/FF 模型，部分输入超出表征范围 |

## 复现入口

在仓库根目录运行。使用 Python 3.10+。先验证行为，再考虑准备物理设计环境。

### 1. 无需 PDK 的 UART 回显

将 Icarus Verilog 的 iverilog 和 vvp 加入 PATH，执行

~~~sh
python simulate.py
~~~

预期输出含 `PASS UART_RAM_ECHO bytes=2`。测试用行为 RAM 检查 0xA5 和 0xFF 的收发及读写，波形保存在 build/。不验证 SRAM 物理实现。

### 2. 从 RTL 运行到 GDS 导出

自行准备可运行 Linux 容器的 Docker、本地 OpenLane 2.0.3 镜像及兼容的 sky130A。PDK 父目录下应有 sky130A/libs.tech 和 sky130A/libs.ref，包含 sky130_fd_sc_hd 与 sky130_sram_macros。宏为 sky130_sram_1kbyte_1rw1r_32x256_8，所需视图见 [配置](config.json)。替换命令中的父目录和本地镜像标签。

~~~sh
python run_flow.py --pdks /path/to/pdks --image efabless/openlane2:2.0.3 --split --check
python run_flow.py --pdks /path/to/pdks --image efabless/openlane2:2.0.3 --split
~~~

第一行仅加载配置，预期打印 `picorv32_soc 20 10`。第二行启用 32 路读缓冲与网络拆分，输出至 runs/ 下的新目录，检查 final/metrics.json 和 final/gds/。镜像须已存在，脚本不会拉取。拆分依赖特定综合网名，若拓扑保护报错，请重新识别端点。去掉 --split 可做读缓冲对照，结果口径随之改变。

### 3. 理解复现边界

第二步止于 KLayout.StreamOut，**不包含最终跳层、独立 UART STA、KLayout DRC、Magic DRC 和 LVS**。reference/ 保存原版图相关 Tcl、SDC 和核对脚本供审阅。跳层坐标、实例号与检查脚本依赖原始 ODB 和目录结构，不能直接套在重新布线的设计上。仓库不含这些大文件，不承诺一键复现冻结数字。当前发布包已验证回显及配置加载，未重新跑整套物理实现。

## 署名和许可

[贡献与第三方来源](NOTICE.md) · [原创代码 MIT](LICENSE) · [原创文档 CC BY 4.0](docs/LICENSE)。上游 CPU 与 UART 保留 ISC 文件头。
