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

// ---------------------------------------------------------------
// 1. 1Hz 节拍：给蜂鸣器用（闹钟/报时都靠它出"嘀"的声音）
// ---------------------------------------------------------------
ClockDivider #(SystemClockFrequency) InputDivider (
    .SysRST(SysRST),
    .InputCLK(SysCLK),
    .OutputCLK(ClockPPS)
);

// ---------------------------------------------------------------
// 2. 2Hz 节拍：所有计数器都按它跳
//    这样校时/校分时每 0.5 秒 +1（一手按住能快速调）
//    Phase 用来把 2Hz 对半分成 1Hz：Phase=0 那一拍才算"整秒"
// ---------------------------------------------------------------
wire Tick2;

ClockDivider #(SystemClockFrequency / 2) TickDivider (
    .SysRST(SysRST),
    .InputCLK(SysCLK),
    .OutputCLK(Tick2)
);

reg Phase;

always @(posedge Tick2 or posedge SysRST) begin
    if (SysRST) Phase <= 1'b0;
    else        Phase <= ~Phase;
end

wire SecondIncrease = ~Phase;      // 隔一拍加一次 = 1 秒 +1
wire MinuteAdjust    = AdjustMinute;   // 每一拍（0.5s）+1
wire HourAdjust      = AdjustHour;     // 每一拍（0.5s）+1

// 调分的时候把秒清零（按住期间秒一直是 0，松开从 0 开始走）
wire SecondReset = SysRST | AdjustMinute;

// ---------------------------------------------------------------
// 3. 时/分/秒级联
// ---------------------------------------------------------------
wire SecondCarryOutput, MinuteCarryOutput, HourCarryOutput, MinuteIncrease, HourIncrease;

assign MinuteIncrease = MinuteAdjust | SecondCarryOutput;
assign HourIncrease   = HourAdjust   | MinuteCarryOutput;
assign DayChanged = (ClockHour == 5'd23) && (ClockMinute == 6'd59) && (ClockSecond == 6'd59);

TimeCounter #(60) SecondCounter (
    .SysRST(SecondReset),
    .SysCLK(Tick2),
    .Increase(SecondIncrease),
    .CarryOutput(SecondCarryOutput),
    .Count(ClockSecond)
);

TimeCounter #(60) MinuteCounter (
    .SysRST(SysRST),
    .SysCLK(Tick2),
    .Increase(MinuteIncrease),
    .CarryOutput(MinuteCarryOutput),
    .Count(ClockMinute)
);

TimeCounter #(24) HourCounter (
    .SysRST(SysRST),
    .SysCLK(Tick2),
    .Increase(HourIncrease),
    .CarryOutput(HourCarryOutput),
    .Count(ClockHour)
);

endmodule
