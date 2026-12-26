# 来源与授权

- 项目有权授权的原创 RTL、测试、配置、脚本及代码示例适用根目录 [MIT](LICENSE)。README、NOTICE 和 docs 下的原创说明文字适用 [CC BY 4.0](docs/LICENSE)。原始工具输出及第三方材料不纳入上述授权。
- [PicoRV32](src/vendor/picorv32.v) 与 [PicoSoC simpleuart](src/vendor/simpleuart.v) 来自 [YosysHQ/picorv32](https://github.com/YosysHQ/picorv32)。分别保留 Claire Xenia Wolf 2015、2017 的 ISC 许可声明，以文件头原文为准。未确认上游提交号。
- SKY130A、标准单元、OpenRAM 宏实现与时序库、OpenLane、OpenROAD、KLayout、Magic、Netgen 和工具镜像均不随仓库分发。使用者自行取得并遵守相应版本的许可。src/sram_macro.vh 仅声明接口。
- LMS 负责实验方案取舍、关键流程运行、报告判读和复现验收。SoC 接线、脚本编写、自动验证和文档整理使用了 Codex 辅助。
