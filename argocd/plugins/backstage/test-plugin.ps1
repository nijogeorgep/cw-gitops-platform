# Test Plugin Generator Script
# This PowerShell script simulates the Backstage plugin generator for local testing

# Mock Backstage API response (replace with actual API call for real testing)
$mockBackstageResponse = @'
{
  "data": {
    "applications": {
      "nodes": [
        {
          "metadata": {
            "name": "payment-processor",
            "annotations": {
              "productName": "payments-platform",
              "team": "platform-engineering",
              "owner": "platform-team@example.com",
              "costCenter": "TECH-001"
            },
            "labels": {
              "environment": "prod",
              "flavor": "prod"
            }
          },
          "spec": {
            "type": "java-spring-boot",
            "lifecycle": "production"
          }
        },
        {
          "metadata": {
            "name": "fraud-detector",
            "annotations": {
              "productName": "fraud-detection",
              "team": "security-engineering",
              "owner": "security-team@example.com",
              "costCenter": "TECH-002"
            },
            "labels": {
              "environment": "prod",
              "flavor": "prod"
            }
          },
          "spec": {
            "type": "python-fastapi",
            "lifecycle": "production"
          }
        },
        {
          "metadata": {
            "name": "user-service",
            "annotations": {
              "productName": "user-management",
              "team": "identity-engineering",
              "owner": "identity-team@example.com",
              "costCenter": "TECH-003"
            },
            "labels": {
              "environment": "dev",
              "flavor": "dev"
            }
          },
          "spec": {
            "type": "nodejs-express",
            "lifecycle": "experimental"
          }
        }
      ]
    }
  }
}
'@

Write-Host "=== Testing Backstage Plugin Generator ===" -ForegroundColor Cyan
Write-Host ""

# Save mock response to temp file
$tempFile = "$env:TEMP\backstage-response.json"
$mockBackstageResponse | Out-File -FilePath $tempFile -Encoding UTF8

Write-Host "Mock Backstage API Response:" -ForegroundColor Yellow
Get-Content $tempFile | jq . 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Warning: jq not found. Install jq for JSON formatting." -ForegroundColor Red
    Get-Content $tempFile
}

Write-Host ""
Write-Host "=== Transformed ArgoCD Parameters ===" -ForegroundColor Cyan

# Transform using PowerShell (simulating jq transformation)
$response = Get-Content $tempFile | ConvertFrom-Json

$parameters = $response.data.applications.nodes | ForEach-Object {
    $app = $_
    [PSCustomObject]@{
        appName = $app.metadata.name
        namespace = if ($app.metadata.annotations.productName) { $app.metadata.annotations.productName } else { $app.metadata.name }
        environment = if ($app.metadata.labels.environment) { $app.metadata.labels.environment } else { "dev" }
        flavor = if ($app.metadata.labels.flavor) { $app.metadata.labels.flavor } else { "default" }
        productName = if ($app.metadata.annotations.productName) { $app.metadata.annotations.productName } else { "" }
        team = if ($app.metadata.annotations.team) { $app.metadata.annotations.team } else { "" }
        owner = if ($app.metadata.annotations.owner) { $app.metadata.annotations.owner } else { "" }
        costCenter = if ($app.metadata.annotations.costCenter) { $app.metadata.annotations.costCenter } else { "" }
        applicationType = if ($app.spec.type) { $app.spec.type } else { "" }
        lifecycle = if ($app.spec.lifecycle) { $app.spec.lifecycle } else { "production" }
    }
} | Where-Object { $_.lifecycle -eq "production" }

$parameters | ConvertTo-Json -Depth 10

Write-Host ""
Write-Host "=== Applications to be Created ===" -ForegroundColor Cyan
$parameters | ForEach-Object {
    Write-Host "  - $($_.appName)-$($_.flavor)" -ForegroundColor Green
    Write-Host "    Namespace: $($_.namespace)"
    Write-Host "    Team: $($_.team)"
    Write-Host "    Environment: $($_.environment)"
    Write-Host ""
}

Write-Host "=== Summary ===" -ForegroundColor Cyan
Write-Host "Total Applications Found: $($response.data.applications.nodes.Count)"
Write-Host "Production Applications: $($parameters.Count)"
Write-Host "Filtered Out (non-production): $($response.data.applications.nodes.Count - $parameters.Count)"

# Cleanup
Remove-Item $tempFile -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "=== Next Steps ===" -ForegroundColor Yellow
Write-Host "1. Configure Backstage API credentials in Kubernetes Secret"
Write-Host "2. Apply plugin ConfigMap: kubectl apply -f gitops/argocd/plugin-configmap.yaml"
Write-Host "3. Patch argocd-repo-server to mount plugin"
Write-Host "4. Deploy ApplicationSet: kubectl apply -f gitops/argocd/applicationset-backstage.yaml"
Write-Host ""
Write-Host "For complete instructions, see: gitops/BACKSTAGE.md"
