#!/bin/bash
# ArgoCD ApplicationSet Plugin Generator for Backstage Integration
# This script queries Backstage service-lifecycle-api (GraphQL) to fetch application metadata
# and generates ArgoCD ApplicationSet parameters for dynamic deployment configuration

set -euo pipefail

# Configuration from environment variables
BACKSTAGE_API_URL="${BACKSTAGE_API_URL:-http://service-lifecycle-api.backstage.svc.cluster.local/graphql}"
BACKSTAGE_API_TOKEN="${BACKSTAGE_API_TOKEN:-}"

# GraphQL query to fetch application metadata from Backstage
# Customize this query based on your Backstage entity schema
read -r -d '' GRAPHQL_QUERY << 'EOF' || true
{
  applications {
    nodes {
      metadata {
        name
        annotations {
          productName
          team
          owner
          costCenter
        }
        labels {
          environment
          flavor
        }
      }
      spec {
        type
        lifecycle
      }
    }
  }
}
EOF

# Execute GraphQL query
RESPONSE=$(curl -s -X POST "${BACKSTAGE_API_URL}" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${BACKSTAGE_API_TOKEN}" \
  -d "{\"query\": $(echo "${GRAPHQL_QUERY}" | jq -Rs .)}" \
)

# Check for GraphQL errors
if echo "${RESPONSE}" | jq -e '.errors' > /dev/null 2>&1; then
  echo "GraphQL query failed:" >&2
  echo "${RESPONSE}" | jq '.errors' >&2
  exit 1
fi

# Transform Backstage response to ArgoCD ApplicationSet parameters
# Output format: JSON array of parameter objects
echo "${RESPONSE}" | jq -r '
  .data.applications.nodes | map({
    appName: .metadata.name,
    namespace: (.metadata.annotations.productName // .metadata.name),
    environment: (.metadata.labels.environment // "dev"),
    flavor: (.metadata.labels.flavor // "default"),
    productName: (.metadata.annotations.productName // ""),
    team: (.metadata.annotations.team // ""),
    owner: (.metadata.annotations.owner // ""),
    costCenter: (.metadata.annotations.costCenter // ""),
    applicationType: (.spec.type // ""),
    lifecycle: (.spec.lifecycle // "production")
  }) | map(select(.lifecycle == "production"))
'
