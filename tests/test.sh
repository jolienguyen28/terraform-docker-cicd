#!/usr/bin/env bash

set -euo pipefail

BASE_URL="http://127.0.0.1:8080"

# Wait for the application to become ready
echo "Waiting for application..."
curl -fsS --retry 15 --retry-delay 2 \
    --retry-connrefused "$BASE_URL/health" > /dev/null

# Test 1: Main application endpoint and deployed version
curl -fsS "$BASE_URL/" |
    jq -e '.service == "Flask Backend" and .version == "1.1.0"' > /dev/null

echo "[PASS] Main endpoint and application version"

# Display deployed application response
curl -fsS "$BASE_URL/" | jq .

# Test 2: Health endpoint through Nginx
curl -fsS "$BASE_URL/health" |
    jq -e '.status == "healthy"' > /dev/null
echo "[PASS] Health endpoint"

# Test 3: Container-to-container communication
docker exec nginx-proxy wget -qO- http://app:5000/health |
    jq -e '.status == "healthy"' > /dev/null
echo "[PASS] Container networking"

# Test 4: Verify Flask has no published ports
test -z "$(docker port app)"
echo "[PASS] Backend isolation"

# Test 5: Verify Nginx port mapping
test "$(docker port nginx-proxy)" = "80/tcp -> 127.0.0.1:8080"
echo "[PASS] Nginx port mapping"

# Test 6: Verify security headers
headers=$(curl -fsS -D - -o /dev/null "$BASE_URL/health")

grep -qi "X-Content-Type-Options: nosniff" <<< "$headers"
grep -qi "X-Frame-Options: DENY" <<< "$headers"
echo "[PASS] Security headers"

echo ""
echo "All tests passed!"