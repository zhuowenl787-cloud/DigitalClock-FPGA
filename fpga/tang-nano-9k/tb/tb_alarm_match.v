`timescale 1us/1us

// 验证闹钟触发条件：只有 "07:30:00" 这一秒才触发
module tb_alarm_match;

    reg        clk = 0;
    reg        rst = 1;
    reg        pps = 0;
    reg        stop = 0;
    reg        day_changed = 0;
    reg  [4:0] h = 5'd0;
    reg  [5:0] m = 6'd0;
    reg  [5:0] s = 6'd0;
    wire       pulse, ringing;

    always #5 clk = ~clk;

    Alarm DUT (
        .SysCLK(clk), .SysRST(rst), .ClockPPS(pps),
        .StopAlarm(stop), .DayChanged(day_changed),
        .AlarmHour(5'd7), .AlarmMinute(6'd30),
        .ClockHour(h), .ClockMinute(m), .ClockSecond(s),
        .AlarmPulse(pulse), .AlarmRinging(ringing)
    );

    task check(input [8*40-1:0] name, input expect);
        begin
            @(posedge clk); #1;
            $display("%-28s ringing=%b  期望=%b  %s", name, ringing, expect,
                     (ringing === expect) ? "OK" : "FAIL");
        end
    endtask

    initial begin
        rst = 1;
        @(posedge clk); @(posedge clk);
        rst = 0;

        // 1) 上电时已经是 08:00:00 —— 不该响（旧版 >= 会在这里就响）
        h = 5'd8; m = 6'd0; s = 6'd0;
        check("上电 08:00:00 不响", 1'b0);

        // 2) 到 07:30:00 这一秒 —— 该响
        h = 5'd7; m = 6'd30; s = 6'd0;
        check("07:30:00 触发", 1'b1);

        // 3) 继续走秒，仍然响（等用户按键或超时）
        s = 6'd1;
        check("07:30:01 仍在响", 1'b1);

        // 4) 按键停止
        stop = 1;
        @(posedge clk); #1;
        stop = 0;
        check("按键后停止", 1'b0);

        // 5) 同一天再走到 07:30:00 也不再响
        s = 6'd0;
        check("当天不重复响", 1'b0);

        // 6) 跨天清零后，第二天 07:30:00 又响
        day_changed = 1;
        @(posedge clk); #1;
        day_changed = 0;
        s = 6'd0;
        check("跨天后再次触发", 1'b1);

        $finish;
    end

endmodule
