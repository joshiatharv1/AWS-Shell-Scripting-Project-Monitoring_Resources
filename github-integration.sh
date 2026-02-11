#!/bin/bash
set -euo pipefail

# ==============================
# CONFIG
# ==============================
GITHUB_TOKEN="${GITHUB_TOKEN:-}"
REPO_OWNER="your-github-username"
REPO_NAME="aws-resource-audit"
TITLE="AWS Audit Alert - $(date +%F)"

if [[ -z "$GITHUB_TOKEN" ]]; then
  echo "Error: GITHUB_TOKEN not set"
  exit 1
fi

# ==============================
# Read Findings From Audit
# ==============================
UNUSED_EBS=$(aws ec2 describe-volumes \
  --filters Name=status,Values=available \
  --query "Volumes[*].VolumeId" \
  --output text)

UNUSED_EIP=$(aws ec2 describe-addresses \
  --query "Addresses[?AssociationId==null].PublicIp" \
  --output text)

PUBLIC_BUCKETS=""

for bucket in $(aws s3api list-buckets --query "Buckets[*].Name" --output text); do
  acl=$(aws s3api get-bucket-acl --bucket "$bucket" \
    --query "Grants[?Grantee.URI=='http://acs.amazonaws.com/groups/global/AllUsers']" \
    --output text || true)

  if [[ -n "$acl" ]]; then
    PUBLIC_BUCKETS+="$bucket "
  fi
done

# ==============================
# Build Issue Body
# ==============================

ISSUE_BODY=$(cat <<EOF
## 🚨 AWS Audit Findings

### Unused EBS Volumes
$UNUSED_EBS

### Unattached Elastic IPs
$UNUSED_EIP

### Public S3 Buckets
$PUBLIC_BUCKETS

---
Generated automatically by audit script.
EOF
)

# ==============================
# Create GitHub Issue
# ==============================

curl -s -X POST \
  -H "Authorization: token $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github+json" \
  https://api.github.com/repos/$REPO_OWNER/$REPO_NAME/issues \
  -d "$(jq -n \
        --arg title "$TITLE" \
        --arg body "$ISSUE_BODY" \
        '{title: $title, body: $body}')"

echo "GitHub issue created successfully!"
