// 完整时钟顶层（上板版）
//
// 包含：走时核心 + 闹钟 + 整点报时 + 6 位数码管显示 + 按键消抖
//
// 按键（板载）：
//   key_min  = S2（3 脚）：按住 = 校分（每秒 +1）
//   key_hour = S1（4 脚）：按住 = 校时（每秒 +1）
//   闹钟响的时候，按任意键停止
//
// 闹钟时间：先写死成 07:30（后面可以加设置界面）

module clock_top (
    input  wire       sys_clk,      // 27MHz
    input  wire       key_min,      // S2
    input  wire       key_hour,     // S1
    output wire [7:0] seg,          // 数码管段（经 330Ω）
    output wire [5:0] dig,          // 数码管位选（经 1kΩ → S8050）
    output wire       buzzer,       // 有源蜂鸣器（高电平响）
    output wire       gnd_aux       // 备用"地"：恒为低电平，给够不到 GND 的发射极用
);

    // 备用地：这个脚永远输出 0V，当一个额外的 GND 孔用（只能带 1~2 路小电流）
    assign gnd_aux = 1'b0;

    // ---------------------------------------------------------------
    // 1. 上电复位：上电后约 39ms 内保持复位，等时钟稳定
    // ---------------------------------------------------------------
    reg [19:0] por_cnt = 20'd0;
    wire       SysRST = ~por_cnt[19];      // 2^20 / 27MHz ≈ 38.8ms

    always @(posedge sys_clk) begin
        if (!por_cnt[19]) por_cnt <= por_cnt + 1'b1;
    end

    // ---------------------------------------------------------------
    // 2. 两个按键消抖
    // ---------------------------------------------------------------
    wire adj_min_level, adj_hour_level;
    wire adj_min_pulse, adj_hour_pulse;

    Debounce #(.ClockFreq(27000000), .Ms(20)) KeyMin (
        .clk(sys_clk), .rst(SysRST), .raw(key_min),
        .level(adj_min_level), .pulse(adj_min_pulse)
    );

    Debounce #(.ClockFreq(27000000), .Ms(20)) KeyHour (
        .clk(sys_clk), .rst(SysRST), .raw(key_hour),
        .level(adj_hour_level), .pulse(adj_hour_pulse)
    );

    // 长按判定：按住超过 2 秒才算"要校时/校分"，短按只用来停闹钟
    wire adj_min_hold, adj_hour_hold;

    LongPress #(.ClockFreq(27000000), .HoldMs(2000)) HoldMin (
        .clk(sys_clk), .rst(SysRST), .level(adj_min_level), .hold(adj_min_hold)
    );

    LongPress #(.ClockFreq(27000000), .HoldMs(2000)) HoldHour (
        .clk(sys_clk), .rst(SysRST), .level(adj_hour_level), .hold(adj_hour_hold)
    );

    // ---------------------------------------------------------------
    // 3. 走时核心（原工程的 ClockCore，一行没改）
    // ---------------------------------------------------------------
    wire [4:0] ClockHour;
    wire [5:0] ClockMinute, ClockSecond;
    wire       ClockPPS, DayChanged;

    ClockCore #(27000000) Core (
        .SysCLK(sys_clk),
        .SysRST(SysRST),
        .AdjustMinute(adj_min_hold),
        .AdjustHour(adj_hour_hold),
        .ClockPPS(ClockPPS),
        .DayChanged(DayChanged),
        .ClockHour(ClockHour),
        .ClockMinute(ClockMinute),
        .ClockSecond(ClockSecond)
    );

    // ---------------------------------------------------------------
    // 4. 闹钟（时间先写死 07:30）
    //    停止条件：按任意键  或  响满 30 秒自动停
    // ---------------------------------------------------------------
    wire       AlarmPulse;
    wire       AlarmRinging;
    wire       AlarmTimeout;

    reg        pps_d;
    reg  [5:0] ring_sec;

    always @(posedge sys_clk) pps_d <= ClockPPS;
    wire pps_rise = ClockPPS & ~pps_d;

    always @(posedge sys_clk or posedge SysRST) begin
        if (SysRST)             ring_sec <= 6'd0;
        else if (!AlarmRinging) ring_sec <= 6'd0;      // 没在响就清零
        else if (pps_rise)      ring_sec <= ring_sec + 1'b1;  // 每秒 +1
    end

    assign AlarmTimeout = (ring_sec >= 6'd30);         // 响够 30 秒

    Alarm Alarm_Instance (
        .SysCLK(sys_clk),
        .SysRST(SysRST),
        .ClockPPS(ClockPPS),
        .StopAlarm(adj_min_pulse | adj_hour_pulse | AlarmTimeout),
        .DayChanged(DayChanged),
        .AlarmHour(5'd7),
        .AlarmMinute(6'd30),
        .ClockHour(ClockHour),
        .ClockMinute(ClockMinute),
        .ClockSecond(ClockSecond),
        .AlarmPulse(AlarmPulse),
        .AlarmRinging(AlarmRinging)
    );

    // ---------------------------------------------------------------
    // 5. 整点报时
    // ---------------------------------------------------------------
    wire ChimePulse;

    Chime #(5) Chime_Instance (
        .SysCLK(sys_clk),
        .SysRST(SysRST),
        .ClockPPS(ClockPPS),
        .ClockHour(ClockHour),
        .ClockMinute(ClockMinute),
        .ClockSecond(ClockSecond),
        .ChimePulse(ChimePulse)
    );

    // ---------------------------------------------------------------
    // 6. 蜂鸣器：闹钟 或 报时 都响（有源模块，高电平触发）
    // ---------------------------------------------------------------
    assign buzzer = AlarmPulse | ChimePulse;

    // ---------------------------------------------------------------
    // 7. 数码管显示 HH.MM.SS
    // ---------------------------------------------------------------
    Seg7 #(.ClockFreq(27000000), .ScanFreq(1000)) Disp (
        .clk(sys_clk),
        .rst(SysRST),
        .hour_in(ClockHour),
        .min_in(ClockMinute),
        .sec_in(ClockSecond),
        .seg(seg),
        .dig(dig)
    );

endmodule
