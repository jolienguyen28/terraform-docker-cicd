$ErrorActionPreference = "Stop"

try {
    # Test main application endpoint
    $homeResponse = Invoke-RestMethod -Uri "http://127.0.0.1:8080/"

    if ($homeResponse.service -ne "Flask Backend") {
        throw "Unexpected application response"
    }
    Write-Host "[PASS] Main endpoint" -ForegroundColor Green

    # Test health endpoint through Nginx
    $health = Invoke-RestMethod -Uri "http://127.0.0.1:8080/health"

    if ($health.status -ne "healthy") {
        throw "Health check failed"
    }
    Write-Host "[PASS] Health endpoint" -ForegroundColor Green

    # Test container-to-container communication
    $internal = docker exec nginx-proxy wget -qO- http://app:5000/health

    if ($LASTEXITCODE -ne 0) {
        throw "Container communication failed"
    }

    if (($internal | ConvertFrom-Json).status -ne "healthy") {
        throw "Internal health check failed"
    }
    Write-Host "[PASS] Container networking" -ForegroundColor Green

    # Verify Flask has no published ports
    $ports = docker port app

    if ($LASTEXITCODE -ne 0 -or $ports) {
        throw "Backend isolation verification failed"
    }
    Write-Host "[PASS] Backend isolation" -ForegroundColor Green

    # Verify Nginx port mapping
    $proxyPorts = docker port nginx-proxy

    if ($LASTEXITCODE -ne 0 -or
        $proxyPorts -ne "80/tcp -> 127.0.0.1:8080") {
        throw "Incorrect Nginx port mapping"
    }
    Write-Host "[PASS] Nginx port mapping" -ForegroundColor Green

    # Verify security headers
    $response = Invoke-WebRequest `
        -Uri "http://127.0.0.1:8080/health" `
        -UseBasicParsing

    if ($response.Headers["X-Content-Type-Options"] -ne "nosniff" -or
        $response.Headers["X-Frame-Options"] -ne "DENY") {
        throw "Missing security headers"
    }
    Write-Host "[PASS] Security headers" -ForegroundColor Green

    Write-Host "`nAll tests passed!" -ForegroundColor Green
    exit 0
}
catch {
    Write-Host "[FAIL] $_" -ForegroundColor Red
    exit 1
}