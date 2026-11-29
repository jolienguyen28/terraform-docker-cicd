FROM python:3.12-slim

WORKDIR /app

# Install application dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source code
COPY app.py .

# Document the internal application port
EXPOSE 5000

# Start the Flask application
CMD ["python", "app.py"]