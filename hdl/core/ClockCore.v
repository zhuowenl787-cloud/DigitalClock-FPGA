module ClockCore #(parameter integer SystemClockFrequency = 32768) (
    input wire SysCLK,
    input wire SysRST,
    input wire AdjustMinute,
    input wire AdjustHour,
    output wire ClockPPS,
    output wire DayChanged,
    output wire [4:0] ClockHour,
    output wire [5:0] ClockMinute,
    output wire [5:0] ClockSecond
);

ClockDivider #(SystemClockFrequency) InputDivider (
    .SysRST(SysRST),
    .InputCLK(SysCLK),
    .OutputCLK(ClockPPS)
);

wire SecondCarryOutput, MinuteCarryOutput, HourCarryOutput, MinuteIncrease, HourIncrease;

assign MinuteIncrease = AdjustMinute | SecondCarryOutput;
assign HourIncrease = AdjustHour | MinuteCarryOutput;
assign DayChanged = (ClockHour == 5'd23) && (ClockMinute == 6'd59) && (ClockSecond == 6'd59);

TimeCounter #(60) SecondCounter (
    .SysRST(SysRST),
    .SysCLK(ClockPPS),
    .Increase(1'b1),
    .CarryOutput(SecondCarryOutput),
    .Count(ClockSecond)
);

TimeCounter #(60) MinuteCounter (
    .SysRST(SysRST),
    .SysCLK(ClockPPS),
    .Increase(MinuteIncrease),
    .CarryOutput(MinuteCarryOutput),
    .Count(ClockMinute)
);

TimeCounter #(24) HourCounter (
    .SysRST(SysRST),
    .SysCLK(ClockPPS),
    .Increase(HourIncrease),
    .CarryOutput(HourCarryOutput),
    .Count(ClockHour)
);

endmodule
