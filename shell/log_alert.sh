#!/bin/bash
# log_alert.sh - 日志 ERROR 统计与阈值告警
# 用法: ./log_alert.sh [日志文件] [阈值]
# 默认: /var/log/messages 阈值 10

set -u

LOG_FILE="${1:-/var/log/messages}"
THRESHOLD="${2:-10}"
REPORT_DIR="/var/log/ops_report"
REPORT_FILE="${REPORT_DIR}/log_alert_$(date +%F).txt"

mkdir -p "$REPORT_DIR"

if [ ! -r "$LOG_FILE" ]; then
    echo "[$(date '+%F %T')] ERROR: 日志文件不可读: $LOG_FILE" | tee -a "$REPORT_FILE"
    exit 1
fi

ERROR_COUNT=$(grep -ci "error" "$LOG_FILE" 2>/dev/null)

{
    echo "[$(date '+%F %T')] 日志告警检查"
    echo "  日志文件: $LOG_FILE"
    echo "  ERROR 数量: $ERROR_COUNT"
    echo "  阈值: $THRESHOLD"
} | tee -a "$REPORT_FILE"

if [ "$ERROR_COUNT" -ge "$THRESHOLD" ]; then
    MSG="[ALERT] $LOG_FILE 中 ERROR 数量 ${ERROR_COUNT} 达到/超过阈值 ${THRESHOLD}"
    echo "$MSG" | tee -a "$REPORT_FILE"
    echo "$MSG" >&2
    exit 1
fi

exit 0
