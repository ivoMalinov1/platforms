from fastapi import FastAPI
from prometheus_fastapi_instrumentator import Instrumentator

app = FastAPI(title="platform-demo")
Instrumentator().instrument(app).expose(app)  # /metrics


@app.get("/")
def root():
    return {"message": "Hello from the local platform"}


@app.get("/health")
def health():
    return {"status": "ok"}
