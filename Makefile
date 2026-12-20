.PHONY: test fetch icache
test: fetch icache

fetch:
	mkdir -p build
	iverilog -g2012 -s tb_fetch -o build/tb_fetch.vvp sim/tb_fetch.v rtl/fetch.v
	cd build && vvp tb_fetch.vvp > fetch.log
	grep -q 'Decode PC=' build/fetch.log
	test -s build/tb_fetch.vcd

icache:
	mkdir -p build
	verilator -Wall --cc --exe --build --trace --top-module icache -Irtl --Mdir build/obj_dir rtl/icache.v $(abspath sim/tb_icache.cpp)
	cd build && ./obj_dir/Vicache
	test -s build/icache_verilator.vcd
