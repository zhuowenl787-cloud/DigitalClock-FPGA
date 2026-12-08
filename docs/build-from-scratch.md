# 动手写一遍：从哪个文件开始，按什么顺序

> 目标：不看别人的代码，自己从零把这个时钟做出来。
> 原则：**先做零件，再做总成**。每一步都能单独跑起来看到波形，绝不一口气写完再调。

## 顺序总览

```
第 1 步  ClockDivider.v        分频：32768Hz → 1Hz        （31 行，最基础）
第 2 步  TimeCounter.v         计数器：0 数到 N 归零        （30 行，最基础）
第 3 步  ClockCore.v           把 1、2 拼起来：走时 + 校时   （49 行）
第 4 步  Alarm.v               闹钟                        （39 行）
第 5 步  Chime.v               整点报时                    （26 行）
第 6 步  MultiFunctionalClock.v  顶层：全部连起来           （55 行）
```

为什么是这个顺序？因为**后面的文件要用前面的文件**。

- 顶层 `MultiFunctionalClock.v` 里写了 `ClockCore`、`Alarm`、`Chime` 三个名字。如果你先写顶层，iverilog 会直接报 `unknown module type`——因为这些零件还不存在。
- `ClockCore` 里用了 `ClockDivider` 和 `TimeCounter`，所以第 3 步必须排在第 1、2 步之后。
- `Alarm` 和 `Chime` 是纯"读时间、做判断"的模块，不依赖别的自定义模块，所以可以单独写、单独测。

建目录（一次做完）：

```
MultiFunctionalClock/
├── hdl/
│   ├── core/modules/       ← 第 1、2 步的通用零件
│   ├── core/               ← 第 3 步
│   ├── extensions/         ← 第 4、5 步
│   └── MultiFunctionalClock.v  ← 第 6 步
├── tests/
└── build/                  ← 仿真产物，先建好
```

---

## 每个模块都配一个"最小测试台"

这是新手最容易忽略、但最重要的一件事：**写完一个模块，立刻写 10 行测试台把它跑起来**，不要等全部写完。

模板（复制粘贴，改模块名和参数就能用）：

```verilog
`timescale 1ms/1ms
`include "hdl/core/modules/ClockDivider.v"      // 被测模块

module TB;
    reg  SysCLK = 0;
    reg  SysRST = 1;
    wire Out;

    always #1 SysCLK = ~SysCLK;                  // 每 2ms 一个周期

    ClockDivider #(500) DUT (                    // 参数改这里
        .SysRST(SysRST), .InputCLK(SysCLK), .OutputCLK(Out)
    );

    initial begin
        $dumpfile("build/wave.vcd");             // 波形输出
        $dumpvars(0, TB);
        #4   SysRST = 0;                         // 释放复位
        #4000 $finish;
    end
endmodule
```

三条命令跑起来（在项目根目录）：

```powershell
mkdir build -Force
iverilog -o build\wave.vvp my_tb.v
vvp -n build\wave.vvp
gtkwave build\wave.vcd
```

---

## 第 1 步：ClockDivider.v —— 把 32768Hz 变成 1Hz

**为什么先写它**：整个系统的"一秒"就是这个模块给的，后面所有东西都靠它。它不依赖任何别的模块，最适合热身。

**要写的逻辑**：数 32768 个时钟周期，输出翻转一次。数到一半就翻转，这样输出正好是 1Hz、占空比 50%。

```verilog
module ClockDivider #(parameter integer DivideRatio = 32768) (
    input  wire SysRST,
    input  wire InputCLK,
    output wire OutputCLK
);
    localparam integer FlipCount = DivideRatio / 2;   // 数多少个周期翻转一次
    localparam integer W = $clog2(FlipCount);         // 计数器需要几根线
    reg [W-1:0] DivideCounter;
    reg ClockBuffer;

    assign OutputCLK = ClockBuffer;

    always @(posedge InputCLK or posedge SysRST) begin
        if (SysRST) begin
            DivideCounter <= 0;
            ClockBuffer   <= 1'b0;
        end else if (DivideCounter < FlipCount - 1) begin
            DivideCounter <= DivideCounter + 1;       // 还没数够，继续数
        end else begin
            DivideCounter <= 0;                       // 数够了，清零并翻转
            ClockBuffer   <= ~ClockBuffer;
        end
    end
endmodule
```

**验证**：把 `DivideRatio` 设成 500（这样仿真快），时钟周期 2ms，输出应该每 500 个周期翻转一次，即 1 秒一个完整方波。波形里看 `Out`：应该是一条高 500ms、低 500ms 的方波。

