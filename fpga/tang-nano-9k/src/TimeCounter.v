module TimeCounter #(parameter integer ModValue = 24) (
    input wire SysCLK,
    input wire SysRST,
    input wire Increase,
    output wire [$clog2(ModValue) - 1:0] Count,
    output wire CarryOutput
);

reg[$clog2(ModValue) - 1:0] CountRegister;

assign Count = CountRegister;
assign CarryOutput = (CountRegister == ModValue - 1) && Increase;

always @(posedge SysCLK or posedge SysRST) begin
    if(SysRST) begin
        CountRegister <= {$clog2(ModValue) {1'b0}};
    end else begin
        if(Increase) begin
            if(CountRegister < ModValue - 1) begin
                CountRegister <= CountRegister + 1;
            end else begin
                CountRegister <= {$clog2(ModValue) {1'b0}};
            end
        end else begin
            // 什么也不做，写在这里避免Latch
        end
    end
end

endmodule
