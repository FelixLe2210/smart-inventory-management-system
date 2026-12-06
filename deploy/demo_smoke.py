"""Check a running demo through Nginx without printing credentials or tokens.

The default check reads data and computes forecasts. --exercise-reorder also
refreshes recommendations for SI-MOUSE/SI-WH1; it never accepts a PO or adjusts stock.
Run inside the AI container so the websocket client is already installed.
"""
import argparse
import json
import math
import os
import re
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.parse import urlsplit, urlunsplit, urlencode
from urllib.request import Request, urlopen


class ProbeFailure(RuntimeError):
    pass


def require(condition, message):
    if not condition:
        raise ProbeFailure(message)


def validate_forecast(data, horizon):
    require(isinstance(data, dict), "Forecast payload is missing")
    require(data.get("horizonDays") == horizon, "Forecast horizon mismatch")
    predictions = data.get("predictions")
    require(isinstance(predictions, list) and len(predictions) == horizon,
            "Forecast must contain one prediction for every requested day")
    for row in predictions:
        value = row.get("predictedDemand") if isinstance(row, dict) else None
        require(isinstance(value, (int, float)) and not isinstance(value, bool)
                and math.isfinite(value) and value >= 0,
                "Forecast contains a missing, negative or non-finite demand value")


class DemoClient:
    def __init__(self, base, origin, timeout=100):
        parsed = urlsplit(base)
        require(parsed.scheme in ("http", "https") and bool(parsed.netloc)
                and not parsed.username and not parsed.password,
                "DEMO_BASE_URL must be an HTTP(S) origin without credentials")
        self.base = base.rstrip("/")
        self.origin = origin
        self.timeout = timeout
        self.token = None

    def request(self, path, body=None, raw=False):
        headers = {"Accept": "application/json", "Origin": self.origin}
        if self.token:
            headers["Authorization"] = "Bearer " + self.token
        payload = None
        if body is not None:
            payload = json.dumps(body).encode()
            headers["Content-Type"] = "application/json"
        try:
            with urlopen(Request(self.base + path, data=payload, headers=headers),
                         timeout=self.timeout) as response:
                require(response.status == 200, "Unexpected status for " + path)
                data = response.read()
        except HTTPError as error:
            raise ProbeFailure(f"HTTP {error.code} for {path}") from None
        except (URLError, TimeoutError, OSError):
            raise ProbeFailure("Connection failed for " + path) from None
        if raw:
            return data.decode("utf8", errors="replace")
        try:
            envelope = json.loads(data)
        except (ValueError, UnicodeError):
            raise ProbeFailure("Expected JSON, received another response for " + path) from None
        require(isinstance(envelope, dict) and envelope.get("success") is True
                and "data" in envelope, "API did not report success for " + path)
        return envelope["data"]

    def websocket(self):
        # Keep the query token out of error messages, even if the client includes it.
        from websockets.sync.client import connect
        parsed = urlsplit(self.base)
        address = urlunsplit(("wss" if parsed.scheme == "https" else "ws",
                              parsed.netloc, "/ws/inventory",
                              urlencode({"token": self.token}), ""))
        try:
            with connect(address, origin=self.origin, open_timeout=15,
                         close_timeout=3) as websocket:
                require(json.loads(websocket.recv(timeout=15)).get("type") == "CONNECTED",
                        "WebSocket did not send CONNECTED")
                websocket.send("ping")
                deadline = time.monotonic() + 15
                while time.monotonic() < deadline:
                    message = json.loads(websocket.recv(timeout=max(0.1, deadline-time.monotonic())))
                    if message.get("type") == "PONG":
                        return
                raise ProbeFailure("WebSocket did not send PONG")
        except ProbeFailure:
            raise
        except Exception:
            raise ProbeFailure("WebSocket handshake or heartbeat failed") from None


def run(exercise_reorder=False):
    base = os.environ.get("DEMO_BASE_URL", "http://frontend")
    origin = os.environ.get("DEMO_ORIGIN", "")
    password = os.environ.get("DEMO_ADMIN_PASSWORD", "")
    require(bool(origin) and bool(password), "Missing demo origin or private demo password")
    client = DemoClient(base, origin)
    checks = []

    def passed(label):
        checks.append(label)
        print("PASS " + label, flush=True)

    html = client.request("/", raw=True)
    script = re.search(r'<script[^>]+src="(/assets/[^\"]+\.js)"', html)
    require(script is not None, "Frontend entry script is missing")
    asset = client.request(script.group(1), raw=True)
    require(bool(asset.strip()) and not asset.lstrip().lower().startswith("<!doctype"),
            "Frontend entry script returned HTML")
    require('id="root"' in client.request("/inventories", raw=True), "SPA deep link failed")
    passed("Frontend bundle and SPA deep link")

    require(client.request("/api/health").get("status") == "UP", "Backend is not UP")
    providers = client.request("/api/auth/providers")
    require(providers.get("registrationEnabled") is False and providers.get("phoneEnabled") is False,
            "Public demo registration/phone configuration is not disabled")
    passed("Backend health and public-demo auth configuration")

    login = client.request("/api/auth/login", {"usernameOrEmail": "admin", "password": password})
    client.token = login.get("accessToken")
    require(bool(client.token) and "ADMIN" in login.get("roles", []), "Private admin login failed")
    inventories = client.request("/api/inventories")
    require(isinstance(inventories, list), "Inventory response must be a list")
    sample = next((i for i in inventories if i.get("productSku") == "SI-MOUSE"
                   and i.get("warehouseCode") == "SI-WH1"), None)
    require(sample is not None, "Expected seeded SI-MOUSE/SI-WH1 inventory is missing")
    passed("Private login, SQL Server access and seeded inventory")

    info = client.request("/api/forecast/models")
    require(info.get("isLoaded", info.get("loaded")) is True, "AI model is not loaded")
    passed("Backend-to-AI model connection")
    for horizon in (7, 14, 30):
        data = client.request("/api/forecast/demand", {
            "productId": sample["productId"], "warehouseId": sample["warehouseId"],
            "horizonDays": horizon, "includeConfidenceIntervals": True,
        })
        validate_forecast(data, horizon)
        passed(f"Demand forecast {horizon} days")

    client.websocket()
    passed("Authenticated WebSocket CONNECTED and PONG through Nginx")

    if exercise_reorder:
        result = client.request("/api/reorder/recommendations/generate", {
            "productId": sample["productId"], "warehouseId": sample["warehouseId"],
        })
        require(isinstance(result, list) and bool(result), "Reorder returned no demo recommendation")
        require(all(r.get("productId") == sample["productId"] and
                    r.get("warehouseId") == sample["warehouseId"] for r in result),
                "Reorder returned recommendations outside the selected demo inventory")
        passed("AI reorder recommendation; no PO accepted and no stock adjusted")

    print(json.dumps({"result": "PASS", "checks": len(checks),
                      "reorder_exercised": exercise_reorder}), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--exercise-reorder", action="store_true")
    args = parser.parse_args()
    try:
        run(args.exercise_reorder)
    except ProbeFailure as error:
        print("FAIL " + str(error), file=sys.stderr)
        sys.exit(1)
