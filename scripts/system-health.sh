#!/bin/bash

echo "=== System Health Report ==="
server_name=$(hostname)
report_time=$(date)
disk_usage=$(df --output=pcent / | tail -n 1 | tr -d ' %')
disk_threshold=80
health_status=0

check_service() {
	local service_name="$1"
	systemctl is-active --quiet "$service_name"
}

echo "Hostname: $server_name"

echo "Date: $report_time"

echo "System uptime:"
uptime

echo "Memory usage:"
free -h

echo "Root filesystem usage:"
df -h /
if ((disk_usage >= disk_threshold)); then
	echo "WARNING: High disk usage"
	health_status=1
else
	echo "OK: Disk usage is within limits"
fi

echo "Service health checks:"
for service in ssh.service cron.service systemd-resolved.service; do
	if check_service "$service"; then
		echo "OK: $service"
	else
		echo "WARNING: $service is not active"
		health_status=1
	fi
done

exit "$health_status"
