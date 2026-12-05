
import json

THRESHOLD = 0.7285971123178043


def lambda_handler(event, context):
    try:
        body = event

        if "body" in event:
            body = event["body"]

            if isinstance(body, str):
                body = json.loads(body)

        building_id = body.get("building_id")
        anomaly_score = float(body["anomaly_score"])
        anomaly_prediction = int(body["anomaly_prediction"])

        if not 0 <= anomaly_score <= 1:
            raise ValueError("anomaly_score must be between 0 and 1")

        if anomaly_prediction not in (0, 1):
            raise ValueError("anomaly_prediction must be 0 or 1")

        expected_prediction = int(anomaly_score >= THRESHOLD)

        if anomaly_prediction != expected_prediction:
            raise ValueError(
                "Prediction does not match the model threshold"
            )

        result = "Anomaly" if anomaly_prediction == 1 else "Normal"

        return {
            "statusCode": 200,
            "body": json.dumps({
                "building_id": building_id,
                "anomaly_score": anomaly_score,
                "anomaly_prediction": anomaly_prediction,
                "result": result,
                "alert_required": anomaly_prediction == 1
            })
        }

    except (KeyError, ValueError, TypeError, json.JSONDecodeError) as error:
        return {
            "statusCode": 400,
            "body": json.dumps({
                "error": str(error)
            })
        }
