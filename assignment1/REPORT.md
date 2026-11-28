# Assignment 1 — Terraform Infrastructure and CI/CD Deployment

## 1. Introduction

The purpose of this assignment was to build reusable cloud infrastructure with Terraform and automate its deployment through GitHub Actions. The implementation uses separate configurations for development, staging, and production. AWS services are used to host the infrastructure, store application configuration, and monitor resource performance.

The project was implemented in the `acs730-coursework` repository and deployed in the AWS Academy environment in the `us-east-1` region.

## 2. Reusable Terraform Module

To avoid maintaining three copies of the same infrastructure configuration, I created a reusable Terraform module in:

`assignment1/terraform/modules/infrastructure/`

The module defines the infrastructure shared by the three environments. It includes:

- An Amazon EC2 instance using an Amazon Linux 2023 AMI.
- A security group that permits HTTP traffic on port 80.
- A CloudWatch alarm that monitors EC2 CPU utilization.
- An AWS Systems Manager Parameter Store data source to retrieve an application parameter.

The module accepts input variables such as the environment name, EC2 instance type, instance count, and SSM parameter name. Outputs provide information about the created instances, security group, alarm, and sensitive application parameter.

This structure makes it possible to reuse the same infrastructure definition while changing environment-specific settings.

## 3. Environment Configuration and Terraform State

I created three environment directories:

- `assignment1/terraform/dev/`
- `assignment1/terraform/staging/`
- `assignment1/terraform/prod/`

Each directory calls the reusable infrastructure module and provides its own configuration values.

Terraform state is stored remotely in the S3 bucket `acs730-tfstate-770670908864`. Each environment uses a different state key:

| Environment | Backend state key |
|---|---|
| Development | `assignment1/dev/terraform.tfstate` |
| Staging | `assignment1/staging/terraform.tfstate` |
| Production | `assignment1/prod/terraform.tfstate` |

Separate state keys prevent the environments from sharing the same Terraform state. This makes infrastructure management more organized and reduces the risk of accidentally modifying another environment's resources.

## 4. GitHub Actions Deployment Workflow

I created the workflow:

`.github/workflows/assignment1-deploy.yml`

The workflow automates the Terraform deployment process. Its main steps include checking out the repository, configuring AWS credentials, checking Terraform formatting, initializing the backend, validating the configuration, and applying the infrastructure.

The workflow was triggered by a push to the `main` branch.

Both deployments completed successfully:

- Staging deployment: successful.
- Production deployment: successful.

The GitHub Actions run ID was `46094473307`.

### Production approval limitation

The assignment required production deployment to wait for manual approval. I created the `prod` GitHub Environment and attempted to configure a required reviewer. Although GitHub created a required-reviewer protection rule, it did not retain the selected reviewer in the rule.

As a result, production deployment proceeded automatically after staging. Therefore, the deployment was successful, but the manual approval requirement was not fully completed.

I have documented this limitation rather than reporting an approval process that did not occur.

## 5. GitHub Environment Secrets

AWS credentials were configured as environment-level secrets for the staging and production environments.

