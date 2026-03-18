#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""分析 draw board 时间，检查优化效果"""

import re
import sys

def parse_time(line):
    """解析时间值，支持 seconds 和 ms 两种格式"""
    # 匹配 "0.123456 seconds" 或 "1.23456ms"
    match = re.search(r'([\d.]+)\s*(seconds|ms)', line)
    if match:
        value = float(match.group(1))
        unit = match.group(2)
        if unit == 'seconds':
            return value * 1000  # 转换为毫秒
        else:
            return value  # 已经是毫秒
    return None

def main():
    log_file = sys.argv[1] if len(sys.argv) > 1 else '/mnt/c/opt/trace.log'
    
    try:
        with open(log_file, 'r', encoding='utf-8', errors='ignore') as f:
            lines = f.readlines()
    except FileNotFoundError:
        print(f"错误: 日志文件不存在: {log_file}")
        return
    
    # 提取所有 draw board 时间
    times = []
    for line in lines:
        if 'draw board time cost' in line:
            time_val = parse_time(line)
            if time_val is not None:
                times.append(time_val)
    
    if not times:
        print("未找到 draw board 时间数据")
        return
    
    # 分析最近 50 次
    recent_times = times[-50:]
    
    if recent_times:
        min_val = min(recent_times)
        max_val = max(recent_times)
        avg_val = sum(recent_times) / len(recent_times)
        range_val = max_val - min_val
        cv = (range_val / avg_val * 100) if avg_val > 0 else 0
        
        print("=" * 60)
        print("  draw board 时间分析（最近 50 次）")
        print("=" * 60)
        print(f"  样本数: {len(recent_times)}")
        print(f"  范围: {min_val:.1f}-{max_val:.1f}ms")
        print(f"  平均值: {avg_val:.1f}ms")
        print(f"  波动幅度: {range_val:.1f}ms")
        print(f"  变异系数: {cv:.1f}%")
        print("")
        
        # 显示最新 5 条
        print("  最新 5 条:")
        for i, t in enumerate(recent_times[-5:], 1):
            print(f"    {i}. {t:.2f}ms")
        print("")
        
        # 优化效果评估
        print("=" * 60)
        print("  优化效果评估")
        print("=" * 60)
        if range_val < 200:
            print("  ✅ 波动较小（< 200ms），优化效果良好")
        elif range_val < 400:
            print("  ⚠️  波动中等（200-400ms），可进一步优化")
        else:
            print("  ❌ 波动较大（> 400ms），建议调整 TBB 线程数")
        print("")

if __name__ == '__main__':
    main()
