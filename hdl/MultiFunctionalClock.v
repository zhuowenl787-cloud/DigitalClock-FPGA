module MultiFunctionalClock #(parameter integer SystemClockFrequency = 32768) (
    input wire SysCLK,
    input wire SysRST,
    input wire AdjustMinute,
    input wire AdjustHour,
    input wire StopAlarm,
    input wire [4:0] AlarmHour,
    input wire [5:0] AlarmMinute,
    output wire [4:0] ClockHour,
    output wire [5:0] ClockMinute,
    output wire [5:0] ClockSecond,
    output wire Buzzer
);

wire ClockPPS, DayChanged, AlarmPulse, ChimePulse;

assign Buzzer = AlarmPulse | ChimePulse;

ClockCore #(SystemClockFrequency) ClockCore_Instance (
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

Alarm Alarm_Instance (
    .SysCLK(SysCLK),
    .SysRST(SysRST),
    .ClockPPS(ClockPPS),
    .StopAlarm(StopAlarm),
    .DayChanged(DayChanged),
    .AlarmHour(AlarmHour),
    .AlarmMinute(AlarmMinute),
    .ClockHour(ClockHour),
    .ClockMinute(ClockMinute),
    .ClockSecond(ClockSecond),
    .AlarmPulse(AlarmPulse)
);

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
