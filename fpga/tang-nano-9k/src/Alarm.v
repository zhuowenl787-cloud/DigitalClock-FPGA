module Alarm (
    input wire SysCLK,
    input wire SysRST,
    input wire ClockPPS,
    input wire StopAlarm,
    input wire DayChanged,
    input wire [4:0] AlarmHour,
    input wire [5:0] AlarmMinute,
    input wire [4:0] ClockHour,
    input wire [5:0] ClockMinute,
    input wire [5:0] ClockSecond,
    output wire AlarmPulse,
    output wire AlarmRinging        // 正在响（给顶层做超时用）
);

reg AlarmActive, AlarmActivated;

wire [16:0] AlarmTime;
wire [16:0] ClockTime;
assign AlarmPulse   = AlarmActive & ClockPPS;
assign AlarmRinging = AlarmActive;
assign AlarmTime = {AlarmHour, AlarmMinute, 6'd0};
assign ClockTime = {ClockHour, ClockMinute, ClockSecond};

// 只在 "时:分:00" 这一秒触发（以前用 >=，上电时已过点就会立刻响个不停）
wire AlarmMatch = (ClockHour   == AlarmHour)   &&
                  (ClockMinute == AlarmMinute) &&
                  (ClockSecond == 6'd0);

always @(posedge SysCLK or posedge SysRST) begin
    if(SysRST) begin
        AlarmActive <= 1'b0;
        AlarmActivated <= 1'b0;
    end else begin
        if (StopAlarm) begin
            AlarmActive <= 1'b0;
        end else if(DayChanged) begin
            AlarmActivated <= 1'b0;
        end else if((~AlarmActivated) && AlarmMatch) begin
            AlarmActive <= 1'b1;
            AlarmActivated <= 1'b1;
        end
    end
end

endmodule
