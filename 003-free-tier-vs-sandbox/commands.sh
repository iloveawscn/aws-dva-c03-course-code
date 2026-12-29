#!/usr/bin/env bash
# 003 AWS CLI reference for the lesson 003 monthly cost budget (hol-b11-monthly-budget).
# The account ID is resolved dynamically and never printed. Uses a placeholder e-mail address.
set -euo pipefail
export AWS_DEFAULT_REGION="us-east-1"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

# ---------- 1) Create the monthly cost budget with 80% ACTUAL and 100% FORECASTED alerts ----------
aws budgets create-budget \
  --account-id "$ACCOUNT_ID" \
  --budget '{"BudgetName":"hol-b11-monthly-budget","BudgetLimit":{"Amount":"5","Unit":"USD"},"TimeUnit":"MONTHLY","BudgetType":"COST"}' \
  --notifications-with-subscribers '[
    {"Notification":{"NotificationType":"ACTUAL","ComparisonOperator":"GREATER_THAN","Threshold":80,"ThresholdType":"PERCENTAGE"},
     "Subscribers":[{"SubscriptionType":"EMAIL","Address":"hol-b11-demo@example.com"}]},
    {"Notification":{"NotificationType":"FORECASTED","ComparisonOperator":"GREATER_THAN","Threshold":100,"ThresholdType":"PERCENTAGE"},
     "Subscribers":[{"SubscriptionType":"EMAIL","Address":"hol-b11-demo@example.com"}]}
  ]' \
  --no-cli-pager && echo "budget-created"

# ---------- 2) Read-only check (prints names/limits only, no account ID) ----------
aws budgets describe-budgets --account-id "$ACCOUNT_ID" --no-cli-pager \
  --query 'Budgets[?BudgetName==`hol-b11-monthly-budget`].[BudgetName,BudgetLimit.Amount,BudgetLimit.Unit,TimeUnit]' --output text

# ---------- 3) Delete the demo budget and verify ----------
aws budgets delete-budget --account-id "$ACCOUNT_ID" --budget-name hol-b11-monthly-budget --no-cli-pager && echo "budget-deleted"
aws budgets describe-budgets --account-id "$ACCOUNT_ID" --no-cli-pager \
  --query 'Budgets[?BudgetName==`hol-b11-monthly-budget`].BudgetName' --output text
echo "verify-done"