**常见坑**：
- `$clog2` 算出来的位宽要够，否则计数值溢出永远数不到 `FlipCount-1`。
- 不要在 `always` 里同时给同一个 `reg` 赋值两次（会综合出奇怪的东西）。

---

## 第 2 步：TimeCounter.v —— 模 N 计数器

**为什么第二个写**：它是另一个"通用零件"，秒、分、时三个计数器都是它，只是模值不同（60/60/24）。

**要写的逻辑**：`Increase` 为 1 时加 1，数到 `ModValue-1` 就回 0；并且要输出一个**进位信号**，告诉下一级"我数满一圈了"。

```verilog
module TimeCounter #(parameter integer ModValue = 24) (
    input  wire SysCLK,
    input  wire SysRST,
    input  wire Increase,
    output wire [$clog2(ModValue)-1:0] Count,
    output wire CarryOutput
);
    reg [$clog2(ModValue)-1:0] CountRegister;

    assign Count = CountRegister;
    assign CarryOutput = (CountRegister == ModValue - 1) && Increase;

    always @(posedge SysCLK or posedge SysRST) begin
        if (SysRST)                CountRegister <= 0;
        else if (Increase) begin
            if (CountRegister < ModValue - 1) CountRegister <= CountRegister + 1;
            else                              CountRegister <= 0;
        end
    end
endmodule
```

**关键设计点**：`CarryOutput` 用**组合逻辑**（`assign`），而不是"到顶后下一个时钟沿才输出"。这样秒计数器在 59 秒那一拍就把进位送给分计数器，级联时不会慢一拍。

**验证**：把两个计数器串起来测——第一个 `Increase` 接 1，第二个的 `Increase` 接第一个的 `CarryOutput`。波形里应该看到低位 0→9→0 时，高位才 +1，也就是"逢十进一"。设 `ModValue=10` 最好观察。

**常见坑**：
- 忘了 `Increase` 为 0 时保持不动 → 综合出锁存器（latch），仿真可能看着对，上板就错。
- 进位信号写成"寄存器输出"→ 级联时会慢一拍。

---

## 第 3 步：ClockCore.v —— 把零件拼成"会走的钟"

**现在才第一次出现"真正的功能"**：时、分、秒一起走，还能按键调时间。

**要实现的三件事**：

1. 用第 1 步的分频器产生 1Hz 的 `ClockPPS`。
2. 用三个第 2 步的计数器分别数秒（60）、分（60）、时（24），并串成级联。
3. **校时/校分**：按住 `AdjustHour` 时，时计数器每秒 +1；按住 `AdjustMinute` 时分计数器每秒 +1。

第 3 点是唯一的"技巧"，用或门把两种使能合并：

```verilog
assign MinuteIncrease = AdjustMinute | SecondCarryOutput;  // 正常进位 或 手动校分
assign HourIncrease   = AdjustHour   | MinuteCarryOutput;  // 正常进位 或 手动校时
```

然后把它们接到三个计数器的 `Increase` 上，时钟接 `ClockPPS`：

```verilog
TimeCounter #(60) SecondCounter (.SysCLK(ClockPPS), .Increase(1'b1),        .CarryOutput(SecondCarryOutput), .Count(ClockSecond), ...);
TimeCounter #(60) MinuteCounter (.SysCLK(ClockPPS), .Increase(MinuteIncrease), .CarryOutput(MinuteCarryOutput), .Count(ClockMinute), ...);
TimeCounter #(24) HourCounter   (.SysCLK(ClockPPS), .Increase(HourIncrease),   .CarryOutput(),                 .Count(ClockHour), ...);
```

再补一个给闹钟用的"跨天"信号（23:59:59 那一刻）：

```verilog
assign DayChanged = (ClockHour == 23) && (ClockMinute == 59) && (ClockSecond == 59);
```

**验证**：写个测试台，等 61 秒确认分钟进位；然后按住 `AdjustMinute` 59 拍、按住 `AdjustHour` 22 拍，看小时会不会快速跳。波形里看 `ClockSecond/Minute/Hour` 三条线。

**常见坑**：
- 校时的使能接错层级（比如把 `AdjustHour` 接到分计数器上）——对着端口名一个一个接。
- 三个计数器的时钟都要接 `ClockPPS`，别接成 `SysCLK`，否则会以 32768Hz 疯狂跑。

---

