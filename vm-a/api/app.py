"""Kis REST API a csoportprojekthez (Flask + PostgreSQL)."""
import os
import socket
from datetime import datetime, timezone

import psycopg
from flask import Flask, jsonify, request

app = Flask(__name__)


def conn():
    return psycopg.connect(
        host=os.environ["DB_HOST"],
        dbname=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        connect_timeout=3,
    )


def client_ip():
    return request.headers.get("X-Real-IP", request.remote_addr)


@app.get("/api/health")
def health():
    try:
        with conn() as c:
            c.execute("SELECT 1")
        db = "ok"
    except Exception as exc:  # noqa: BLE001
        db = f"error: {exc.__class__.__name__}"
    return jsonify(status="ok" if db == "ok" else "degraded", db=db), (200 if db == "ok" else 503)


@app.get("/api/info")
def info():
    return jsonify(
        service="itarch-api",
        container=socket.gethostname(),
        client_ip=client_ip(),
        time=datetime.now(timezone.utc).isoformat(timespec="seconds"),
    )


@app.get("/api/notes")
def list_notes():
    with conn() as c:
        rows = c.execute(
            "SELECT id, text, source_ip, created_at FROM notes ORDER BY id"
        ).fetchall()
    return jsonify(
        [
            {"id": r[0], "text": r[1], "source_ip": r[2], "created_at": r[3].isoformat(timespec="seconds")}
            for r in rows
        ]
    )


@app.post("/api/notes")
def add_note():
    data = request.get_json(silent=True) or {}
    text = str(data.get("text", "")).strip()
    if not text or len(text) > 500:
        return jsonify(error="a 'text' mező kötelező (1-500 karakter)"), 400
    with conn() as c:
        row = c.execute(
            "INSERT INTO notes (text, source_ip) VALUES (%s, %s) RETURNING id, created_at",
            (text, client_ip()),
        ).fetchone()
    return jsonify(id=row[0], text=text, source_ip=client_ip(), created_at=row[1].isoformat(timespec="seconds")), 201