The three secrets are:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_SESSION_TOKEN`

I removed the corresponding repository-level secrets so that credentials are associated with the environments that use them.

The secret-scope verification showed that the repository-level secret list was empty and that both staging and production contained the three required credentials.

AWS Academy credentials are temporary. They must be refreshed when the session expires. The repository includes a script for updating the credentials:

`./scripts/refresh-gha-creds.sh baharehsheikhi/acs730-coursework staging prod`

## 6. AWS Systems Manager Parameter Store

I used AWS Systems Manager Parameter Store to store placeholder database passwords separately for each environment.

The parameters were created as `SecureString` values:

- `/assignment1/dev/db-password`
- `/assignment1/staging/db-password`
- `/assignment1/prod/db-password`

Terraform retrieves these values through the `aws_ssm_parameter` data source instead of defining the passwords directly in the Terraform configuration.

This separates application configuration from infrastructure code. However, because Terraform state can contain decrypted sensitive values, access to the state bucket must be restricted.

## 7. CloudWatch Monitoring

The reusable Terraform module creates a CloudWatch alarm for EC2 CPU utilization.

The alarm uses the following configuration:

| Setting | Value |
|---|---|
| Namespace | `AWS/EC2` |
| Metric | `CPUUtilization` |
| Statistic | Average |
| Period | 300 seconds |
| Evaluation periods | 2 |
| Threshold | 80% |
| Comparison | GreaterThanThreshold |

Two alarms were deployed:

- `staging-web-cpu-alarm`
- `prod-web-cpu-alarm`

I verified both alarms using the AWS CLI. Both were in the `OK` state when checked. This indicates that neither alarm was reporting CPU utilization above its configured threshold at that time.

## 8. OpenID Connect Trust Policy Example

For a production AWS environment, OpenID Connect (OIDC) can be used to allow GitHub Actions to obtain temporary AWS credentials without storing long-lived access keys in GitHub secrets.

The following is an example IAM trust policy for AWS account `770670908864` and this repository's production environment.

This policy is provided as a configuration example. It was not deployed in AWS Academy.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::770670908864:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:baharehsheikhi/acs730-coursework:environment:prod"
        }
      }
    }
  ]
}
```

The policy contains two important conditions:

- The `aud` condition restricts the token audience to AWS Security Token Service.
- The `sub` condition restricts role assumption to the specified repository and its `prod` environment.

This limits access so that an unrelated repository or environment cannot use the same role.

I documented this configuration but did not deploy it because the AWS Academy environment restricts the IAM permissions required to configure the OIDC identity provider and role trust relationship.

## 9. Recommendation: GitHub Actions or AWS-Native CI/CD?

For an organization that already uses GitHub for source control and collaboration, I recommend GitHub Actions.

There are several reasons for this recommendation.

First, GitHub Actions integrates directly with the repository. Developers can manage code changes, pull requests, reviews, and deployment workflows in one place.

Second, GitHub Environments support environment-specific secrets and deployment protection rules. These features help separate development and production deployment processes.

Third, GitHub-hosted runners reduce the need for an organization to maintain its own build servers. The organization still needs to manage workflow permissions, credentials, and security settings.

AWS-native services such as CodePipeline and CodeBuild may be more suitable when an organization wants closer integration with AWS services, private AWS networking, or a deployment process managed entirely within AWS.

For this project, GitHub Actions was a practical choice because the source code and development workflow were already maintained in GitHub.

## 10. Deployment Results and Conclusion

The reusable Terraform module was used to deploy the staging and production environments. Both GitHub Actions deployment jobs completed successfully.

The EC2 instances were verified as running:

| Environment | EC2 instance ID |
|---|---|
| Staging | `i-0dfad8b7acf72c9df` |
| Production | `i-081452f94e2623cc3` |

The SSM parameters were verified as `SecureString`, and both CloudWatch alarms were verified in the `OK` state.

The evidence directory contains the available deployment logs, backend state key information, environment and secret-scope information, SSM parameter information, and CloudWatch alarm details.

The production manual approval requirement remains incomplete, as explained in Section 4.
## 11. Infrastructure Cleanup

After collecting the deployment evidence, I destroyed the staging and production infrastructure using their respective Terraform configurations.

Terraform successfully destroyed three resources in each environment: the EC2 instance, security group, and CloudWatch alarm. I also deleted the three Assignment 1 SSM SecureString parameters.

I verified that no Assignment 1 EC2 instances remained in the relevant states, neither CloudWatch alarm remained, and both staging and production Terraform states were empty. The shared S3 backend bucket was retained.

Cleanup results are documented in `assignment1/evidence/destroy-complete.txt`.

Overall, this assignment provided practical experience with reusable Terraform modules, remote state management, environment-specific configuration, GitHub Actions automation, AWS Parameter Store, and CloudWatch monitoring.
