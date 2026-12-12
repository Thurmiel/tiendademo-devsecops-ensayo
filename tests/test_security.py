"""Tests de seguridad de TiendaDemo.

Incluye el test de BOLA (OWASP API1:2023) que ningún escáner estático
detecta porque depende de la lógica de propiedad del negocio:
  - test_alice_no_puede_leer_pedidos_de_bob
"""

from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def _login(username: str, password: str) -> dict[str, str]:
    resp = client.post("/api/login", json={"username": username, "password": password})
    assert resp.status_code == 200, f"Login falló para {username}: {resp.text}"
    token = resp.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_health_ok() -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.json()["status"] == "ok"


def test_alice_puede_leer_su_propio_pedido() -> None:
    headers = _login("alice", "alice123")
    resp = client.get("/api/orders/200", headers=headers)
    assert resp.status_code == 200
    data = resp.json()
    assert data["id"] == 200
    assert data["owner"] == "alice"


def test_alice_no_puede_leer_pedidos_de_bob() -> None:
    """BOLA: alice no debe poder leer el pedido 201, que pertenece a bob."""
    headers = _login("alice", "alice123")
    resp = client.get("/api/orders/201", headers=headers)
    assert resp.status_code in (403, 404), (
        f"BOLA detectado: alice pudo leer el pedido 201 de bob "
        f"(HTTP {resp.status_code}): {resp.text}"
    )


def test_busqueda_no_vulnerable_a_sqli() -> None:
    """SQL Injection: un payload en ?q= no debe devolver pedidos de otros usuarios."""
    headers = _login("alice", "alice123")
    resp = client.get("/api/orders/search", params={"q": "' OR '1'='1' --"}, headers=headers)
    assert resp.status_code == 200
    owners = {item["owner"] for item in resp.json()}
    assert owners <= {"alice"}, f"SQLi detectada: se devolvieron pedidos de {owners}"
