#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""详细分析处理时间，包括各 Board 对比"""

import re
import sys
from collections import defaultdict

def parse_time(line):
    """解析时间值，支持 seconds 和 ms 两种格式"""
    match = re.search(r'([\d.]+)\s*(seconds|ms)', line)
    if match:
        value = float(match.group(1))
        unit = match.group(2)
        if unit == 'seconds':
            return value * 1000
        else:
            return value
    return None

def parse_board(line):
    """解析 Board ID"""
    match = re.search(r'Detector \[(\d+)\]', line)
    if match:
        return int(match.group(1))
    return None

def main():
    log_file = sys.argv[1] if len(sys.argv) > 1 else '/mnt/c/opt/trace.log'
    
    try:
        with open(log_file, 'r', encoding='utf-8', errors='ignore') as f:
            lines = f.readlines()
    except FileNotFoundError:
        print(f"错误: 日志文件不存在: {log_file}")
        return
    
    # 提取数据
    draw_board_times = defaultdict(list)
    total_times = defaultdict(list)
    
    for line in lines:
        board = parse_board(line)
        if board is None:
            continue
            
        if 'draw board time cost' in line:
            time_val = parse_time(line)
            if time_val is not None:
                draw_board_times[board].append(time_val)
        elif 'total detect time cost except for getting image' in line:
            time_val = parse_time(line)
            if time_val is not None:
                total_times[board].append(time_val)
    
    print("=" * 70)
    print("  详细性能分析报告")
    print("=" * 70)
    print("")
    
    # 1. draw board 时间分析
    print("=" * 70)
    print("  1. draw board 时间分析（最近 50 次）")
    print("=" * 70)
    
    all_draw_times = []
    for board in sorted(draw_board_times.keys()):
        times = draw_board_times[board][-50:]
        if times:
            all_draw_times.extend(times)
            min_val = min(times)
            max_val = max(times)
            avg_val = sum(times) / len(times)
            range_val = max_val - min_val
            
            print(f"\n  Board[{board}]:")
            print(f"    样本数: {len(times)}")
            print(f"    范围: {min_val:.1f}-{max_val:.1f}ms")
            print(f"    平均值: {avg_val:.1f}ms")
            print(f"    波动幅度: {range_val:.1f}ms")
    
    if all_draw_times:
        print(f"\n  总体统计（所有 Board）:")
        print(f"    样本数: {len(all_draw_times)}")
        print(f"    范围: {min(all_draw_times):.1f}-{max(all_draw_times):.1f}ms")
        print(f"    平均值: {sum(all_draw_times)/len(all_draw_times):.1f}ms")
        print(f"    波动幅度: {max(all_draw_times) - min(all_draw_times):.1f}ms")
    
    # 2. 总处理时间分析
    print("")
    print("=" * 70)
    print("  2. 总处理时间分析（最近 30 次，不含 get image）")
    print("=" * 70)
    
    for board in sorted(total_times.keys()):
        times = total_times[board][-30:]
        if times:
            min_val = min(times)
            max_val = max(times)
            avg_val = sum(times) / len(times)
            range_val = max_val - min_val
            
            print(f"\n  Board[{board}]:")
            print(f"    样本数: {len(times)}")
            print(f"    范围: {min_val:.1f}-{max_val:.1f}ms")
            print(f"    平均值: {avg_val:.1f}ms")
            print(f"    波动幅度: {range_val:.1f}ms")
    
    # 3. 优化建议
    print("")
    print("=" * 70)
    print("  3. 优化建议")
    print("=" * 70)
    
    if all_draw_times:
        max_range = max(all_draw_times) - min(all_draw_times)
        if max_range > 500:
            print("  ❌ 波动非常大（> 500ms）")
            print("     建议:")
            print("     1. 尝试增加 TBB 线程数: LPLS_TBB_THREADS=12")
            print("     2. 或减少 TBB 线程数: LPLS_TBB_THREADS=6")
            print("     3. 检查是否有异常慢的 Board（如 Board[2] 的 1533ms）")
        elif max_range > 200:
            print("  ⚠️  波动较大（200-500ms）")
            print("     建议:")
            print("     1. 继续观察 10-15 分钟，让数据稳定")
            print("     2. 如果波动持续，尝试调整 TBB 线程数")
        else:
            print("  ✅ 波动较小（< 200ms），优化效果良好")
    
    print("")
    print("=" * 70)

if __name__ == '__main__':
    main()
