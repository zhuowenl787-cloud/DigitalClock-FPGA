`timescale 1ms/1ms
`include "hdl/extensions/Chime.v"
module TestBench_Chime;

reg SysCLK, SysRST;
reg [4:0] ClockHour;
reg [5:0] ClockMinute;
reg [5:0] ClockSecond;

wire ClockPPS, ChimePulse;

assign ClockPPS = SysCLK;

always #1 SysCLK = ~SysCLK;

initial begin
    $dumpfile("build/Chime.vcd");
    $dumpvars(0, TestBench_Chime);
end

initial begin
    SysCLK = 1;
    SysRST = 1;
    ClockHour = 0;
    ClockMinute = 0;
    ClockSecond = 59;
    #4
        SysRST = 0;
    #2
        ClockSecond = 0;
    #2
        ClockSecond = 1;
    #2
        ClockSecond = 2;
    #2
        ClockSecond = 3;
    #2
        ClockSecond = 4;
    #2
        ClockSecond = 5;
    #2
        ClockSecond = 6;
    #2
        ClockSecond = 7;
    #2
        ClockSecond = 8;
    #2
        ClockSecond = 9;
    #2
        ClockSecond = 10;
        $finish;
end

Chime #(5) Chime_Instance (
    .SysCLK(SysCLK),
    .SysRST(SysRST),
    .ClockPPS(ClockPPS),
    .ClockHour(ClockHour),
    .ClockMinute(ClockMinute),
    .ClockSecond(ClockSecond),
    .ChimePulse(ChimePulse)
);

endmodule
