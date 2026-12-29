import json


def lambda_handler(event, context):
    for record in event.get("Records", []):
        body = record.get("body", "")
        print("Received message:", body)
    return {"statusCode": 200, "body": json.dumps({"ok": True})}
