#!/usr/bin/env bash
# 顶云AWS爱好者 - GlobalOrdersLab 一键复现脚本
# 用法：bash reproduce.sh {setup|replica|cleanup}
#   setup   创建东京演示表（按需 + 流新旧映像）并灌入 3 条预置订单
#   replica 为表添加新加坡副本（ap-southeast-1）并等待状态 ACTIVE
#   cleanup 先删副本再删主表，并在东京/新加坡双区只读验空
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

case "${1:-}" in
    setup)
        python3 "$SCRIPT_DIR/setup_table.py"
        ;;
    replica)
        python3 "$SCRIPT_DIR/add_replica.py"
        ;;
    cleanup)
        python3 "$SCRIPT_DIR/cleanup.py"
        ;;
    *)
        echo "用法：bash reproduce.sh {setup|replica|cleanup}" >&2
        exit 1
        ;;
esac
