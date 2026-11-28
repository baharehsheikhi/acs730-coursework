# Assignment 1 — Terraform Infrastructure and CI/CD

## 1. Terraform Module and Environments

The infrastructure is organized into a reusable Terraform module located at terraform/modules/infrastructure.

Three independent environment configurations are provided:
- Development: terraform/dev
- Staging: terraform/staging
- Production: terraform/prod

Each environment calls the same module with environment-specific variables. Each uses a separate S3 backend state key.

The module provisions an EC2 instance, an HTTP security group, and a CloudWatch CPU utilization alarm.

## 2. GitHub Actions Deployment

The workflow is .github/workflows/assignment1-deploy.yml.

Staging is configured to deploy automatically after a push to the main branch. Production runs after staging succeeds and uses the GitHub prod environment. A required reviewer must be configured in GitHub for production approval to be enforced.

## 3. AWS Credentials

The AWS Academy session credentials are stored as GitHub Environment secrets in staging and prod:
- AWS_ACCESS_KEY_ID
- AWS_SECRET_ACCESS_KEY
- AWS_SESSION_TOKEN

Repository-level copies are removed. Academy session credentials expire when the lab session ends.

Refresh command:
./scripts/refresh-gha-creds.sh baharehsheikhi/acs730-coursework staging prod

## 4. Systems Manager Parameter Store

The application placeholder database password is stored as a SecureString parameter for each environment:
- /assignment1/dev/db-password
- /assignment1/staging/db-password
- /assignment1/prod/db-password

Terraform reads the parameter using the aws_ssm_parameter data source. The value is not hardcoded in Terraform configuration. Terraform state can contain the decrypted value, so access to the state bucket must be restricted.

## 5. CloudWatch Monitoring

The Terraform module defines a CloudWatch alarm for EC2 CPU utilization. It monitors AWS/EC2 CPUUtilization with a 5-minute period, two evaluation periods, and an 80% threshold.

## 6. OIDC Trust Policy for a Real AWS Account

For a real AWS account, GitHub Actions should use OpenID Connect rather than long-lived access keys. The following is an example trust policy. Replace REAL_AWS_ACCOUNT_ID with the account ID where the OIDC provider and IAM role are configured.

The aud condition restricts the token audience to AWS STS. The sub condition restricts role assumption to this repository's prod environment. This prevents tokens from unrelated repositories, branches, or environments from assuming the role.

This OIDC setup is documented but not deployed because AWS Academy restricts the IAM permissions required to configure the OIDC identity provider and role trust relationship.

## 7. Recommendation: GitHub Actions versus AWS-Native Pipelines

I recommend GitHub Actions for a team that already manages its source code and reviews in GitHub.

1. Developer workflow: source control, pull requests, reviews, and deployment automation are integrated in one platform.
2. Governance: GitHub Environments support deployment approvals and environment-scoped secrets.
3. Operations: GitHub-hosted runners reduce the need to maintain build servers, although workflow permissions and credentials still need management.
4. AWS integration: AWS-native pipelines can provide closer integration with AWS services and private AWS networking. They may be preferable for organizations whose deployment processes are entirely AWS-based.

For this project, GitHub Actions is a practical choice because the repository and collaboration workflow are already hosted on GitHub.
