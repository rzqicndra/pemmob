from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy.exc import OperationalError
from app.main import app

client = TestClient(app)


def test_health_ok():
    with patch("app.routers.health.engine.connect") as connect:
        conn = connect.return_value.__enter__.return_value
        conn.execute.return_value.scalar_one.return_value = "8.4.0"
        response = client.get("/health")
        assert str(conn.execute.call_args.args[0]) == "SELECT VERSION()"
    assert response.status_code == 200
    assert response.json()["database"] == "ok"
    assert response.json()["mysql_version"] == "8.4.0"


def test_health_database_down():
    with patch("app.routers.health.engine.connect", side_effect=OperationalError(None, None, Exception("offline"))):
        response = client.get("/health")
    assert response.status_code == 503
    assert response.json()["status"] == "ok"
    assert response.json()["database"] == "error"
    assert response.json()["detail"]


def test_info():
    assert client.get("/info").json()["nama_aplikasi"] == "TabungKu"
