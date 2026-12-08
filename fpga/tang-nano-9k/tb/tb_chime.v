`timescale 1us/1us

// 验证报时：上电 00:00:0x 不响；走过一小时到整点才响，且响 5 声（秒 0~4）
module tb_chime;

    reg        clk = 0;
    reg        rst = 1;
    reg        pps = 0;
    reg  [4:0] h = 5'd0;
    reg  [5:0] m = 6'd0;
    reg  [5:0] s = 6'd0;
    wire       chime;

    always #5 clk = ~clk;
    always #1000 pps = ~pps;

    Chime #(5) DUT (
        .SysCLK(clk), .SysRST(rst), .ClockPPS(pps),
        .ClockHour(h), .ClockMinute(m), .ClockSecond(s),
        .ChimePulse(chime)
    );

    task check(input [8*32-1:0] name, input expect);
        begin
            @(posedge clk); #1;
            $display("%-24s active=%b  expect=%b  %s", name, DUT.ChimeActive, expect,
                     (DUT.ChimeActive === expect) ? "OK" : "FAIL");
        end
    endtask

    initial begin
        rst = 1;
        @(posedge clk); @(posedge clk);
        rst = 0;

        // 1) 上电 00:00:00 —— 不该响
        check("boot 00:00:00 silent", 1'b0);
        s = 6'd3;
        check("boot 00:00:03 silent", 1'b0);

        // 2) 走过一段时间（分钟非 0）
        m = 6'd59; s = 6'd59;
        check("59:59 not chime", 1'b0);

        // 3) 跨到整点 —— 该响
        m = 6'd0; s = 6'd0;
        check("00:00 after hour rings", 1'b1);
        s = 6'd4;
        check("sec=4 ring", 1'b1);
        s = 6'd5;
        check("sec=5 stop", 1'b0);

        // 4) 第二小时 —— 还能响
        m = 6'd1; s = 6'd0;
        @(posedge clk); #1;
        m = 6'd0; s = 6'd0;
        check("next hour rings", 1'b1);

        $finish;
    end

endmodule

