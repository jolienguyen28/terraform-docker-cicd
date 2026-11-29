from flask import Flask, jsonify

app = Flask(__name__)


# Main application endpoint
@app.get("/")
def home():
    return jsonify(
        message="Welcome to the Automated CI/CD Secure Web Application",
        service="Flask Backend",
        proxy="Nginx",
        version="1.1.0",
    )


# Health endpoint for deployment verification
@app.get("/health")
def health():
    return jsonify(
        status="healthy",
        service="flask"
    ), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)