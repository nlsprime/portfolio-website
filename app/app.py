"""Portfolio site: serves the web pages plus health and metrics endpoints."""
import os
import time
 
from flask import Flask, Response, g, jsonify, request, send_from_directory
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
 
PUBLIC_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "public")
 
# Serve everything in public/ at the site root (e.g. /css/style.css)
app = Flask(__name__, static_folder=PUBLIC_DIR, static_url_path="")
 
# ---- Prometheus metrics ---------------------------------------------------
# prometheus_client also exports Python process metrics (CPU, memory) by default.
HTTP_REQUESTS = Counter(
    "http_requests_total",
    "Total HTTP requests",
    ["method", "route", "status"],
)
HTTP_DURATION = Histogram(
    "http_request_duration_seconds",
    "HTTP request duration in seconds",
    ["method", "route", "status"],
    buckets=[0.005, 0.01, 0.05, 0.1, 0.5, 1, 2],
)
 
 
@app.before_request
def start_timer():
    g.start_time = time.perf_counter()
 
 
@app.after_request
def record_metrics(response):
    # Use the route pattern (not the raw path) so unknown URLs don't create
    # thousands of separate metric series.
    if request.url_rule is not None:
        route = request.url_rule.rule
    else:
        route = "unmatched"
    labels = {"method": request.method, "route": route, "status": str(response.status_code)}
    HTTP_REQUESTS.labels(**labels).inc()
    HTTP_DURATION.labels(**labels).observe(time.perf_counter() - g.get("start_time", time.perf_counter()))
    return response
 
 
# ---- Health and metrics endpoints -----------------------------------------
@app.get("/healthz")
def healthz():
    """Kubernetes liveness/readiness probes call this."""
    return jsonify(status="ok", version=os.environ.get("APP_VERSION", "dev"))
 
 
@app.get("/metrics")
def metrics():
    """Prometheus scrapes this."""
    return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)
 
 
# ---- Site -----------------------------------------------------------------
@app.get("/")
def index():
    return send_from_directory(PUBLIC_DIR, "index.html")
 
 
@app.errorhandler(404)
def not_found(error):
    return send_from_directory(PUBLIC_DIR, "404.html"), 404
 
 
if __name__ == "__main__":
    # Local development only. In the container, Gunicorn runs the app.
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", "3000")), debug=True)
