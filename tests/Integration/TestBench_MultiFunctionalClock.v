`timescale 1ms/1ms

`include "hdl/core/modules/TimeCounter.v"
`include "hdl/core/modules/ClockDivider.v"
`include "hdl/core/ClockCore.v"
`include "hdl/extensions/Chime.v"
`include "hdl/extensions/Alarm.v"
`include "hdl/MultiFunctionalClock.v"

module TestBench_MultiFunctionalClock;

reg SysCLK, SysRST, AdjustMinute, AdjustHour, StopAlarm;
reg [4:0] AlarmHour;
reg [5:0] AlarmMinute;
wire Buzzer;
wire [4:0] ClockHour;
wire [5:0] ClockMinute;
wire [5:0] ClockSecond;

always #1 SysCLK = ~SysCLK;

initial begin
    $dumpfile("build/MultiFunctionalClock.vcd");
    $dumpvars(0, TestBench_MultiFunctionalClock);
end

initial begin
    SysCLK = 1;
    SysRST = 1;
    AdjustMinute = 0;
    AdjustHour = 0;
    StopAlarm = 0;
    AlarmHour = 0;
    AlarmMinute = 1;
    #4
        SysRST = 0;
    #(16 * 120)
        StopAlarm = 1;
    #(16 * 120)
        StopAlarm = 0;
    #(16 * 1)
        AdjustHour = 1;
    #(16 * 23)
        AdjustHour = 0;
    #(16 * 120)
        AdjustMinute = 1;
    #(16 * 53)
        AdjustMinute = 0;
    #(16 * 120)
        $finish;
end

MultiFunctionalClock #(8) MultiFunctionalClock_Instance (
    .SysCLK(SysCLK),
    .SysRST(SysRST),
    .AdjustMinute(AdjustMinute),
    .AdjustHour(AdjustHour),
    .StopAlarm(StopAlarm),
    .AlarmHour(AlarmHour),
    .AlarmMinute(AlarmMinute),
    .ClockHour(ClockHour),
    .ClockMinute(ClockMinute),
    .ClockSecond(ClockSecond),
    .Buzzer(Buzzer)
);

endmodule
