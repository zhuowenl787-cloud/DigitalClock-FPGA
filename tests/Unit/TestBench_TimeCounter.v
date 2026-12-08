`timescale 1ms/1ms
`include "hdl/core/modules/TimeCounter.v"

module TestBench_TimeCounter;

localparam integer TestModValue = 10;

reg SysCLK, SysRST;
wire Counter1CarryOutput, Counter2CarryOutput;
wire [$clog2(TestModValue) - 1:0] Counter1Output;
wire [$clog2(TestModValue) - 1:0] Counter2Output;

always #1 SysCLK = ~SysCLK;

initial begin
    SysRST = 1;
    SysCLK = 0;
    #4 SysRST = 0;  // 释放PON复位
    #400 $finish;   // 测试结束
end

initial begin
    $dumpfile("build/TimeCounter.vcd");
    $dumpvars(0, TestBench_TimeCounter);
end

// 例化一个级联计数器，确保时钟中的级联使用场景下正常工作
TimeCounter #(TestModValue) TimeCounter1_Inst (
    .SysCLK(SysCLK),
    .SysRST(SysRST),
    .Increase(1),
    .CarryOutput(Counter1CarryOutput),
    .Count(Counter1Output)
);
TimeCounter #(TestModValue) TimeCounter2_Inst (
    .SysCLK(SysCLK),
    .SysRST(SysRST),
    .Increase(Counter1CarryOutput),
    .CarryOutput(Counter2CarryOutput),
    .Count(Counter2Output)
);

endmodule
