`timescale 1us/1us

// 验证：
//  1) 正常走时：秒每秒 +1
//  2) 按住调分：每 0.5 秒分 +1，且秒被清零
//  3) 按住调时：每 0.5 秒时 +1，秒不清零（照常走）
module tb_clockcore;

    localparam integer FREQ = 1000;   // 1kHz 让仿真快

    reg        clk = 0;
    reg        rst = 1;
    reg        adj_m = 0;
    reg        adj_h = 0;
    wire       pps, day_changed;
    wire [4:0] hh;
    wire [5:0] mm, ss;

    always #500 clk = ~clk;           // 1kHz（周期 1000us）

    ClockCore #(FREQ) DUT (
        .SysCLK(clk), .SysRST(rst),
        .AdjustMinute(adj_m), .AdjustHour(adj_h),
        .ClockPPS(pps), .DayChanged(day_changed),
        .ClockHour(hh), .ClockMinute(mm), .ClockSecond(ss)
    );

    task wait_ms(input integer t);
        begin #(t*1000); end
    endtask

    initial begin
        rst = 1; wait_ms(5); rst = 0;

        $display("--- 1) normal counting ---");
        wait_ms(100);
        $display("t=100ms  %0d:%0d:%0d (expect 0:0:0)", hh, mm, ss);
        wait_ms(900);
        $display("t=1.0s   %0d:%0d:%0d (expect 0:0:1)", hh, mm, ss);
        wait_ms(1000);
        $display("t=2.0s   %0d:%0d:%0d (expect 0:0:2)", hh, mm, ss);

        $display("--- 2) hold adjust-minute 1s ---");
        adj_m = 1;
        wait_ms(1000);
        $display("after 1s hold: %0d:%0d:%0d (expect min +2, sec = 0)", hh, mm, ss);
        adj_m = 0;
        wait_ms(1000);
        $display("released 1s:  %0d:%0d:%0d (expect sec back to 0..1)", hh, mm, ss);

        $display("--- 3) hold adjust-hour 1s (sec must keep running) ---");
        wait_ms(500);
        $display("before hold:  %0d:%0d:%0d", hh, mm, ss);
        adj_h = 1;
        wait_ms(1000);
        $display("after 1s hold: %0d:%0d:%0d (expect hour +2, sec NOT reset)", hh, mm, ss);
        adj_h = 0;

        $finish;
    end

endmodule

