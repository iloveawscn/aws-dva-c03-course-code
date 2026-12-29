#!/usr/bin/env bash
# 113 SQS 队列操作 — CloudShell 命令清单
# 把 QUEUE_URL 替换为 aws sqs list-queues 输出中 my-std 的队列 URL（地址含账号 ID，请注意保护隐私）
set -euo pipefail

QUEUE_URL="QUEUE-URL"

# 1) 列出队列：返回队列 URL 列表（三只演示队列都在）
aws sqs list-queues

# 2) 发送一条消息（控制台轮询可见 test message）
aws sqs send-message --queue-url "$QUEUE_URL" --message-body "test message"

# 3) 发送带交付延迟的消息：10 秒后才可见
aws sqs send-message --queue-url "$QUEUE_URL" --message-body "test message 2" --delay-seconds 10

# 4) 短轮询：等待时间 0，空队列立刻返回空响应
aws sqs receive-message --queue-url "$QUEUE_URL" --wait-time-seconds 0

# 5) 长轮询：最多等待 10 秒，等待窗口内有消息立刻返回
aws sqs receive-message --queue-url "$QUEUE_URL" --wait-time-seconds 10

# 6) 长轮询对照：右侧终端先运行第 5 条进入等待，10 秒内在左侧终端执行本行
aws sqs send-message --queue-url "$QUEUE_URL" --message-body "test-long-short-polling"
