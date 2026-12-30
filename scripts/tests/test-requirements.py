"""Exercise the provider's nested requirements response with a loopback API."""

import json
import re
import subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from threading import Thread

ROOT = Path(__file__).resolve().parents[2]
TESTS = Path("tests/requirements")


def check_feature_names():
    # Terraform 1.3 variable validation cannot reference the local mapping.
    variables = (ROOT / "variables.tf").read_text().split('variable "additional_features" {', 1)[1]
    mapping = (ROOT / "features.tf").read_text().split("feature_name_to_id = {", 1)[1]
    accepted = set(re.findall(r'^\s*"([^"]+)",$', variables.split("\n}", 1)[0], re.MULTILINE))
    mapped = set(re.findall(r'^\s*"([^"]+)"\s*=', mapping.split("\n  }", 1)[0], re.MULTILINE))
    if not accepted or accepted != mapped:
        raise SystemExit(f"Feature validation and mapping disagree: {sorted(accepted ^ mapped)}")


class RequirementsHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        if not self.path.endswith("/aws/requirements"):
            self.send_error(404)
            return

        request = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        response = json.loads((ROOT / TESTS / "response.json").read_text())
        for field in ("scopeKind", "accountId"):
            if request.get(field) != response[field]:
                self.send_error(400, f"Unexpected {field}")
                return

        features = set(request["featureIds"])
        # Base reads either follow latest or request the older test snapshot.
        # The bucket read must always specify the date resolved by the base read.
        version = request.get("policyVersion")
        allowed_versions = {"2026-12-14", response["policyVersion"] if "real-time-data" in features else None}
        if version not in allowed_versions:
            self.send_error(400, "Unexpected policyVersion")
            return
        if version is not None:
            response["policyVersion"] = version

        if "real-time-data" in features:
            if request.get("featureInputs", {}).get("realTimeData") != {
                "bucketName": "example-bucket",
                "bucketRegion": "us-east-1",
            }:
                self.send_error(400, "Unexpected real-time data inputs")
                return

        # A blocked response may still include a usable trust document and policies.
        if features == {"core", "composer"}:
            response["preconditions"] = {
                "status": "blocked",
                "findings": [{"code": "aws_asset_not_associated", "message": "Account not associated."}],
            }
        elif features in (
            {"core", "spot-scaling"},
            {"core", "real-time-data"},
            {"core", "attribute", "findings"},
        ):
            response["preconditions"] = {
                "status": "blocked",
                "findings": [{"code": "feature_not_entitled", "message": "Feature not entitled."}],
            }
            features.difference_update({"spot-scaling", "findings"})
        elif features == {"core", "attribute", "expert-advice"}:
            response["identity"]["roleName"] = "CloudFormationRole"

        # Exercise a synthetic split only in the all-features scenario.
        names = features.copy()
        if "spot-scaling" in features:
            names.add("write")
        if {"reflex", "composer"} <= features:
            names.add("reflex-2")
        response["policies"] = [p for p in response["policies"] if p["name"] in names]

        roles = set()
        if "spot-scaling" in features:
            roles.add("spot-scaling-asg-opt")
        if "expert-advice" in features:
            roles.update(["support-gateway", "support-diagnostics"])
        else:
            response["oidcProviders"] = []
        response["auxiliaryRoles"] = [r for r in response["auxiliaryRoles"] if r["key"] in roles]

        body = json.dumps(response).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    check_feature_names()
    subprocess.run(
        ["terraform", "init", "-backend=false", "-input=false", f"-test-directory={TESTS}"],
        cwd=ROOT, check=True,
    )
    with HTTPServer(("127.0.0.1", 0), RequirementsHandler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            result = subprocess.run(
                ["terraform", "test", f"-test-directory={TESTS}", f"-var=fixture_port={server.server_port}"],
                cwd=ROOT,
            )
        finally:
            server.shutdown()
        raise SystemExit(result.returncode)
