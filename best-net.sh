#!/usr/bin/env bash

echo "================================================"
echo " 最优内核 & TCP 加速 自动识别脚本"
echo "================================================"

if [ "$EUID" -ne 0 ]; then
  echo "❌ 请使用 root 用户运行"
  exit 1
fi

KERNEL=$(uname -r)
VIRT=$(systemd-detect-virt 2>/dev/null || echo unknown)
MEM=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)

echo "🧠 当前内核：$KERNEL"
echo "🧠 虚拟化类型：$VIRT"
echo "🧠 内存大小：${MEM}MB"
echo "------------------------------------------------"

ALGOS=$(sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null)
echo "📡 支持的 TCP 算法：$ALGOS"

CC="cubic"
LEVEL="保底"

if echo "$ALGOS" | grep -qw bbr2 && [[ "$VIRT" != "openvz" && "$VIRT" != "lxc" ]] && [[ "$MEM" -ge 1024 ]]; then
  CC="bbr2"
  LEVEL="极限性能"
elif echo "$ALGOS" | grep -qw bbr; then
  CC="bbr"
  LEVEL="稳定最优"
fi

echo "🎯 自动选择方案：$CC（$LEVEL）"

cat > /etc/sysctl.d/99-best-net.conf << SYS
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=$CC
SYS

sysctl --system >/dev/null 2>&1

echo "------------------------------------------------"
echo "✅ 已启用：$CC + fq"
echo "⚡ 立即生效，无需重启"
echo "================================================"
