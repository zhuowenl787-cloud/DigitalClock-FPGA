# 从这里开始：这个项目到底哪些是代码

## 一、先分清：哪些是他写的，哪些不是

这个文件夹里现在一共有 35 个文件，但**他自己写的只有 13 个**，剩下 22 个是文档、图片、成品报告。

### 是他的代码（13 个）

| 文件 | 是什么 | 行数 |
|---|---|---|
| `hdl/MultiFunctionalClock.v` | 顶层，把所有零件连起来 | 55 |
| `hdl/core/ClockCore.v` | 走时核心（时/分/秒怎么走） | 49 |
| `hdl/core/modules/ClockDivider.v` | 分频器：把 32768Hz 变成 1Hz | 31 |
| `hdl/core/modules/TimeCounter.v` | 计数器：0 数到 N 归零 | 30 |
| `hdl/extensions/Alarm.v` | 闹钟 | 39 |
| `hdl/extensions/Chime.v` | 整点报时 | 26 |
| `tests/Unit/TestBench_*.v`（4 个） | 单元测试 | 204 |
| `tests/Integration/TestBench_*.v`（2 个） | 集成测试 | 122 |
| `tests/RunTests.py` | 自动跑仿真的脚本 | 116 |

**记忆口诀：`.v` 结尾的是代码（12 个），`.py` 是跑测试的脚本（1 个）。**

### 不是代码（22 个）

| 东西 | 是什么 | 要不要看 |
|---|---|---|
| `README.md` | 项目说明，讲功能和已知缺陷 | 可以看，像 README |
| `report/report.tex` | 课设报告的源文件（LaTeX 排版语言） | 想抄报告再看 |
| `images/`（17 张 PNG） | 报告里插的电路结构图、仿真波形图 | 想看效果可以看 |
| `_report-assets/`（工程外，24MB） | 报告用的中文字体，已经移到上一级目录 | **完全不用管**，只为编译报告而留 |
| `build/` | 跑仿真时自动生成的中间文件 | 现在没有，第一次跑测试时才会出现 |

## 二、Verilog 不是"程序"，是"描述电路"

普通代码是"一步一步执行"，Verilog 是**画电路**：你写的是"这里有一条线、那里有一个触发器"，软件负责把它变成真实的电路。

所以每个 `.v` 文件的结构都长这样：

```verilog
module 零件名 ( 引脚列表 );      // 第一行：这个零件的名字和它的"脚"
    // 中间：零件内部怎么连
endmodule                        // 最后一行：结束
```

## 三、怎么读一个文件：拿最短的 30 行练手

打开 `hdl/core/modules/TimeCounter.v`，就是这 30 行。一行一行翻译成大白话：

```verilog
module TimeCounter #(parameter integer ModValue = 24) (
```
> 声明一个零件，叫 `TimeCounter`（时间计数器）。
> `#(parameter ... = 24)` 是**可调参数**：默认数到 24 就归零。后面有人把它改成 60，就变成"数到 60 归零"，用来数秒和数分。

```verilog
    input  wire SysCLK,        // 输入：时钟，像一个节拍器，一直在"滴、滴、滴"
    input  wire SysRST,        // 输入：复位，拉高就把计数器清零
    input  wire Increase,      // 输入：要不要加 1（为 1 才数数）
    output wire [$clog2(ModValue) - 1:0] Count,  // 输出：当前数到几
    output wire CarryOutput    // 输出：数到顶了，通知下一级"该你了"
);
```
> `input` 是输入脚，`output` 是输出脚。
> `[4:0]` 这种方括号是**位宽**，5 根线。`$clog2(ModValue)` 是"数到 24 需要几根线"，算出来是 5。

```verilog
reg [$clog2(ModValue) - 1:0] CountRegister;
```
> 零件内部的一个**寄存器**，就是"记住当前数到几"的那块记忆。`reg` 表示它会存值、会变。

