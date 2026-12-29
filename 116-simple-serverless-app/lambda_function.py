import json


def lambda_handler(event, context):
    for record in event.get("Records", []):
        body = record.get("body", "")
        print(f"Received message body: {body}")
        try:
            message = json.loads(body)
            print(f"Subject: {message.get('Subject')}")
            print(f"Message: {message.get('Message')}")
        except json.JSONDecodeError:
            print("Body is not an SNS notification envelope")
    return {"statusCode": 200, "body": "Processed successfully"}
