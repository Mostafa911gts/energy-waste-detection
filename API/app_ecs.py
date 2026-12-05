import os
import json
import smtplib
from email.message import EmailMessage

import boto3
import requests

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from requests_aws4auth import AWS4Auth


app = FastAPI(title="WattWise Inference API")

AWS_REGION = "us-east-1"

SAGEMAKER_ENDPOINT_NAME = os.getenv(
    "SAGEMAKER_ENDPOINT_NAME",
    "wattwise-energy-endpoint"
)

API_GATEWAY_URL = os.getenv("API_GATEWAY_URL")

GMAIL_ADDRESS = os.getenv("GMAIL_ADDRESS")
GMAIL_APP_PASSWORD = os.getenv("GMAIL_APP_PASSWORD")


class PredictionInput(BaseModel):
    features: dict


def invoke_sagemaker(features):
    runtime = boto3.client(
        "sagemaker-runtime",
        region_name=AWS_REGION
    )

    response = runtime.invoke_endpoint(
        EndpointName=SAGEMAKER_ENDPOINT_NAME,
        ContentType="application/json",
        Body=json.dumps([features])
    )

    result = json.loads(response["Body"].read())

    anomaly_score = float(result["anomaly_score"][0])
    anomaly_prediction = int(result["prediction"][0])

    return anomaly_score, anomaly_prediction


def send_to_lambda(payload):
    if not API_GATEWAY_URL:
        raise Exception("API_GATEWAY_URL is not configured")

    session = boto3.Session()
    credentials = session.get_credentials()

    if credentials is None:
        raise Exception("AWS credentials not found")

    frozen_credentials = credentials.get_frozen_credentials()

    auth = AWS4Auth(
        frozen_credentials.access_key,
        frozen_credentials.secret_key,
        AWS_REGION,
        "execute-api",
        session_token=frozen_credentials.token
    )

    response = requests.post(
        API_GATEWAY_URL,
        json=payload,
        auth=auth,
        timeout=30
    )

    if not response.ok:
        raise Exception(
            f"API Gateway error {response.status_code}: {response.text}"
        )

    return response.json()


def send_gmail_alert(building_id, anomaly_score):
    if not GMAIL_ADDRESS or not GMAIL_APP_PASSWORD:
        raise Exception("Gmail credentials are not configured")

    recipients = [
    email.strip()
    for email in os.getenv("ALERT_RECIPIENTS", "").split(",")
    if email.strip()
    ]
    if not recipients:
        raise Exception("Alert recipients are not configured")

    message = EmailMessage()

    message["Subject"] = (
        f"WattWise Alert: Anomaly detected in Building {building_id}"
    )

    message["From"] = GMAIL_ADDRESS
    message["To"] = ", ".join(recipients)

    message.set_content(
        f"""
WattWise Energy Anomaly Alert

An unusual energy reading has been detected.

Building ID: {building_id}
Anomaly Score: {anomaly_score:.6f}

Please review this building's energy consumption.
"""
    )

    with smtplib.SMTP_SSL("smtp.gmail.com", 465, timeout=20) as server:
        server.login(GMAIL_ADDRESS, GMAIL_APP_PASSWORD)
        server.send_message(message)


@app.get("/")
def home():
    return {"message": "WattWise API is running!"}


@app.post("/predict")
def predict(data: PredictionInput):
    try:
        anomaly_score, prediction = invoke_sagemaker(
            data.features
        )

        payload = {
            "building_id": data.features.get("building_id"),
            "anomaly_score": anomaly_score,
            "anomaly_prediction": prediction
        }

        lambda_result = send_to_lambda(payload)

        alert_sent = False
        alert_error = None

        if lambda_result.get("alert_required") is True:
            try:
                send_gmail_alert(
                    data.features.get("building_id"),
                    anomaly_score
                )
                alert_sent = True

            except Exception as email_error:
                alert_error = str(email_error)
                print(f"Gmail alert failed: {alert_error}")

        return {
            "anomaly_score": anomaly_score,
            "anomaly_prediction": prediction,
            "result": "Anomaly" if prediction == 1 else "Normal",
            "lambda_response": lambda_result,
            "alert_sent": alert_sent,
            "alert_error": alert_error
        }

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=str(error)
        )
