`timescale 1ms/1ms

`include "hdl/core/modules/TimeCounter.v"
`include "hdl/core/modules/ClockDivider.v"
`include "hdl/core/ClockCore.v"

module TestBench_ClockCore;

reg SysCLK, SysRST, AdjustMinute, AdjustHour;
wire ClockPPS, DayChanged;
wire[4:0] ClockHour;
wire[5:0] ClockMinute;
wire[5:0] ClockSecond;

always #1 SysCLK = ~SysCLK;

initial begin
    $dumpfile("build/ClockCore.vcd");
    $dumpvars(0, TestBench_ClockCore);
end

ClockCore #(8) ClockCore_Instance (
    .SysCLK(SysCLK),
    .SysRST(SysRST),
    .AdjustMinute(AdjustMinute),
    .AdjustHour(AdjustHour),
    .ClockPPS(ClockPPS),
    .DayChanged(DayChanged),
    .ClockHour(ClockHour),
    .ClockMinute(ClockMinute),
    .ClockSecond(ClockSecond)
);

initial begin
        SysCLK = 1;
        SysRST = 1;
        AdjustMinute = 0;
        AdjustHour = 0;
    #4
        SysRST = 0;  // 释放PON复位
    #(16 * 61)
        AdjustMinute = 1;
    #(16 * 59)
        AdjustMinute = 0;
        AdjustHour = 1;
    #(16 * 22)
        AdjustHour = 0;
        AdjustMinute = 1;
    #(16 * 58)
        AdjustMinute = 0;
    #(16 * 120)
        $finish;
end

endmodule
