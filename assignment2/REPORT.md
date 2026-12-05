# Assignment 2 – Ansible Automation and Golden AMI

## 1. Introduction

In this assignment, I worked on two different ways of deploying a web server on AWS. The first method uses Terraform to create an EC2 instance and Ansible to configure it. The second method uses Packer to create a golden AMI that already has the web server installed and configured.

My goal was to understand how these tools work together and compare the two deployment methods.

## 2. Terraform Infrastructure

First, I used Terraform to create the AWS infrastructure for this assignment. I created an EC2 instance with a security group and an IAM instance profile.

The instance uses AWS Systems Manager (SSM) for remote management, so I did not need to open SSH access to the internet.

The main resources were:

- Region: us-east-1
- Instance type: t3.micro
- Instance ID: `i-07ae1653a5a49275d`
- Security group: `sg-01216d93da649b9ae`
- VPC: `vpc-0ee105fd59ebc723f`
- IAM instance profile: `LabInstanceProfile`

I also used a separate Terraform state for Assignment 2 to keep the resources organized and separate from my other work.

## 3. Ansible Configuration

After creating the EC2 instance, I configured it using Ansible.

I created a webserver role with tasks, defaults, handlers, and Jinja2 templates. The role installs the required packages, creates an application user and directory, deploys the website, and creates a systemd service to run the web server.

I also configured dynamic inventory using the `amazon.aws.aws_ec2` plugin. This allowed Ansible to find the EC2 instance using AWS tags instead of using a manually maintained list of IP addresses.

### Idempotency Test

I ran the Ansible playbook twice to check whether it was idempotent.

In the second run, the result was:

- OK: 7
- Changed: 0
- Failed: 0
- Unreachable: 0

This means Ansible did not need to make any additional changes during the second run because the configuration was already in the expected state.

I also tested the website using `curl` and received an HTTP 200 response. The website displayed the Assignment 2 title and the `ansible-converge` build tag.

## 4. GitHub Actions and SSM

I created a separate GitHub Actions workflow for Assignment 2.

The workflow initializes Terraform, validates the configuration, and creates a plan. When I manually enable the apply option, it applies the Terraform configuration and then runs Ansible.

For the connection, I used AWS Systems Manager instead of storing an SSH private key in GitHub. AWS credentials are provided through GitHub repository secrets.

This approach helps automate the deployment process and avoids the need to store a permanent SSH key.

## 5. Creating the Golden AMI with Packer

For the second deployment method, I used Packer to create a golden AMI.

I configured Packer to use an Amazon Linux 2023 image and run the same Ansible playbook during the image-building process. This means the web server and its configuration are already included in the final AMI.

The Packer build completed successfully in 4 minutes and 11 seconds.

The AMI details are:

- AMI ID: `ami-0312894e9cb26a4e9`
- AMI name: `acs730-assignment2-golden-20261205-013944`
- Status: Available

After creating the AMI, I launched a separate EC2 instance from it.

- Instance ID: `i-0c63877bad9aa2216`
- Instance type: t3.micro
- Private IP: `172.31.26.85`

I tested the website using `curl` and received HTTP 200. The page displayed the `golden-ami` build tag, confirming that the web server was already configured in the image.

## 6. Comparison of the Two Deployment Methods

After testing both methods, I found that they can achieve the same result, but the deployment process is different.

With Terraform and Ansible, the EC2 instance is created first, and then Ansible installs and configures the web server. One advantage of this method is that I can update the configuration without rebuilding the AMI. However, the configuration process needs to run after the instance is launched.

With the golden AMI approach, the web server is already installed and configured before the instance starts. This makes the deployment process simpler because there is less configuration work after launch. It also helps maintain consistency when I need to create multiple instances with the same configuration. The main disadvantage is that when I need to change the configuration included in the image, I may need to build a new AMI.

I recorded the launch timestamps for both instances, but I did not capture the exact time when each instance first returned HTTP 200. Therefore, I cannot provide an accurate numerical comparison of their boot-to-ready times.

## 7. My Recommendation

Based on what I implemented, I would use a golden AMI when I need to launch multiple identical instances frequently. Since the web server is already installed and configured, there is less work to do after launching an instance.

I would use Ansible when I need to make configuration changes or manage existing servers without rebuilding an image every time.

In my opinion, using both tools together is a good approach. Packer can create a standard base image, while Ansible can be used to manage and update the server configuration.

## 8. Cleanup

After completing the deployment tests and collecting the required evidence, I cleaned up the resources created for this assignment. This included the two EC2 test instances, the golden AMI, and its associated EBS snapshot.

This cleanup helped avoid unnecessary AWS costs after completing the assignment.
