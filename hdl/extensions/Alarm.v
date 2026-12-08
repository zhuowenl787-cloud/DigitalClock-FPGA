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
    output wire AlarmPulse
);

reg AlarmActive, AlarmActivated;

wire [16:0] AlarmTime;
wire [16:0] ClockTime;
assign AlarmPulse = AlarmActive & ClockPPS;
assign AlarmTime = {AlarmHour, AlarmMinute, 6'd0};
assign ClockTime = {ClockHour, ClockMinute, ClockSecond};

always @(posedge SysCLK or posedge SysRST) begin
    if(SysRST) begin
        AlarmActive <= 1'b0;
        AlarmActivated <= 1'b0;
    end else begin
        if (StopAlarm) begin
            AlarmActive <= 1'b0;
        end else if(DayChanged) begin
            AlarmActivated <= 1'b0;
        end else if((~AlarmActivated) && (ClockTime >= AlarmTime)) begin
            AlarmActive <= 1'b1;
            AlarmActivated <= 1'b1;
        end
    end
end

endmodule
