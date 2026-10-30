import pytest
 
from app import app
 
 
@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as client:
        yield client
 
 
def test_home_page_loads(client):
    res = client.get("/")
    assert res.status_code == 200
    assert b"<html" in res.data
 
 
def test_health_endpoint_returns_ok(client):
    res = client.get("/healthz")
    assert res.status_code == 200
    assert res.get_json()["status"] == "ok"
 
 
def test_metrics_endpoint_exposes_prometheus_metrics(client):
    client.get("/")
    res = client.get("/metrics")
    assert res.status_code == 200
    assert b"http_requests_total" in res.data
 
 
def test_unknown_page_returns_404(client):
    res = client.get("/does-not-exist")
    assert res.status_code == 404