```verilog
assign Count = CountRegister;
assign CarryOutput = (CountRegister == ModValue - 1) && Increase;
```
> 这两行是**纯接线**，不做计算。
> 第一行：把内部记忆的值接到输出脚上。
> 第二行：如果"已经数到顶了"并且"还要求加 1"，就输出一个进位信号给下一级。

```verilog
always @(posedge SysCLK or posedge SysRST) begin
```
> 关键的一句：**每当时钟上升沿到来，或者复位信号来时，执行下面这段**。
> 这就是"节拍器每响一下，电路动一下"。

```verilog
    if(SysRST) begin
        CountRegister <= 0;                     // 复位：清零
    end else begin
        if(Increase) begin                      // 要求加 1
            if(CountRegister < ModValue - 1)
                CountRegister <= CountRegister + 1;   // 没到顶：加 1
            else
                CountRegister <= 0;                   // 到顶了：回零
        end
    end
end
```
> `<=` 是"在下一个节拍把这个值存进去"，电路里就是触发器的行为。
> 整个逻辑就是一句话：**复位就清零；要数数就加 1，数到顶归零；不数就保持不动。**

到这儿，30 行就读完了。整个项目剩下的 5 个 `.v` 文件，都是这个套路的组合：定义引脚 → 定义内部记忆 → 接线 → 在时钟沿里改记忆。

## 四、怎么"跑起来"看到结果

代码不能像 Python 那样直接 `python xxx.py`，要先用仿真器把电路"模拟"出来。你这台机器已经装好了。

打开终端（VS Code 里按 `` Ctrl+` ``），进到项目目录，然后三条命令：

```powershell
cd DigitalCircuitCourseDesign_MultiFunctionalClock      # 进入项目
mkdir build -Force                                      # 建输出目录（只需一次）
python tests\RunTests.py -m all                          # 跑全部 6 个测试，约 0.7 秒
```

看到每个模块都打印 `运行成功, 波形已生成` 就说明跑通了。然后：

```powershell
gtkwave build\MultiFunctionalClock.vcd
```

弹出的窗口里就是**波形图**：横轴是时间，每条线的高低表示信号 0/1。看这几条就懂电路在干什么：

- `ClockSecond`：每过一秒 +1，从 0 数到 59 再回 0
- `ClockMinute`：秒满 60 进一位
- `ClockHour`：分满 60 进一位，到 23 后回 0
- `Buzzer`：到设定时间就在 0 和 1 之间跳（响铃）

## 五、想动手改，从这三个"安全"的改动开始

1. 把 `hdl/core/ClockCore.v` 里的 `TimeCounter #(60)` 改成 `#(5)`，重新跑测试，波形里秒数会变成 0-4 循环——最直观地理解"参数"。
2. 把 `hdl/extensions/Chime.v` 里的 `ClockSecond <= 6'd5` 改成 `< 6'd5`，报时就从 6 声变 5 声。
3. 改 `tests/Unit/TestBench_Chime.v` 里 `#2` 的延时，看波形窗口怎么变化。

改完跑 `python tests\RunTests.py -m Chime`，再开 `build\Chime.vcd` 对比，就知道自己改的东西起了什么作用。

## 六、报告怎么看

**直接双击 `report.pdf`**，17 页，目录、页眉、字体都是排好的，这是成品的课设报告。

`report/report.tex` 是它的源文件，不是 Word，不能双击打开；只有在你想改报告内容时才需要碰它。改完之后重新编译：

```powershell
cd DigitalCircuitCourseDesign_MultiFunctionalClock
cd report && xelatex report.tex
cd report && xelatex report.tex          # 跑两遍，目录和页码才对得上
```

编译会用上一级目录里的字体（`../_report-assets/fonts/`），那个文件夹是故意放在工程外面的，所以 VS Code 里看不到它。`images/` 里的 17 张图是报告插图，删了报告就编不过。
