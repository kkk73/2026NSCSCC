# 2026NSCSCC

面向 2026 龙芯杯的 LoongArch CPU 前端实验。当前发布取指和指令缓存两个可独立仿真的模块，尚未集成为完整 CPU。

| 模块 | 实现 | 测试入口 |
| --- | --- | --- |
| [取指](rtl/fetch.v) | 按 16 字节对齐请求指令行，支持下一行预取和外部 BTB 目标输入 | [Verilog 测试台](sim/tb_fetch.v) |
| [指令缓存](rtl/icache.v) | 默认 16 KiB、四路组相联、每行 16 字节，使用 AXI 读通道 | [C++ 测试台](sim/tb_icache.cpp) |

## 运行仿真

在 Linux 下安装 GNU Make、Icarus Verilog、Verilator 5 和支持 C++17 的编译器。在仓库根目录执行以下命令。

```sh
make test
```

也可分别运行 `make fetch` 和 `make icache`。取指记录写入 `build/fetch.log`。使用 GTKWave 打开 `build/tb_fetch.vcd` 或 `build/icache_verilator.vcd` 查看波形。

测试检查仿真能否结束、取指是否产生译码记录以及波形是否生成。尚未逐条比对指令，流水线冲刷与暂停交互、缓存替换行为仍需验证。

## 集成与许可

[icache.v](rtl/icache.v) 已包含 [icache_way.v](rtl/icache_way.v)，集成时将 rtl 加入包含路径，避免重复编译。两个测试均无需 ChipLab、Vivado 或厂商 IP。

本仓库采用 [木兰宽松许可证第 2 版](LICENSE)。发布范围仅包含上述模块、测试台及构建和说明文件。比赛 SoC、厂商 IP 和测试程序请从各自官方渠道获取。
