#!/bin/bash
# check_system.sh - CentOS 系统巡检脚本
# 检查 CPU、内存、磁盘使用率、负载、MySQL/Redis 进程存活
# 输出到 /var/log/ops_report/daily_YYYY-MM-DD.txt

set -u

REPORT_DIR="/var/log/ops_report"
REPORT_FILE="${REPORT_DIR}/daily_$(date +%F).txt"

CPU_THRESHOLD=80
MEM_THRESHOLD=85
DISK_THRESHOLD=85
LOAD_THRESHOLD=4.0

mkdir -p "$REPORT_DIR"
ALERTS=0

log() {
    echo "$1" | tee -a "$REPORT_FILE"
}

alert() {
    ALERTS=$((ALERTS + 1))
    echo "[ALERT] $1" | tee -a "$REPORT_FILE"
}

log "=========================================="
log "系统巡检报告  $(date '+%F %T')  主机: $(hostname)"
log "=========================================="

# 1. CPU 使用率
CPU_USAGE=$(top -bn1 | awk '/Cpu\(s\)/ {printf "%.0f", 100 - $8}')
log "[CPU] 使用率: ${CPU_USAGE}% (阈值 ${CPU_THRESHOLD}%)"
if [ "$CPU_USAGE" -ge "$CPU_THRESHOLD" ]; then
    alert "CPU 使用率 ${CPU_USAGE}% 超过阈值 ${CPU_THRESHOLD}%"
fi

# 2. 负载
read -r LOAD1 LOAD5 LOAD15 _ < /proc/loadavg
log "[LOAD] 1分钟: ${LOAD1}  5分钟: ${LOAD5}  15分钟: ${LOAD15}"
if awk "BEGIN{exit !(${LOAD1} >= ${LOAD_THRESHOLD})}"; then
    alert "1分钟负载 ${LOAD1} 超过阈值 ${LOAD_THRESHOLD}"
fi

# 3. 内存
MEM_USAGE=$(free | awk '/^Mem:/ {printf "%.0f", $3/$2*100}')
MEM_TOTAL=$(free -m | awk '/^Mem:/ {print $2}')
MEM_USED=$(free -m | awk '/^Mem:/ {print $3}')
log "[MEM] 使用率: ${MEM_USAGE}% (${MEM_USED}M / ${MEM_TOTAL}M, 阈值 ${MEM_THRESHOLD}%)"
if [ "$MEM_USAGE" -ge "$MEM_THRESHOLD" ]; then
    alert "内存使用率 ${MEM_USAGE}% 超过阈值 ${MEM_THRESHOLD}%"
fi

# 4. 磁盘
log "[DISK] 各分区使用率:"
while read -r usage mount; do
    usage_pct=${usage%\%}
    log "  ${mount}: ${usage_pct}%"
    if [ "$usage_pct" -ge "$DISK_THRESHOLD" ]; then
        alert "磁盘 ${mount} 使用率 ${usage_pct}% 超过阈值 ${DISK_THRESHOLD}%"
    fi
done < <(df -P -x tmpfs -x devtmpfs -x squashfs -x iso9660 | awk 'NR>1 {print $5, $6}')

# 5. 进程存活
check_process() {
    local name="$1"
    if pgrep -x "$name" > /dev/null 2>&1; then
        log "[PROC] ${name}: RUNNING (PID: $(pgrep -x "$name" | tr '\n' ' '))"
    else
        alert "进程 ${name} 未运行"
    fi
}

log "[PROC] 检查关键进程:"
check_process mysqld
check_process redis-server

log "------------------------------------------"
log "巡检完成，告警数量: ${ALERTS}"
log ""
exit 0
