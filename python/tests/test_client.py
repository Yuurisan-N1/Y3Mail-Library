import json
import sys
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from y3mail import Client, UnauthorizedError, RateLimitError

CALLS = []
OTP_POLLS = {"n": 0}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def _send(self, status, payload):
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(body)

    def _handle(self):
        length = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(length) if length else b""
        CALLS.append((self.command, self.path, self.headers.get("X-API-Key"),
                      json.loads(raw) if raw else None))
        if self.headers.get("X-API-Key") != "test-key":
            return self._send(401, {"error": "unauthorized", "message": "bad key"})
        path = self.path.split("?")[0]
        if path == "/api/mailboxes" and self.command == "POST":
            body = json.loads(raw or b"{}")
            if body.get("shaker"):
                addr = body["localPart"] + "+abc123def456@y3yuyuyo.my.id"
            elif body.get("localPart"):
                addr = body["localPart"] + "@y3yuyuyo.my.id"
            else:
                addr = "juniper-fox-r9zxy0@y3yuyuyo.my.id"
            return self._send(201, {"mailbox": {"address": addr}})
        if path == "/api/otp":
            OTP_POLLS["n"] += 1
            if OTP_POLLS["n"] < 2:
                return self._send(200, {"address": "a@y3yuyuyo.my.id", "otp": None, "email": None})
            return self._send(200, {"address": "a@y3yuyuyo.my.id", "otp": "123456", "email": {"id": "1"}})
        if path == "/api/inbox" and self.command == "GET":
            return self._send(200, {"address": "a@y3yuyuyo.my.id", "count": 1, "emails": [{"id": "1"}]})
        if path == "/api/addresses":
            return self._send(200, {"domain": "y3yuyuyo.my.id", "addresses": []})
        if path == "/api/latest":
            return self._send(429, {"error": "rate_limited", "message": "slow down"})
        if self.command == "DELETE":
            return self._send(200, {"deleted": True})
        return self._send(404, {"error": "not_found"})

    do_GET = _handle
    do_POST = _handle
    do_DELETE = _handle


def main():
    server = HTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    base = "http://127.0.0.1:%d" % server.server_address[1]
    c = Client("test-key", base_url=base)
    assert c.create_random()["mailbox"]["address"].endswith("@y3yuyuyo.my.id")
    assert c.create_custom("halo")["mailbox"]["address"] == "halo@y3yuyuyo.my.id"
    assert "+abc123def456@" in c.create_shaker("halo")["mailbox"]["address"]
    assert c.inbox("a@y3yuyuyo.my.id")["count"] == 1
    assert c.wait_for_otp("a@y3yuyuyo.my.id", timeout=5, interval=0.01) == "123456"
    assert c.addresses()["domain"] == "y3yuyuyo.my.id"
    assert c.delete_email("a@y3yuyuyo.my.id", "1")["deleted"]
    assert c.delete_inbox("a@y3yuyuyo.my.id")["deleted"]
    try:
        c.latest("a@y3yuyuyo.my.id")
        raise AssertionError("expected RateLimitError")
    except RateLimitError as e:
        assert e.status == 429
    try:
        Client("wrong", base_url=base).addresses()
        raise AssertionError("expected UnauthorizedError")
    except UnauthorizedError as e:
        assert e.status == 401
    assert all(call[2] in ("test-key", "wrong") for call in CALLS)
    server.shutdown()
    print("python tests ok", len(CALLS), "calls")


if __name__ == "__main__":
    main()
