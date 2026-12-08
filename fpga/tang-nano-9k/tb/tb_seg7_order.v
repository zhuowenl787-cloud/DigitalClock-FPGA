`timescale 1us/1us

// 验证 Seg7 的位顺序：12:07:59 应该依次输出
//   pos0 时十位 1 + 点 -> 86
//   pos1 时个位 2      -> 5B
//   pos2 分十位 0 + 点 -> BF
//   pos3 分个位 7      -> 07
//   pos4 秒十位 5      -> 6D
//   pos5 秒个位 9      -> 6F
module tb_seg7_order;

    localparam integer CLK_FREQ  = 27000;
    localparam integer SCAN_FREQ = 1000;

    reg        clk = 0;
    reg        rst = 1;
    reg  [4:0] hour_in = 5'd12;
    reg  [5:0] min_in  = 6'd7;
    reg  [5:0] sec_in  = 6'd59;
    wire [7:0] seg;
    wire [5:0] dig;

    always #1 clk = ~clk;

    Seg7 #(.ClockFreq(CLK_FREQ), .ScanFreq(SCAN_FREQ)) DUT (
        .clk(clk), .rst(rst),
        .hour_in(hour_in), .min_in(min_in), .sec_in(sec_in),
        .seg(seg), .dig(dig)
    );

    integer n = 0;
    always @(posedge DUT.tick) begin
        #1;
        $display("pos=%0d dig=%b seg=%h", DUT.pos, dig, seg);
        n = n + 1;
        if (n >= 6) $finish;
    end

    initial begin
        $display("期望: 86 5B BF 07 6D 6F");
        #4 rst = 0;
    end

endmodule
