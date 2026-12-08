`timescale 1ms/1ms
`include "hdl/extensions/Alarm.v"

module TestBench_Alarm;

reg SysCLK, SysRST, StopAlarm, DayChanged;
reg[4:0] AlarmHour;
reg[5:0] AlarmMinute;
reg[4:0] ClockHour;
reg[5:0] ClockMinute;
reg[5:0] ClockSecond;
wire AlarmOutput;

always #1 SysCLK = ~SysCLK;

initial begin
    $dumpfile("build/Alarm.vcd");
    $dumpvars(0, TestBench_Alarm);
end

initial begin
    SysCLK = 1;
    SysRST = 1;
    StopAlarm = 0;
    DayChanged = 0;
    AlarmHour = 0;
    AlarmMinute = 10;
    ClockHour = 0;
    ClockMinute = 0;
    ClockSecond = 0;
    #4
        SysRST = 0;
    #4
        ClockHour = 1;
        ClockMinute = 10;
    #12
        StopAlarm = 1;
    #1
        StopAlarm = 0;
    #13
        DayChanged = 1;
    #1
        DayChanged = 0;
    #24
        $finish;
end

Alarm Alarm_Instance(
    .SysCLK(SysCLK),
    .SysRST(SysRST),
    .ClockPPS(SysCLK),
    .StopAlarm(StopAlarm),
    .DayChanged(DayChanged),
    .AlarmHour(AlarmHour),
    .AlarmMinute(AlarmMinute),
    .ClockHour(ClockHour),
    .ClockMinute(ClockMinute),
    .ClockSecond(ClockSecond),
    .AlarmPulse(AlarmOutput)
);

endmodule
