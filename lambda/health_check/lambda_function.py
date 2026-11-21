import json
import os
import urllib.request
import urllib.error


def lambda_handler(event, context):
    # Read the backend URL from a Lambda environment variable.
    backend_url = os.environ.get("BACKEND_URL")

    if not backend_url:
        return {
            "statusCode": 500,
            "body": json.dumps({
                "status": "error",
                "message": "BACKEND_URL is not configured"
            })
        }

    try:
        # Send an HTTP GET request to the backend.
        with urllib.request.urlopen(backend_url, timeout=5) as response:
            status_code = response.status
        if not 200 <= status_code < 300:
            return {
                "statusCode": 503,
                "body": json.dumps({
                    "status": "unhealthy",
                    "backend_status_code": status_code
                })
            }

        return {
            "statusCode": 200,
            "body": json.dumps({
                "status": "healthy",
                "backend_status_code": status_code
            })
        }

    except (urllib.error.URLError, TimeoutError) as error:
        return {
            "statusCode": 503,
            "body": json.dumps({
                "status": "unhealthy",
                "error": str(error)
            })
        }