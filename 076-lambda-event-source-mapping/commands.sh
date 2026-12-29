#!/usr/bin/env bash
set -euo pipefail
# Replace placeholders before running in your own account.
FUNCTION_NAME="EventSource-SQS"
QUEUE_ARN="<QUEUE_ARN>"
ESM_UUID="<ESM_UUID>"
aws lambda create-event-source-mapping --function-name "$FUNCTION_NAME" --batch-size 10 --event-source-arn "$QUEUE_ARN"
aws lambda list-event-source-mappings --function-name "$FUNCTION_NAME" --event-source-arn "$QUEUE_ARN"
aws lambda delete-event-source-mapping --uuid "$ESM_UUID"
