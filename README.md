# linux-ops-scripts1

CentOS 系统巡检与日志告警脚本集合，覆盖 CPU、内存、磁盘使用率、负载、MySQL/Redis 进程存活检查，以及日志 ERROR 统计与阈值告警。

## 目录结构

linux-ops-scripts1/
├── README.md
├── shell/
│   ├── check_system.sh
│   └── log_alert.sh
├── python/
│   └── check_system.py
└── examples/
    └── daily_report_sample.txt

## 环境要求

- CentOS 7
- Shell 脚本：bash、procps（top/pgrep）、coreutils、awk
- Python 脚本：Python 3 + psutil

安装 Python 依赖：

    yum install -y epel-release
    yum install -y python3 python3-psutil

## 运行方式

### Shell 版系统巡检

    chmod +x shell/check_system.sh shell/log_alert.sh
    ./shell/check_system.sh

输出追加到 /var/log/ops_report/daily_YYYY-MM-DD.txt。

### 日志告警

    ./shell/log_alert.sh /var/log/messages 10

第一个参数为日志文件路径（默认 /var/log/messages），第二个参数为 ERROR 数量阈值（默认 10）。超过阈值时输出 ALERT 并以非零状态退出。

### Python 版系统巡检

    python3 python/check_system.py

输出与 Shell 版一致，追加到同一日报文件。

## 阈值说明

| 检查项 | 阈值 | 说明 |
|--------|------|------|
| CPU 使用率 | 80% | 超过触发告警 |
| 内存使用率 | 85% | 超过触发告警 |
| 磁盘使用率 | 85% | 任一分区超过触发告警 |
| 1 分钟负载 | 4.0 | 超过触发告警 |
| 日志 ERROR 数量 | 10（默认） | 可通过命令行参数调整 |

阈值可在各脚本顶部变量中修改。

## crontab 配置

    0 8 * * * /root/linux-ops-scripts1/shell/check_system.sh >> /var/log/ops_report/cron.log 2>&1
    0 */2 * * * /root/linux-ops-scripts1/shell/log_alert.sh /var/log/messages 10 >> /var/log/ops_report/cron.log 2>&1

## 输出样例

见 examples/daily_report_sample.txt。
