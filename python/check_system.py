#!/usr/bin/env python3
# check_system.py - CentOS 系统巡检脚本（Python 版）
# 依赖: psutil
# 输出到 /var/log/ops_report/daily_YYYY-MM-DD.txt

import os
import sys
import datetime
import socket

try:
    import psutil
except ImportError:
    print("需要安装 psutil: yum install -y python3-psutil 或 pip3 install psutil", file=sys.stderr)
    sys.exit(1)

REPORT_DIR = "/var/log/ops_report"
REPORT_FILE = os.path.join(REPORT_DIR, "daily_{}.txt".format(datetime.date.today().isoformat()))

CPU_THRESHOLD = 80
MEM_THRESHOLD = 85
DISK_THRESHOLD = 85
LOAD_THRESHOLD = 4.0

os.makedirs(REPORT_DIR, exist_ok=True)

alerts = 0
lines = []

def log(msg):
    lines.append(msg)
    print(msg)

def alert(msg):
    global alerts
    alerts += 1
    log("[ALERT] " + msg)

log("==========================================")
log("系统巡检报告  {}  主机: {}".format(
    datetime.datetime.now().strftime("%F %T"), socket.gethostname()))
log("==========================================")

# 1. CPU
cpu_usage = psutil.cpu_percent(interval=1)
log("[CPU] 使用率: {:.0f}% (阈值 {}%)".format(cpu_usage, CPU_THRESHOLD))
if cpu_usage >= CPU_THRESHOLD:
    alert("CPU 使用率 {:.0f}% 超过阈值 {}%".format(cpu_usage, CPU_THRESHOLD))

# 2. 负载
load1, load5, load15 = os.getloadavg()
log("[LOAD] 1分钟: {:.2f}  5分钟: {:.2f}  15分钟: {:.2f}".format(load1, load5, load15))
if load1 >= LOAD_THRESHOLD:
    alert("1分钟负载 {:.2f} 超过阈值 {}".format(load1, LOAD_THRESHOLD))

# 3. 内存
mem = psutil.virtual_memory()
log("[MEM] 使用率: {:.0f}% ({:.0f}M / {:.0f}M, 阈值 {}%)".format(
    mem.percent, mem.used / 1024 / 1024, mem.total / 1024 / 1024, MEM_THRESHOLD))
if mem.percent >= MEM_THRESHOLD:
    alert("内存使用率 {:.0f}% 超过阈值 {}%".format(mem.percent, MEM_THRESHOLD))

# 4. 磁盘
log("[DISK] 各分区使用率:")
skip_fs = {"tmpfs", "devtmpfs", "squashfs", "overlay", "iso9660"}
for part in psutil.disk_partitions():
    if part.fstype in skip_fs:
        continue
    try:
        usage = psutil.disk_usage(part.mountpoint)
    except PermissionError:
        continue
    log("  {}: {:.0f}%".format(part.mountpoint, usage.percent))
    if usage.percent >= DISK_THRESHOLD:
        alert("磁盘 {} 使用率 {:.0f}% 超过阈值 {}%".format(
            part.mountpoint, usage.percent, DISK_THRESHOLD))

# 5. 进程
def check_process(name):
    pids = []
    for p in psutil.process_iter(["name"]):
        try:
            if p.info["name"] and p.info["name"] == name:
                pids.append(str(p.pid))
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            continue
    if pids:
        log("[PROC] {}: RUNNING (PID: {})".format(name, " ".join(pids)))
    else:
        alert("进程 {} 未运行".format(name))

log("[PROC] 检查关键进程:")
check_process("mysqld")
check_process("redis-server")

log("------------------------------------------")
log("巡检完成，告警数量: {}".format(alerts))
log("")

with open(REPORT_FILE, "a") as f:
    f.write("\n".join(lines) + "\n")
