import boto3

dynamo = boto3.client("dynamodb")


def format_item(raw_item):
    formatted = {}
    for key, value in raw_item.items():
        if isinstance(value, bool):
            formatted[key] = {"BOOL": value}
        elif isinstance(value, str):
            formatted[key] = {"S": value}
        elif isinstance(value, (int, float)):
            formatted[key] = {"N": str(value)}
        elif isinstance(value, dict):
            formatted[key] = {"M": format_item(value)}
        elif isinstance(value, list):
            formatted[key] = {"L": [format_list_item(item) for item in value]}
        else:
            raise ValueError(f"Unsupported type for key {key}: {type(value)}")
    return formatted


def format_list_item(item):
    if isinstance(item, bool):
        return {"BOOL": item}
    if isinstance(item, str):
        return {"S": item}
    if isinstance(item, (int, float)):
        return {"N": str(item)}
    if isinstance(item, dict):
        return {"M": format_item(item)}
    raise ValueError(f"Unsupported list item: {type(item)}")


def format_updates(raw_updates):
    formatted = {}
    for key, value in raw_updates.items():
        action = value.get("Action", "PUT")
        formatted[key] = {
            "Value": format_item({key: value["Value"]})[key],
            "Action": action,
        }
    return formatted


def lambda_handler(event, context):
    operation = event.get("operation")
    payload = dict(event.get("payload") or {})
    if event.get("tableName"):
        payload["TableName"] = event["tableName"]

    try:
        if operation == "create":
            payload["Item"] = format_item(payload["Item"])
            dynamo.put_item(**payload)
            key = {k: v for k, v in payload["Item"].items() if "id" in k.lower()}
            item = dynamo.get_item(TableName=payload["TableName"], Key=key).get("Item")
            return {"operation": "create", "item": item}
        if operation == "read":
            payload["Key"] = format_item(payload["Key"])
            item = dynamo.get_item(**payload).get("Item")
            return {"operation": "read", "item": item}
        if operation == "update":
            payload["Key"] = format_item(payload["Key"])
            payload["AttributeUpdates"] = format_updates(payload["AttributeUpdates"])
            dynamo.update_item(**payload)
            return {"operation": "update", "updated": True}
        if operation == "delete":
            payload["Key"] = format_item(payload["Key"])
            dynamo.delete_item(**payload)
            return {"operation": "delete", "deleted": True}
        if operation == "list":
            result = dynamo.scan(**payload)
            return {
                "operation": "list",
                "count": result.get("Count"),
                "items": result.get("Items"),
            }
        if operation == "echo":
            return {"operation": "echo", "result": "Success", "payload": payload}
        if operation == "ping":
            return {"operation": "ping", "result": "pong"}
        raise ValueError(f"Unknown operation: {operation}")
    except Exception as exc:
        return {"operation": operation, "error": str(exc)}
