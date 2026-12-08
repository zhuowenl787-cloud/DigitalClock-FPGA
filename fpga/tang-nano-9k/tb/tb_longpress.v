`timescale 1us/1us

// 验证长按判定 + 与 ClockCore 的配合：
//   短按 0.5 秒  → 时间不变（只够停闹钟）
//   按住 3 秒    → 前 2 秒不动，之后每 0.5 秒 +1
module tb_longpress;

    localparam integer FREQ = 1000;   // ClockCore 用 1kHz，1 秒一跳

    reg  clk = 0;
    reg  rst = 1;
    reg  key = 0;          // 1 = 按住
    wire hold;

    always #500 clk = ~clk;   // 1kHz

    LongPress #(.ClockFreq(FREQ), .HoldMs(2000)) DUT (
        .clk(clk), .rst(rst), .level(key), .hold(hold)
    );

    task ms(input integer t); begin #(t*1000); end endtask

    initial begin
        rst = 1; ms(2); rst = 0;

        // 1) 短按 0.5 秒
        key = 1; ms(500);
        $display("短按 0.5s  hold=%b (expect 0)", hold);
        key = 0; ms(100);

        // 2) 按住 3 秒，观察 hold 什么时候变 1
        fork
            begin
                key = 1;
                ms(1900); $display("按住 1.9s  hold=%b (expect 0)", hold);
                ms(200);  $display("按住 2.1s  hold=%b (expect 1)", hold);
                ms(800);  $display("按住 2.9s  hold=%b (expect 1)", hold);
                key = 0; ms(50);
                $display("松手后    hold=%b (expect 0)", hold);
            end
        join

        // 3) 再按 1.5 秒（不够 2 秒）
        key = 1; ms(1500);
        $display("按住 1.5s  hold=%b (expect 0)", hold);
        key = 0; ms(50);

        $finish;
    end

endmodule
