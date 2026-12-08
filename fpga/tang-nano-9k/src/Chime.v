module Chime  #(parameter integer PulseCount = 5) (
    input wire SysCLK,
    input wire SysRST,
    input wire ClockPPS,
    input wire [4:0] ClockHour,
    input wire [5:0] ClockMinute,
    input wire [5:0] ClockSecond,
    output wire ChimePulse
);

reg ChimeActive;
assign ChimePulse = ChimeActive & ClockPPS;

// 上电时时间就是 00:00:00，会被误认成"整点"。所以加一个标志：
// 只要见过一次"分钟不为 0"，才允许报时。
reg MinuteSeenNonZero;

always @(posedge SysCLK or posedge SysRST) begin
    if(SysRST) begin
        MinuteSeenNonZero <= 1'b0;
    end else if (ClockMinute != 6'd0) begin
        MinuteSeenNonZero <= 1'b1;
    end
end

always @(posedge SysCLK or posedge SysRST) begin
    if(SysRST) begin
        ChimeActive <= 1'b0;
    end else begin
        if(MinuteSeenNonZero & (ClockMinute == 6'd0) & (ClockSecond < 6'd5)) begin
            ChimeActive <= 1'b1;
        end else begin
            ChimeActive <= 1'b0;
        end
    end
end

endmodule
