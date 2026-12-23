import os
import boto3
import psycopg2
from psycopg2.extras import RealDictCursor
from flask import Flask, jsonify, request

app = Flask(__name__)

def query(work):
    conn = psycopg2.connect(host=os.environ["DB_HOST"], dbname="cloudcart",
                            user="postgres", password=os.environ["DB_PASSWORD"])
    try:
        with conn, conn.cursor(cursor_factory=RealDictCursor) as cur:
            return work(cur)
    finally:
        conn.close()

def send_email(to, order_id, total):
    sender = os.getenv("SENDER_EMAIL")
    if not sender:
        return
    try:
        boto3.client("ses", region_name=os.getenv("AWS_REGION", "us-east-1")).send_email(
            Source=sender,
            Destination={"ToAddresses": [to]},
            Message={"Subject": {"Data": f"CloudCart order #{order_id}"},
                     "Body": {"Text": {"Data": f"Order placed. Total: Rs {total}"}}})
    except Exception:
        app.logger.exception("email failed")

@app.get("/health")
def health():
    return {"status": "ok"}

@app.get("/api/products")
def products():
    def work(cur):
        cur.execute("SELECT * FROM products ORDER BY id")
        return cur.fetchall()
    return jsonify(query(work))

@app.get("/api/orders")
def orders():
    def work(cur):
        cur.execute("SELECT id, total, status, created_at FROM orders ORDER BY id DESC")
        return cur.fetchall()
    return jsonify(query(work))

@app.post("/api/orders")
def place_order():
    data = request.get_json(silent=True) or {}
    email, pid, qty = data.get("email"), data.get("product_id"), data.get("quantity")
    if not email or not isinstance(pid, int) or not isinstance(qty, int) or qty < 1:
        return {"error": "email, product_id and quantity are required"}, 400
    def work(cur):
        cur.execute("UPDATE products SET stock = stock - %s "
                    "WHERE id = %s AND stock >= %s RETURNING price", (qty, pid, qty))
        item = cur.fetchone()
        if not item:
            return None
        total = item["price"] * qty
        cur.execute("INSERT INTO orders (customer_email, total) VALUES (%s, %s) RETURNING id",
                    (email, total))
        oid = cur.fetchone()["id"]
        cur.execute("INSERT INTO order_items (order_id, product_id, quantity, price) "
                    "VALUES (%s, %s, %s, %s)", (oid, pid, qty, item["price"]))
        return oid, total
    result = query(work)
    if result is None:
        return {"error": "product not found or out of stock"}, 409
    send_email(email, *result)
    return {"order_id": result[0]}, 201
