# ---- Stage 1: install dependencies into a virtual environment ----
FROM python:3.12-slim AS deps
WORKDIR /app
RUN python -m venv /venv
COPY requirements.txt .
RUN /venv/bin/pip install --no-cache-dir -r requirements.txt
 
# ---- Stage 2: small runtime image ----
FROM python:3.12-slim
ENV PATH="/venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=3000
 
# Non-root user (UID 1000 matches runAsUser in the Kubernetes deployment)
RUN useradd --uid 1000 --no-create-home --shell /usr/sbin/nologin appuser
 
WORKDIR /app
COPY --from=deps /venv /venv
COPY app.py .
COPY public ./public
 
USER appuser
 
EXPOSE 3000
 
HEALTHCHECK --interval=30s --timeout=3s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:3000/healthz')" || exit 1
 
# Gunicorn is a production web server for Python apps.
# One worker process with several threads keeps the Prometheus metrics in one
# place; to handle more traffic, Kubernetes runs more pods instead.
CMD ["gunicorn", "--bind", "0.0.0.0:3000", "--workers", "1", "--threads", "4", "--worker-tmp-dir", "/dev/shm", "--access-logfile", "-", "app:app"]
