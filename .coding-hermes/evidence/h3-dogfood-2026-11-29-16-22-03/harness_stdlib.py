#!/usr/bin/env python3
"""Independent H3 harness written from docs/integration.md ONLY (no SDK, stdlib only).

Built for dogfood run 20 (tick h3-dogfood-2026-11-29-16-22-03) to test the
"any language works" promise of the H3 protocol.

Modes:
  --naive   implement §2-§4 literally (the guide's minimal text example)
  default   the same handler plus the conventions spelled out in §5.1
"""

import argparse
import json
import re
import threading
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOCK = threading.Lock()
SESSIONS = {}
STARTED = time.time()
NAIVE = False

SESSION_RE = re.compile(r"^/v1/sessions/([^/]+)$")


def iso_now():
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())


def decision_text(content, finished=True, history=None):
    d = {
        "decision": "text",
        "decision_id": str(uuid.uuid4()),
        "text": {"content": content, "finished": finished},
    }
    if history is not None and not NAIVE:
        d["history"] = history
    return d


def get_session(sid):
    with LOCK:
        s = SESSIONS.get(sid)
        if s is None:
            SESSIONS[sid] = {
                "session_id": sid,
                "started_at": iso_now(),
                "last_active": iso_now(),
                "turn_count": 0,
                "status": "active",
                "current_decision": None,
            }
            s = SESSIONS[sid]
        s["last_active"] = iso_now()
        return s


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):  # keep stdout clean
        pass

    def _send(self, code, payload):
        body = json.dumps(payload).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(n) if n else b"{}"
        try:
            return json.loads(raw or b"{}")
        except Exception:
            return None

    def do_GET(self):
        if self.path == "/v1/health":
            with LOCK:
                active = sum(1 for s in SESSIONS.values() if s["status"] == "active")
            return self._send(
                200,
                {
                    "status": "ok",
                    "version": "1.0.0",
                    "transport": "rest",
                    "protocol_version": "1.0",
                    "uptime_seconds": int(time.time() - STARTED),
                    "active_sessions": active,
                    "capabilities": ["text"],
                },
            )
        m = SESSION_RE.match(self.path)
        if m:
            sid = m.group(1)
            with LOCK:
                s = SESSIONS.get(sid)
            if s is None:
                return self._send(
                    404,
                    {
                        "error": {
                            "code": "SESSION_NOT_FOUND",
                            "message": "session not found: " + sid,
                        }
                    },
                )
            return self._send(200, dict(s))
        return self._send(404, {"error": {"code": "NOT_FOUND", "message": self.path}})

    def do_DELETE(self):
        m = SESSION_RE.match(self.path)
        if m:
            sid = m.group(1)
            with LOCK:
                existed = SESSIONS.pop(sid, None) is not None
            if not existed and NAIVE:
                return self._send(
                    404,
                    {
                        "error": {
                            "code": "SESSION_NOT_FOUND",
                            "message": "session not found: " + sid,
                        }
                    },
                )
            return self._send(200, {"terminated": True, "session_id": sid})
        return self._send(404, {"error": {"code": "NOT_FOUND", "message": self.path}})

    def do_POST(self):
        req = self._body()
        if req is None:
            return self._send(
                400, {"error": {"code": "BAD_REQUEST", "message": "invalid json"}}
            )

        if self.path == "/v1/process":
            sid = req.get("session_id") or ""
            msg = (req.get("message") or {}).get("content") or ""
            ctx = req.get("context") or {}
            history = ctx.get("history") or []
            if not sid:
                return self._send(
                    400,
                    {
                        "error": {
                            "code": "BAD_REQUEST",
                            "message": "session_id required",
                        }
                    },
                )
            s = get_session(sid)
            s["turn_count"] += 1
            # A naive implementation answers text and is done; §5.1 says the
            # battery's "do not finish" prompt needs finished=false.
            if not NAIVE and (
                "do not finish" in msg.lower() or "start a thought" in msg.lower()
            ):
                d = decision_text(
                    "Thinking about: " + msg, finished=False, history=history
                )
            else:
                d = decision_text("Echo: " + msg, finished=True, history=history)
            s["current_decision"] = d["decision_id"]
            s["status"] = "waiting" if d["text"]["finished"] is False else "active"
            return self._send(200, d)

        if self.path == "/v1/result":
            sid = req.get("session_id") or ""
            did = req.get("decision_id") or ""
            with LOCK:
                s = SESSIONS.get(sid)
            if s is None:
                return self._send(
                    404,
                    {
                        "error": {
                            "code": "SESSION_NOT_FOUND",
                            "message": "session not found: " + sid,
                        }
                    },
                )
            s["turn_count"] += 1
            s["last_active"] = iso_now()
            return self._send(
                200, decision_text("Result received: " + did, finished=True)
            )

        if self.path == "/v1/cancel":
            sid = req.get("session_id") or ""
            with LOCK:
                s = SESSIONS.get(sid)
            if s is None:
                return self._send(
                    404,
                    {
                        "error": {
                            "code": "SESSION_NOT_FOUND",
                            "message": "session not found: " + sid,
                        }
                    },
                )
            s["status"] = "cancelled"
            return self._send(200, {"cancelled": True, "session_id": sid})

        return self._send(404, {"error": {"code": "NOT_FOUND", "message": self.path}})


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=9292)
    ap.add_argument("--naive", action="store_true")
    a = ap.parse_args()
    NAIVE = a.naive
    print("h3 stdlib harness listening on :%d naive=%s" % (a.port, NAIVE), flush=True)
    ThreadingHTTPServer(("0.0.0.0", a.port), Handler).serve_forever()
