FROM python:3.11-slim

WORKDIR /app

# Install backend dependencies
COPY backend/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Install ai-engine dependencies
COPY ai-engine/requirements.txt /ai-engine-req.txt
RUN pip install --no-cache-dir -r /ai-engine-req.txt

# Copy backend code
COPY backend/ .

# Copy ai-engine into /ai-engine so it can be imported
COPY ai-engine/ /ai-engine/

EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]
