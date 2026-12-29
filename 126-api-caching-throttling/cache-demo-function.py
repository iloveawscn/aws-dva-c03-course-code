import json
from datetime import datetime, timezone


def lambda_handler(event, context):
    generated_at = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {
        "statusCode": 200,
        "headers": {"content-type": "application/json"},
        "body": json.dumps({"message": "cache demo", "generatedAt": generated_at}),
    }
