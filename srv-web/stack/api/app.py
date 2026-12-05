import os
import psycopg2
from flask import Flask, jsonify

app = Flask(__name__)

def get_conn():
    return psycopg2.connect(
        host=os.environ["DB_HOST"],
        dbname=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        connect_timeout=3,
    )

@app.get("/health")
def health():
    return jsonify(status="ok")

@app.get("/api/cours")
def cours():
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT id, titre, niveau FROM cours ORDER BY id")
            rows = [{"id": r[0], "titre": r[1], "niveau": r[2]} for r in cur.fetchall()]
    finally:
        conn.close()
    return jsonify(rows)
