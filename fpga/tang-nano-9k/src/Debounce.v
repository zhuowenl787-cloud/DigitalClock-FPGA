// 按键消抖
//
// 机械按键按下的瞬间会"抖"几毫秒（接触→断开→接触…好几次），
// 直接接进电路会一次按键被当成好几次。
//
// 做法：把输入信号稳定保持 N 毫秒后才认为真的按下了。
//   level : 消抖后的电平（按住期间一直有效）
//   pulse : 只在一按下的那一刻输出一个时钟周期的高电平

module Debounce #(
    parameter integer ClockFreq = 27000000,  // 板载时钟
    parameter integer Ms        = 20,        // 需要稳定多少毫秒
    parameter integer ActiveLow = 1          // 1：按下为低电平（板载按键就是这样）
) (
    input  wire clk,
    input  wire rst,
    input  wire raw,        // 原始按键信号
    output wire level,      // 消抖后的电平（按住有效）
    output wire pulse       // 按下瞬间的单周期脉冲
);

    localparam integer CNT_MAX = (ClockFreq / 1000) * Ms;   // 20ms 对应的时钟数
    localparam integer W       = $clog2(CNT_MAX + 1);

    // 1. 先把异步的按键信号同步到 clk 域（两级触发器，防止亚稳态）
    reg raw_d1, raw_d2;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            raw_d1 <= 1'b1;
            raw_d2 <= 1'b1;
        end else begin
            raw_d1 <= raw;
            raw_d2 <= raw_d1;
        end
    end

    // 2. 换算成"是否按下"（高电平表示按下）
    wire pressed = ActiveLow ? ~raw_d2 : raw_d2;

    // 3. 连续稳定 CNT_MAX 个周期，才更新输出
    reg [W-1:0] cnt;
    reg         stable;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt    <= 0;
            stable <= 1'b0;
        end else if (pressed != stable) begin
            if (cnt == CNT_MAX - 1) begin
                cnt    <= 0;
                stable <= pressed;      // 稳定够久了，认可新状态
            end else begin
                cnt <= cnt + 1'b1;      // 还在抖，继续数
            end
        end else begin
            cnt <= 0;                   // 状态没变，清零重来
        end
    end

    assign level = stable;

    // 4. 按下沿 → 一个周期的脉冲
    reg stable_d;
    always @(posedge clk or posedge rst) begin
        if (rst) stable_d <= 1'b0;
        else     stable_d <= stable;
    end

    assign pulse = stable & ~stable_d;

endmodule
