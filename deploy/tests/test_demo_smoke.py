import importlib.util
from pathlib import Path
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("demo_smoke", Path(__file__).parents[1]/"demo_smoke.py")
smoke = importlib.util.module_from_spec(spec)
spec.loader.exec_module(smoke)


class ForecastProbeTests(unittest.TestCase):
    def response(self, horizon=7):
        return {"horizonDays": horizon, "predictions": [{"predictedDemand": 1.0} for _ in range(horizon)]}

    def test_accepts_complete_nonnegative_forecast(self):
        smoke.validate_forecast(self.response(), 7)

    def test_rejects_short_forecast_even_when_api_reported_success(self):
        data = self.response(); data["predictions"].pop()
        with self.assertRaises(smoke.ProbeFailure):
            smoke.validate_forecast(data, 7)

    def test_rejects_wrong_horizon_and_invalid_values(self):
        with self.assertRaises(smoke.ProbeFailure):
            smoke.validate_forecast(self.response(), 30)
        for invalid in [None, -1, float("nan"), float("inf"), True]:
            data = self.response(); data["predictions"][0]["predictedDemand"] = invalid
            with self.subTest(value=invalid), self.assertRaises(smoke.ProbeFailure):
                smoke.validate_forecast(data, 7)

    def test_connection_error_does_not_print_credentials(self):
        from urllib.error import URLError
        client = smoke.DemoClient("http://frontend", "https://demo.example")
        with patch.object(smoke, "urlopen", side_effect=URLError("private-token-example")):
            with self.assertRaises(smoke.ProbeFailure) as caught:
                client.request("/api/auth/login", {"password": "private-password-example"})
        self.assertNotIn("private-", str(caught.exception))

    def test_rejects_embedded_credentials_in_demo_url(self):
        with self.assertRaises(smoke.ProbeFailure):
            smoke.DemoClient("https://admin:private-password@example.test", "https://example.test")


if __name__ == "__main__":
    unittest.main()
