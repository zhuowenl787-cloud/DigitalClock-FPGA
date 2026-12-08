// 6 位数码管动态扫描（共阴 + NPN 位选三极管）
//
// 接线假设：
//   seg[7:0] = {dp, g, f, e, d, c, b, a}，高电平点亮（共阴）
//   dig[5:0] = 6 根位选，高电平 = 选中该位（经 1k 电阻驱动 S8050 基极）
//   dig[0] 对应最右边一位，dig[5] 对应最左边一位
//
// 显示内容：HH.MM.SS（dp 当分隔点用）

module Seg7 #(
    parameter integer ClockFreq = 27000000,  // 板载时钟频率
    parameter integer ScanFreq  = 1000       // 每位切换频率（1kHz）
) (
    input  wire       clk,        // 27MHz
    input  wire       rst,        // 高有效复位
    input  wire [4:0] hour_in,    // 0~23
    input  wire [5:0] min_in,     // 0~59
    input  wire [5:0] sec_in,     // 0~59
    output reg  [7:0] seg,        // 段码
    output reg  [5:0] dig         // 位选
);

    // ---------------------------------------------------------------
    // 1. 分频出 1kHz 使能脉冲（不是时钟，只是"每秒 1000 次的高电平"）
    // ---------------------------------------------------------------
    localparam integer DIV = ClockFreq / ScanFreq;
    localparam integer W   = $clog2(DIV);

    reg [W-1:0] div_cnt;
    reg         tick;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            div_cnt <= 0;
            tick    <= 1'b0;
        end else if (div_cnt == DIV - 1) begin
            div_cnt <= 0;
            tick    <= 1'b1;      // 每 1ms 冒一个脉冲
        end else begin
            div_cnt <= div_cnt + 1'b1;
            tick    <= 1'b0;
        end
    end

    // ---------------------------------------------------------------
    // 2. 位计数：0~5 循环，每次 tick 前进一位
    // ---------------------------------------------------------------
    reg [2:0] pos;

    always @(posedge clk or posedge rst) begin
        if (rst)      pos <= 3'd0;
        else if (tick) pos <= (pos == 3'd5) ? 3'd0 : pos + 1'b1;
    end

    // ---------------------------------------------------------------
    // 3. 按当前位，选出要显示的数字（0~9）
    //    顺序：pos0 = 最左（时十位） … pos5 = 最右（秒个位）
    //    这样 dig[0] 就对应数码管的第 1 位（D1，最左）
    // ---------------------------------------------------------------
    reg [3:0] cur;
    reg       dp_on;

    always @(*) begin
        dp_on = 1'b0;
        case (pos)
            3'd0: cur = hour_in / 10;          // 时十位
            3'd1: begin cur = hour_in % 10; dp_on = 1'b1; end   // 时个位，点在这儿
            3'd2: cur = min_in  / 10;          // 分十位
            3'd3: begin cur = min_in  % 10; dp_on = 1'b1; end   // 分个位，点在这儿
            3'd4: cur = sec_in  / 10;          // 秒十位
            default: cur = sec_in  % 10;       // 秒个位
        endcase
    end

    // ---------------------------------------------------------------
    // 4. 段码查表（共阴：1 = 亮）
    //    bit: 7=dp 6=g 5=f 4=e 3=d 2=c 1=b 0=a
    // ---------------------------------------------------------------
    always @(*) begin
        seg = 8'h00;
        case (cur)
            4'd0: seg = 8'h3F;
            4'd1: seg = 8'h06;
            4'd2: seg = 8'h5B;
            4'd3: seg = 8'h4F;
            4'd4: seg = 8'h66;
            4'd5: seg = 8'h6D;
            4'd6: seg = 8'h7D;
            4'd7: seg = 8'h07;
            4'd8: seg = 8'h7F;
            4'd9: seg = 8'h6F;
            default: seg = 8'h00;   // 其他值不显示
        endcase
        if (dp_on) seg[7] = 1'b1;
    end

    // ---------------------------------------------------------------
    // 5. 位选：把当前 pos 翻译成一根线拉高
    // ---------------------------------------------------------------
    always @(*) begin
        dig = 6'b000000;
        if (!rst) dig[pos] = 1'b1;
    end

endmodule
