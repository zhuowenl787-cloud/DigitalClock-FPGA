// 长按判定
//
// 作用：按键必须一直按住超过 HoldMs（默认 2000ms），才把 hold 拉高。
//      松手立刻回 0。
//
// 为什么要它：
//   闹钟响的时候按一下键是"停止闹钟"，如果直接把这个按键接到校时上，
//   停闹钟的同时时间也被改了。加这一层之后，短按只管停闹钟，
//   按住 2 秒才进入"校时/校分"模式，避免误调。
//
// 步进速度：hold 为高的期间，ClockCore 每 0.5 秒把时间 +1（由 ClockCore 内部的 2Hz 节拍决定）

module LongPress #(
    parameter integer ClockFreq = 27000000,  // 板载时钟
    parameter integer HoldMs    = 2000       // 按住多久才算"长按"
) (
    input  wire clk,
    input  wire rst,
    input  wire level,      // 消抖后的按下电平（1 = 按住）
    output wire hold        // 按住超过 HoldMs 后为 1，松开立刻回 0
);

    localparam integer CNT_MAX = (ClockFreq / 1000) * HoldMs;
    localparam integer W       = $clog2(CNT_MAX + 1);

    reg [W-1:0] cnt;
    reg         held;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt  <= 0;
            held <= 1'b0;
        end else if (!level) begin
            // 松手：清零，下次重新计时
            cnt  <= 0;
            held <= 1'b0;
        end else if (!held) begin
            // 按住中且还没算长按：继续数
            if (cnt >= CNT_MAX - 1) begin
                cnt  <= 0;
                held <= 1'b1;      // 够 2 秒了，进入调时状态
            end else begin
                cnt <= cnt + 1'b1;
            end
        end
    end

    assign hold = held;

endmodule
