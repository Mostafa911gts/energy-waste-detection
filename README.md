# WattWise – Energy Anomaly Detection System

## Project Overview

WattWise is a Machine Learning-based Energy Anomaly Detection System designed to identify unusual energy consumption patterns in buildings.

The system analyzes energy readings and building-related features to classify consumption as **Normal** or **Anomaly**. When an anomaly is detected, an automated email alert is sent to notify the recipients.

## Problem Statement

Unusual energy consumption can indicate potential issues or inefficient energy usage in buildings.

WattWise aims to detect these unusual patterns automatically using Machine Learning and provide timely alerts when anomalies occur.

## System Architecture

The project uses AWS services to deploy and operate the prediction system.

**Workflow:**

1. The user sends building features through the FastAPI endpoint.
2. FastAPI sends the input data to the Amazon SageMaker Endpoint.
3. SageMaker runs the trained Machine Learning pipeline and returns the anomaly score and prediction.
4. FastAPI sends the prediction result to API Gateway.
5. AWS Lambda determines whether an alert is required.
6. If an anomaly is detected, FastAPI sends an email notification using Gmail SMTP.

## Technologies Used

- Python
- FastAPI
- Docker
- Amazon ECS (Fargate)
- Amazon ECR
- Amazon SageMaker
- Amazon S3
- Amazon API Gateway
- AWS Lambda
- AWS IAM
- Terraform
- Gmail SMTP

## Machine Learning

The system uses a trained LightGBM-based anomaly detection pipeline.

The model returns:

- **Anomaly Score:** The estimated anomaly probability.
- **Anomaly Prediction:** 0 for Normal and 1 for Anomaly.
- **Threshold:** The configured decision threshold used to classify predictions.

**Note:** The trained model artifact (`lgbm_anomaly_model.pkl`) is managed separately and is not included in this repository.

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/` | Check API availability |
| POST | `/predict` | Predict whether a reading is anomalous |

Interactive API documentation is available through Swagger UI at `/docs`.

## Email Alert System

WattWise sends automated email notifications when an anomaly is detected.

- Normal prediction: No email is sent.
- Anomaly prediction: An alert email is sent automatically.

Email credentials are configured using environment variables and AWS Secrets Manager.

## Project Structure

```text
WattWise/
│
├── API/
│   ├── app_ecs.py
│   ├── Dockerfile.ecs
│   ├── requirements_ecs.txt
│   └── .gitignore
│
├── Model/
│   └── inference.py
│
├── Terraform/
│   ├── main.tf
│   ├── provider.tf
│   ├── outputs.tf
│   ├── api_gateway.tf
│   ├── variables.tf
│   ├── lambda_function.py
│   └── terraform.tfvars.example
│
├── Screenshots/
│   ├── normal_test.png
│   ├── anomaly_test.png
│   └── email_alert.jpeg
│
├── .gitignore
└── README.md
```

## Testing Results

The system was tested using two scenarios:

### 1. Normal Case

- Building ID: 18
- Prediction: Normal
- Anomaly Prediction: 0
- Alert Required: False
- Email Sent: No

### 2. Anomaly Case

- Building ID: 110
- Prediction: Anomaly
- Anomaly Prediction: 1
- Alert Required: True
- Email Sent: Yes

## Screenshots

### Normal Prediction

![Normal Test](Screenshots/normal_test.png)

### Anomaly Prediction

![Anomaly Test](Screenshots/anomaly_test.png)

### Email Alert

![Email Alert](Screenshots/email_alert.jpeg)

## Security Notes

- AWS credentials and Gmail App Passwords are not stored in the source code.
- Sensitive configuration is provided through environment variables and AWS Secrets Manager.
- The actual `terraform.tfvars` file, Terraform state files, and private keys should not be committed to GitHub.
- Use `terraform.tfvars.example` as a template for local configuration.

## Project Goal

WattWise demonstrates how Machine Learning models can be deployed and integrated with cloud services to build an automated energy anomaly detection and alerting system.
