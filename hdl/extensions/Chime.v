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

always @(posedge SysCLK or posedge SysRST) begin
    if(SysRST) begin
        ChimeActive <= 1'b0;
    end else begin
        if((ClockMinute == 6'd0) & (ClockSecond <= 6'd5)) begin
            ChimeActive <= 1'b1;
        end else begin
            ChimeActive <= 1'b0;
        end
    end
end

endmodule