## 第 4 步：Alarm.v —— 到点响铃

**为什么能独立写**：它只"看"时间（`ClockHour/Minute/Second` 是输入），不产生时间。

**要写的逻辑**：

1. 把设定时间拼成一个整数：`{AlarmHour, AlarmMinute, 6'd0}`（秒位补 0，表示整分触发）。
2. 把当前时间也拼成整数，和它比较，`>=` 就响。
3. 用 `AlarmActivated` 记住"今天已经响过"，避免同一分钟内每秒重复触发。
4. `StopAlarm` 按下就停；`DayChanged` 到第二天就清掉"已响"标志。

```verilog
assign AlarmTime = {AlarmHour, AlarmMinute, 6'd0};
assign ClockTime = {ClockHour, ClockMinute, ClockSecond};
assign AlarmPulse = AlarmActive & ClockPPS;    // 和 1Hz 相与，变成"每秒滴一声"

always @(posedge SysCLK or posedge SysRST) begin
    if (SysRST)              begin AlarmActive <= 0; AlarmActivated <= 0; end
    else if (StopAlarm)      AlarmActive <= 0;
    else if (DayChanged)     AlarmActivated <= 0;
    else if (!AlarmActivated && ClockTime >= AlarmTime) begin
        AlarmActive <= 1'b1; AlarmActivated <= 1'b1;
    end
end
```

**验证**：测试台里直接手动改 `ClockHour/ClockMinute`（不用等真实时间），从 0:00 跳到 1:10，看 `AlarmPulse` 是否变高；再拉一下 `StopAlarm`，看它是否停。

**常见坑**：
- 用 `==` 比较而不是 `>=`：如果调时间时跳过了那一秒，闹钟就永远不响（这正是原工程 README 里记录的缺陷）。
- 忘了 `AlarmActivated`：响了以后每秒都触发一次，停不下来。

---

## 第 5 步：Chime.v —— 整点报时

**要写的逻辑**：当"分 = 0"且"秒很小"时，输出一声；和 1Hz 相与，就变成"每秒一声"。

```verilog
assign ChimePulse = ChimeActive & ClockPPS;

always @(posedge SysCLK or posedge SysRST) begin
    if (SysRST) ChimeActive <= 0;
    else if ((ClockMinute == 0) && (ClockSecond <= 5)) ChimeActive <= 1'b1;
    else                                             ChimeActive <= 1'b0;
end
```

**这里有个坑值得知道**：`ClockSecond <= 6'd5` 其实是 0、1、2、3、4、5 共 **6 声**。要 5 声应该写 `< 5` 或者 `<= 4`。原工程的 `PulseCount` 参数声明了却没用上，所以实际响 6 声。

**验证**：测试台里把 `ClockSecond` 从 59 手动递增到 10，看 `ChimePulse` 在 0~5 秒之间脉冲、之后停。

---

## 第 6 步：MultiFunctionalClock.v —— 顶层连线

到这里所有零件都有了，顶层**只做三件事**，不含任何逻辑：

1. 例化 `ClockCore`、`Alarm`、`Chime`。
2. 把 `ClockCore` 输出的时间接到另外两个模块的输入上。
3. 把两路响声合并成一根 `Buzzer` 引脚。

```verilog
assign Buzzer = AlarmPulse | ChimePulse;
```

**验证**：把顶层参数设成 `#(8)` 跑一个完整测试——闹钟设 00:01，等两分钟看 `Buzzer` 是否在 00:01:00 响起；再按 `StopAlarm`；再按住 `AdjustHour` 把时间调到 23 点，看跨天时 `DayChanged` 会不会出现。

---

## 第 7 步：调试与联调

真写起来，80% 的时间花在这一步。三个习惯：

1. **一次只改一个地方**，改完立刻跑仿真对比波形。
2. **波形里先看最上游的信号**（时钟、复位、PPS），上游不对，下游全是垃圾。
3. **不确定的信号就 `$dumpvars(0, TB)` 全 dump**，别猜。

如果要上 FPGA，还有三件工程没做、你需要自己补的事：按键消抖、二进制转数码管的动态扫描、蜂鸣器驱动（无源蜂鸣器还要自己产生音频方波）。

---

## 一句话总结

**顺序就是依赖顺序**：先两个通用零件（分频器、计数器），再把它们拼成走时核心，然后是两个只读时间的扩展功能，最后顶层连线。

**每写完一个文件就跑到波形上验证一次**，比写完六个文件再一起调试快十倍。
