import logging
from sys import argv
from pathlib import Path
from argparse import ArgumentParser
from subprocess import Popen, PIPE, STDOUT

logging.basicConfig(
    level=logging.INFO,
    format='%(name)s: [%(levelname)s] %(message)s'
)
Logger = logging.getLogger('数字电子技术基础课程设计')

ProjectRoot = Path(__file__).parent.parent.absolute()
Logger.info(f"正在仿真，项目根目录：{ProjectRoot}")

AvailableTestModule = {
    'ClockDivider': {
        'TestType': '单元测试',
        'TestSources': [
            f'{str(ProjectRoot)}/tests/Unit/TestBench_ClockDivider.v'
        ]
    }, 
    'TimeCounter': {
        'TestType': '单元测试',
        'TestSources': [
            f'{str(ProjectRoot)}/tests/Unit/TestBench_TimeCounter.v'
        ]
    },
    'ClockCore': {
        'TestType': '集成测试',
        'TestSources': [
            f'{str(ProjectRoot)}/tests/Integration/TestBench_ClockCore.v'
        ]
    },
    'Alarm': {
        'TestType': '单元测试',
        'TestSources': [
            f'{str(ProjectRoot)}/tests/Unit/TestBench_Alarm.v'
        ]
    },
    'Chime': {
        'TestType': '单元测试',
        'TestSources': [
            f'{str(ProjectRoot)}/tests/Unit/TestBench_Chime.v'
        ]
    },
    'MultiFunctionalClock': {
        'TestType': '集成测试',
        'TestSources': [
            f'{str(ProjectRoot)}/tests/Integration/TestBench_MultiFunctionalClock.v'
        ]
    }
}

def run_test(module: str) -> None:
    if not module in AvailableTestModule.keys():
        Logger.error(f"测试模块 {module} 不存在")
        return
    Logger.info(f"正在运行{AvailableTestModule[module]['TestType']}： {module}")
    process = Popen(
        args = ['iverilog', '-o', f'{str(ProjectRoot)}/build/{module}.vvp', *AvailableTestModule[module]['TestSources']],
        cwd = ProjectRoot,
        stdout = PIPE,
        stderr = STDOUT,
        text = True,
        bufsize = 1,
        universal_newlines = True
    )
    for line in process.stdout: #type: ignore
        Logger.info(line)
    process.wait()
    if process.returncode != 0:
        Logger.error(f"测试模块 {module} 编译失败, 返回码：{process.returncode}")
        return
    Logger.info(f"测试模块 {module} 编译成功, 开始运行...")
    process = Popen(
        args = ['vvp', '-n', f'{str(ProjectRoot)}/build/{module}.vvp'],
        cwd = ProjectRoot,
        stdout = PIPE,
        stderr = STDOUT,
        text = True,
        bufsize = 1,
        universal_newlines = True
    )
    for line in process.stdout: #type: ignore
        Logger.info(line)
    process.wait()
    if process.returncode != 0:
        Logger.error(f"测试模块 {module} 运行失败, 返回码：{process.returncode}")
        return
    Logger.info(f"测试模块 {module} 运行成功, 波形已生成")


def main() -> None:
    parser = ArgumentParser()
    parser.add_argument('-l', '--list', action='store_true', help='列出所有可用的测试模块')
    parser.add_argument('-m', '--module', type=str, nargs='+', help='指定需要运行的测试模块')
    args = parser.parse_args(argv[1:])
    if args.list:
        Logger.info(f"可用的测试模块：{list(AvailableTestModule.keys())}")
        return
    if args.module:
        if 'all' in args.module:
            for module in AvailableTestModule.keys():
                run_test(module)
        else:
            if not set(args.module).issubset(set(AvailableTestModule.keys())):
                Logger.error(f"测试模块 {args.module} 不存在")
                return
            for module in args.module:
                run_test(module)



if __name__ == '__main__':
    main()
