import os
import json
import pickle
import joblib
import pandas as pd


def model_fn(model_dir):
    model_path = os.path.join(model_dir, "lgbm_anomaly_model.pkl")
    return joblib.load(model_path)


def input_fn(request_body, content_type):
    if content_type == "application/json":
        data = json.loads(request_body)
        return pd.DataFrame(data)

    raise ValueError("Unsupported content type: " + content_type)


def predict_fn(input_data, model_data):
    pipeline = model_data["pipeline"]
    threshold = model_data["threshold"]

    scores = pipeline.predict_proba(input_data)[:, 1]
    predictions = (scores >= threshold).astype(int)

    return {
        "anomaly_score": scores.tolist(),
        "prediction": predictions.tolist()
    }


def output_fn(prediction, accept):
    return json.dumps(prediction), "application/json"
