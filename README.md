# AWS Resource Audit Tool (Shell Script)

A modular AWS resource monitoring and auditing tool built using Bash and AWS CLI.

## Features

- Region selection
- AWS profile support
- Unused EBS volume detection
- Unattached Elastic IP detection
- Public S3 bucket detection
- EC2 running/stopped summary
- IAM user count
- Lambda function count
- JSON output option
- Logging
- Colored output
- Cron ready

## Requirements

- AWS CLI installed
- Configured AWS credentials
- Bash 4+

## Usage

Basic:
./aws-audit.sh

Specify region:
./aws-audit.sh --region us-west-2

Specify profile:
./aws-audit.sh --profile dev

JSON output:
./aws-audit.sh --json

## Run with Cron

Edit crontab:

crontab -e

Example (daily at 8 AM):

0 8 * * * /path/aws-audit.sh --profile prod >> /path/logs/audit.log 2>&1

## Why This Project?

Demonstrates:
- Shell scripting
- AWS CLI automation
- Error handling
- Modular architecture
- Logging
- DevOps best practices
