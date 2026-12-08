module ClockDivider #(
    parameter integer DivideRatio = 32768
) (
    input wire SysRST,
    input wire InputCLK,
    output wire OutputCLK
);

localparam integer FlipCount = DivideRatio / 2;
localparam integer DivideCounterWidth = $clog2(FlipCount);

reg ClockBuffer;
reg[DivideCounterWidth-1:0] DivideCounter;

assign OutputCLK = ClockBuffer;

always @(posedge InputCLK or posedge SysRST) begin
    if(SysRST) begin
        ClockBuffer <= 1'b0;
        DivideCounter <= {DivideCounterWidth{1'b0}};
    end else begin
        if(DivideCounter < FlipCount - 1) begin
            DivideCounter <= DivideCounter + 1;
        end else begin
            DivideCounter <= {DivideCounterWidth{1'b0}};
            ClockBuffer <= ~ClockBuffer;
        end
    end
end

endmodule
