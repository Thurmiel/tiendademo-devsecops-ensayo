"""TiendaDemo API — Versión CORREGIDA (solución aplicada en Demo 2).

Correcciones:
  1. BOLA corregido en GET /api/orders/{order_id}: filtra por id Y owner.
  2. SQL Injection corregida en GET /api/orders/search: consulta parametrizada.
  3. Contraseñas hasheadas con PBKDF2-HMAC-SHA256 + sal por usuario.
  4. Cabeceras HTTP de seguridad añadidas en middleware.
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import sqlite3
from typing import Any

from fastapi import Depends, FastAPI, Header, HTTPException, Query, Request, Response
from pydantic import BaseModel

from app.config import APP_NAME, APP_VERSION, JWT_SECRET

app = FastAPI(title=APP_NAME, version=APP_VERSION)


@app.middleware("http")
async def add_security_headers(request: Request, call_next: Any) -> Response:
    response: Response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Cache-Control"] = "no-store"
    response.headers["Content-Security-Policy"] = "default-src 'none'"
    response.headers["Referrer-Policy"] = "no-referrer"
    return response


def _hash_password(password: str, salt: str) -> str:
    dk = hashlib.pbkdf2_hmac(
        "sha256",
        password.encode("utf-8"),
        salt.encode("utf-8"),
        100_000,
    )
    return dk.hex()


def _init_db() -> sqlite3.Connection:
    conn = sqlite3.connect(":memory:", check_same_thread=False)
    conn.row_factory = sqlite3.Row
    cur = conn.cursor()
    cur.execute(
        """
        CREATE TABLE users (
            username TEXT PRIMARY KEY,
            salt TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            role TEXT NOT NULL
        )
        """
    )
    cur.execute(
        """
        CREATE TABLE orders (
            id INTEGER PRIMARY KEY,
            owner TEXT NOT NULL,
            producto TEXT NOT NULL,
            numero_loteria TEXT NOT NULL,
            importe_eur REAL NOT NULL,
            estado TEXT NOT NULL
        )
        """
    )
    users = [
        ("alice", "salt-alice-demo", _hash_password("alice123", "salt-alice-demo"), "user"),
        ("bob", "salt-bob-demo", _hash_password("bob123", "salt-bob-demo"), "user"),
        ("admin", "salt-admin-demo", _hash_password("admin123", "salt-admin-demo"), "admin"),
    ]
    cur.executemany("INSERT INTO users VALUES (?, ?, ?, ?)", users)

    orders = [
        (199, "admin", "Décimo Peña Fondo Común", "04199", 10.0, "pagado"),
        (200, "alice", "Participación Lotería Navidad", "12345", 20.0, "pagado"),
        (201, "bob", "Participación Extra Navidad", "77777", 60.0, "pagado"),
        (202, "alice", "Participación El Niño", "54321", 15.0, "pagado"),
        (203, "bob", "Participación El Niño", "88888", 25.0, "pendiente"),
        (204, "admin", "Décimo Completo Dirección", "00001", 50.0, "pagado"),
        (205, "bob", "Participación Extra Reyes", "99999", 30.0, "pagado"),
    ]
    cur.executemany("INSERT INTO orders VALUES (?, ?, ?, ?, ?, ?)", orders)
    conn.commit()
    return conn


DB = _init_db()


class LoginRequest(BaseModel):
    username: str
    password: str


def _create_token(username: str) -> str:
    payload = base64.urlsafe_b64encode(
        json.dumps({"sub": username}).encode("utf-8")
    ).decode("ascii")
    sig = hmac.new(
        JWT_SECRET.encode("utf-8"), payload.encode("utf-8"), hashlib.sha256
    ).hexdigest()
    return f"{payload}.{sig}"


def _verify_token(token: str) -> str:
    try:
        payload, sig = token.split(".", 1)
    except ValueError as exc:
        raise HTTPException(status_code=401, detail="Token mal formado") from exc
    expected = hmac.new(
        JWT_SECRET.encode("utf-8"), payload.encode("utf-8"), hashlib.sha256
    ).hexdigest()
    if not hmac.compare_digest(sig, expected):
        raise HTTPException(status_code=401, detail="Firma de token inválida")
    data = json.loads(base64.urlsafe_b64decode(payload.encode("ascii")))
    return str(data["sub"])


def get_current_user(authorization: str | None = Header(default=None)) -> str:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Falta cabecera Authorization Bearer")
    return _verify_token(authorization.removeprefix("Bearer ").strip())


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "app": APP_NAME, "version": APP_VERSION}


@app.post("/api/login")
def login(body: LoginRequest) -> dict[str, str]:
    cur = DB.cursor()
    row = cur.execute(
        "SELECT username, salt, password_hash FROM users WHERE username = ?",
        (body.username,),
    ).fetchone()
    if row is None:
        raise HTTPException(status_code=401, detail="Credenciales incorrectas")
    candidate = _hash_password(body.password, row["salt"])
    if not hmac.compare_digest(row["password_hash"], candidate):
        raise HTTPException(status_code=401, detail="Credenciales incorrectas")
    return {
        "access_token": _create_token(row["username"]),
        "token_type": "bearer",
        "username": row["username"],
    }


@app.get("/api/orders")
def list_orders(current_user: str = Depends(get_current_user)) -> list[dict[str, Any]]:
    cur = DB.cursor()
    rows = cur.execute(
        "SELECT id, owner, producto, numero_loteria, importe_eur, estado "
        "FROM orders WHERE owner = ? ORDER BY id",
        (current_user,),
    ).fetchall()
    return [dict(r) for r in rows]


@app.get("/api/orders/search")
def search_orders(
    q: str = Query(..., min_length=1, max_length=80),
    current_user: str = Depends(get_current_user),
) -> list[dict[str, Any]]:
    cur = DB.cursor()
    rows = cur.execute(
        "SELECT id, owner, producto, numero_loteria, importe_eur, estado "
        "FROM orders WHERE owner = ? AND producto LIKE ?",
        (current_user, f"%{q}%"),
    ).fetchall()
    return [dict(r) for r in rows]


@app.get("/api/orders/{order_id}")
def get_order(
    order_id: int,
    current_user: str = Depends(get_current_user),
) -> dict[str, Any]:
    """Devuelve una participación solo si pertenece al usuario autenticado."""
    cur = DB.cursor()
    row = cur.execute(
        "SELECT id, owner, producto, numero_loteria, importe_eur, estado "
        "FROM orders WHERE id = ? AND owner = ?",
        (order_id, current_user),
    ).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Pedido no encontrado")
    return dict(row)
