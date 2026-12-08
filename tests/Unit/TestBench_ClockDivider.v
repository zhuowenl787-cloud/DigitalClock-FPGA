`timescale 1ms/1ms
`include "hdl/core/modules/ClockDivider.v"

module TestBench_ClockDivider;

// 信号定义
reg SysCLK, SysRST;
wire PPS_Clock;

// 生成SysCLK
always #1 SysCLK = ~SysCLK;

// 实际时钟频率为500Hz（每Tick 1ms，每Tick翻转1次）
localparam integer SystemClockFrequency = 500;

ClockDivider #(SystemClockFrequency) ClockDivider_Instance (
    .SysRST(SysRST),
    .InputCLK(SysCLK),
    .OutputCLK(PPS_Clock)
);

initial begin
    SysCLK = 0;
    SysRST = 1;
    // 初始条件
    #4 SysRST = 0;  // 释放PON复位
    #4000 $finish;  // 测试时长：4s，理论上生成4个周期的PPS时钟
end

initial begin
    $dumpfile("build/ClockDivider.vcd");
    $dumpvars(0, TestBench_ClockDivider);
end

endmodule
