#!/bin/bash
set -e # Exit on error 
set -u # unset variables are treated as an error
set -o pipefail # Pipeline return status is the exit of the last command to fail and not jus the last command

#  Here $# means the number of arguements remaining
#  it matches --profile and then deletes the Arguemnts using Shift
#  2 Example --profile PRODUCTION  it then removes both profile an# production. 
# ===============================
# Argument Parsing
# ===============================

PROFILE="default"
REGION="us-east-1"
OUTPUT_FORMAT="text"
EMAIL=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --profile)
      PROFILE="$2"
      shift 2
      ;;
    --region)
      REGION="$2"
      shift 2
      ;;
    --json)
      OUTPUT_FORMAT="json"
      shift
      ;;
    --email)
      EMAIL="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

export AWS_PROFILE="$PROFILE"
export AWS_DEFAULT_REGION="$REGION"

TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

# ===============================
# Cleanup Trap
# ===============================

trap 'echo "Script failed at line $LINENO"; exit 1' ERR

# ===============================
# Data Collection
# ===============================

# EC2 counts
RUNNING_EC2=$(aws ec2 describe-instances \
  --filters Name=instance-state-name,Values=running \
  --query "Reservations[*].Instances[*].InstanceId" \
  --output text | wc -w)

STOPPED_EC2=$(aws ec2 describe-instances \
  --filters Name=instance-state-name,Values=stopped \
  --query "Reservations[*].Instances[*].InstanceId" \
  --output text | wc -w)

# Unused EBS volumes
UNUSED_EBS=$(aws ec2 describe-volumes \
  --filters Name=status,Values=available \
  --query "Volumes[*].VolumeId" \
  --output text)

# Unattached Elastic IPs
UNUSED_EIP=$(aws ec2 describe-addresses \
  --query "Addresses[?AssociationId==null].PublicIp" \
  --output text)

# Lambda count
LAMBDA_COUNT=$(aws lambda list-functions \
  --query "Functions[*].FunctionName" \
  --output text | wc -w)

# IAM user count
IAM_USERS=$(aws iam list-users \
  --query "Users[*].UserName" \
  --output text | wc -w)

# S3 public buckets
PUBLIC_BUCKETS=""
for bucket in $(aws s3api list-buckets --query "Buckets[*].Name" --output text); do
  ACL=$(aws s3api get-bucket-acl --bucket "$bucket" \
    --query "Grants[?Grantee.URI=='http://acs.amazonaws.com/groups/global/AllUsers']" \
    --output text || true)

  if [[ -n "$ACL" ]]; then
    PUBLIC_BUCKETS+="$bucket "
  fi
done

# ===============================
# Output Section
# ===============================

if [[ "$OUTPUT_FORMAT" == "json" ]]; then

  cat <<EOF
{
  "timestamp": "$TIMESTAMP",
  "region": "$REGION",
  "profile": "$PROFILE",
  "ec2": {
    "running": $RUNNING_EC2,
    "stopped": $STOPPED_EC2
  },
  "lambda_count": $LAMBDA_COUNT,
  "iam_users": $IAM_USERS,
  "unused_ebs_volumes": "$(echo $UNUSED_EBS)",
  "unattached_elastic_ips": "$(echo $UNUSED_EIP)",
  "public_s3_buckets": "$(echo $PUBLIC_BUCKETS)"
}
EOF

else

  echo "==============================="
  echo "AWS RESOURCE AUDIT REPORT"
  echo "Time: $TIMESTAMP"
  echo "Region: $REGION"
  echo "Profile: $PROFILE"
  echo "==============================="

  echo "EC2 Running: $RUNNING_EC2"
  echo "EC2 Stopped: $STOPPED_EC2"
  echo "Lambda Functions: $LAMBDA_COUNT"
  echo "IAM Users: $IAM_USERS"

  echo ""
  echo "Unused EBS Volumes:"
  echo "${UNUSED_EBS:-None}"

  echo ""
  echo "Unattached Elastic IPs:"
  echo "${UNUSED_EIP:-None}"

  echo ""
  echo "Public S3 Buckets:"
  echo "${PUBLIC_BUCKETS:-None}"
fi

# ===============================
# Email (Optional)
# ===============================

if [[ -n "$EMAIL" ]]; then
  ./aws-audit.sh --profile "$PROFILE" --region "$REGION" > report.txt
  mail -s "AWS Audit Report - $REGION" "$EMAIL" < report.txt
fi



