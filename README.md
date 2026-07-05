# AWS Secure Infrastructure Lab with Terraform

Hands-on CloudOps lab focused on provisioning and securing AWS infrastructure with **Terraform** and **Infrastructure as Code (IaC)** practices.

The objective of this project is to build a lightweight AWS network architecture, apply security controls, validate the infrastructure with AWS CLI, and document real troubleshooting encountered during deployment.

---

## Project Objectives

This lab was created to strengthen practical skills in:

- AWS infrastructure
- Terraform
- Infrastructure as Code
- Cloud networking
- IAM security
- Security Groups
- AWS CLI
- Infrastructure validation
- Troubleshooting
- Git repository security

---

## Architecture

```text
                         Internet
                            |
                            v
                    Internet Gateway
                            |
                            v
                  Route: 0.0.0.0/0
                            |
                            v
+--------------------------------------------------+
| AWS VPC - 10.0.0.0/16                           |
| Region: eu-west-3 (Paris)                       |
|                                                  |
|   +------------------------------------------+   |
|   | Public Subnet - 10.0.1.0/24             |   |
|   | Availability Zone selected dynamically  |   |
|   |                                          |   |
|   | Automatic public IPv4: disabled          |   |
|   |                                          |   |
|   | Security Group                           |   |
|   |                                          |   |
|   | SSH 22  <- Administrator IPv4 /32        |   |
|   | HTTP 80 <- Internet                      |   |
|   | Egress  -> Allowed                       |   |
|   +------------------------------------------+   |
|                                                  |
+--------------------------------------------------+
```

---

## Infrastructure Provisioned

The infrastructure is provisioned entirely with Terraform.

### Networking

- Custom AWS VPC
- VPC CIDR: `10.0.0.0/16`
- Public subnet: `10.0.1.0/24`
- Dynamic Availability Zone selection
- Internet Gateway
- Public Route Table
- Default route `0.0.0.0/0` through the Internet Gateway
- Explicit subnet-to-route-table association
- Automatic public IPv4 assignment disabled at subnet level

### Security

- Dedicated AWS Security Group
- SSH access restricted to a single administrator IPv4 `/32`
- HTTP access allowed on TCP port `80`
- Explicit outbound traffic rule
- Terraform validation for the administrator CIDR
- AWS root account protected with MFA
- Terraform operations moved away from the root account
- Dedicated IAM identity used for CloudOps operations
- Temporary AWS CLI authenticated session
- No AWS Access Key or Secret Key stored in Terraform code

---

## Security Design

### Root Account Protection

The AWS root account is protected with MFA and is not used for Terraform operations.

```text
AWS Root Account
      |
      +-- MFA enabled
      |
      +-- Reserved for account-level operations
      |
      +-- Not used for daily Terraform operations
```

---

### Dedicated IAM Identity

Terraform operations are executed with a dedicated IAM identity instead of the AWS root account.

```text
Windows 10
    |
    v
Terraform
    |
    v
AWS CLI Profile
    |
    v
Temporary Authenticated Session
    |
    v
Dedicated IAM User
    |
    v
AWS Infrastructure
```

This separation reduces the use of highly privileged root credentials for daily infrastructure operations.

---

### Restricted SSH Access

SSH is not exposed to the entire Internet.

Instead of:

```text
0.0.0.0/0
```

the project uses:

```text
ADMIN_PUBLIC_IPV4/32
```

Example:

```text
203.0.113.10/32
```

A `/32` CIDR authorizes only one specific IPv4 address.

The real administrator IP address is stored locally in:

```text
terraform.tfvars
```

This file is excluded from Git.

---

### Terraform CIDR Validation

The project includes a Terraform validation rule for the SSH administrator CIDR.

Example:

```hcl
variable "admin_cidr" {
  description = "Public IPv4 CIDR allowed to access SSH"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32")
    error_message = "admin_cidr must be a valid IPv4 /32 CIDR."
  }
}
```

This acts as an Infrastructure as Code guardrail and prevents invalid values from being applied.

---

### Public IPv4 Assignment

Automatic public IPv4 assignment is explicitly disabled at subnet level:

```hcl
map_public_ip_on_launch = false
```

This avoids automatically assigning a public IPv4 address to every future resource deployed into the subnet.

Public exposure must therefore be an explicit architectural decision.

---

## Terraform Project Structure

```text
aws-terraform-secure-infra/
|
|-- README.md
|-- .gitignore
|-- .terraform.lock.hcl
|
|-- versions.tf
|-- providers.tf
|-- variables.tf
|-- data.tf
|-- network.tf
|-- security.tf
|-- outputs.tf
```

### File Responsibilities

| File | Purpose |
|---|---|
| `versions.tf` | Terraform version and AWS provider requirements |
| `providers.tf` | AWS provider configuration and default tags |
| `variables.tf` | Reusable infrastructure variables and validation rules |
| `data.tf` | AWS identity and Availability Zone lookups |
| `network.tf` | VPC, subnet, Internet Gateway and routing |
| `security.tf` | Security Group and ingress/egress rules |
| `outputs.tf` | Infrastructure IDs and useful deployment outputs |
| `.gitignore` | Prevents state, plans, local variables and secrets from being committed |

---

## Terraform Workflow

The infrastructure lifecycle follows a standard Terraform workflow.

### Initialization

```bash
terraform init
```

### Formatting

```bash
terraform fmt
```

### Validation

```bash
terraform validate
```

### Execution Plan

```bash
terraform plan
```

### Saved Plan

```bash
terraform plan -out=tfplan
```

### Plan Inspection

```bash
terraform show tfplan
```

### Deployment

```bash
terraform apply tfplan
```

### Outputs

```bash
terraform output
```

### State Inspection

```bash
terraform state list
```

---

## Deployed Terraform Resources

The lab provisions the following AWS resources:

```text
aws_vpc.main

aws_subnet.public

aws_internet_gateway.main

aws_route_table.public

aws_route_table_association.public

aws_security_group.web

aws_vpc_security_group_ingress_rule.ssh_from_admin

aws_vpc_security_group_ingress_rule.http_from_internet

aws_vpc_security_group_egress_rule.all_outbound
```

Terraform also uses AWS data sources to retrieve information dynamically:

```text
data.aws_caller_identity.current

data.aws_availability_zones.available
```

---

## Dynamic AWS Data

The project avoids hardcoding the Availability Zone.

Terraform retrieves available zones dynamically:

```hcl
data "aws_availability_zones" "available" {
  state = "available"
}
```

The subnet then uses an available zone:

```hcl
availability_zone = data.aws_availability_zones.available.names[0]
```

---

## AWS CLI Verification

Infrastructure was independently verified using AWS CLI instead of relying only on Terraform output.

### Verify Active AWS Identity

```bash
aws sts get-caller-identity
```

This was used to confirm that Terraform operations were no longer executed with the AWS root account.

---

### Verify the VPC

```bash
aws ec2 describe-vpcs
```

The deployed VPC was verified for:

- VPC ID
- CIDR configuration
- Availability state
- Non-default VPC status

Expected characteristics:

```text
CIDR Block : 10.0.0.0/16
State      : available
IsDefault  : false
```

---

### Verify the Subnet

```bash
aws ec2 describe-subnets
```

The subnet was checked for:

- VPC association
- CIDR block
- Availability Zone
- Public IP assignment behavior
- Availability state

---

### Verify Route Tables

```bash
aws ec2 describe-route-tables
```

The route table contains:

```text
10.0.0.0/16 -> local

0.0.0.0/0 -> Internet Gateway
```

---

### Verify Security Groups

```bash
aws ec2 describe-security-groups
```

The expected ingress rules are:

```text
TCP 22 <- Administrator IPv4 /32

TCP 80 <- 0.0.0.0/0
```

---

## Troubleshooting and Lessons Learned

This project included real configuration and troubleshooting scenarios.

### 1. Root Identity Detected

During the first Terraform authentication test, the active AWS identity was detected as the AWS root account.

The issue was identified using:

```bash
aws sts get-caller-identity
```

The setup was corrected by:

1. Enabling MFA on the AWS root account
2. Creating a dedicated IAM identity
3. Moving Terraform operations away from root
4. Using a dedicated AWS CLI profile
5. Verifying the active identity before infrastructure deployment

This reinforced the importance of identity separation in CloudOps environments.

---

### 2. Credential Process Issue

An initial AWS CLI profile used a custom `credential_process` configuration.

Terraform failed to retrieve valid credentials from the external process.

The authentication setup was simplified by:

- Removing the unnecessary authentication chain
- Using a dedicated AWS CLI profile
- Using an authenticated temporary session
- Verifying the resulting IAM identity

This demonstrated the importance of keeping authentication flows simple and observable.

---

### 3. IPv6 Returned Instead of IPv4

The first public IP detection returned an IPv6 address:

```text
2a02:...
```

However, the Terraform SSH variable required an IPv4 `/32`.

The Terraform validation rule blocked the invalid configuration before deployment.

The public IP detection was then corrected to explicitly retrieve IPv4.

This demonstrated the value of validation rules as Infrastructure as Code guardrails.

---

### 4. Saved Terraform Plans

Instead of applying infrastructure changes immediately, execution plans were saved and reviewed first.

Example:

```bash
terraform plan -out=tfplan-security
```

Then inspected:

```bash
terraform show tfplan-security
```

And only then applied:

```bash
terraform apply tfplan-security
```

This creates a clearer separation between planning and deployment.

---

## Git Security

Local and potentially sensitive Terraform files are excluded from version control.

The `.gitignore` protects:

```text
.terraform/

*.tfstate
*.tfstate.*

*.tfvars
*.tfvars.json

*.tfplan
tfplan
tfplan-*

*.pem
*.key

.env
.env.*
```

The Terraform dependency lock file is intentionally committed:

```text
.terraform.lock.hcl
```

---

## Cost-Aware Scope

The lab intentionally remains lightweight.

The following resources are **not deployed**:

- EC2 instances
- NAT Gateway
- Elastic IP
- Load Balancer
- RDS database
- Managed Kubernetes cluster
- Managed NAT infrastructure

The objective is to demonstrate practical AWS networking, Terraform, IAM and security fundamentals without unnecessarily expanding the infrastructure scope.

---

## Technologies

- AWS
- Terraform
- Infrastructure as Code
- AWS CLI
- IAM
- Amazon VPC
- Security Groups
- PowerShell
- Git
- GitHub

---

## Skills Demonstrated

- Infrastructure as Code
- Terraform lifecycle management
- AWS networking fundamentals
- VPC architecture
- Subnet configuration
- Internet Gateway configuration
- Route Table management
- Security Group management
- CIDR validation
- IAM identity separation
- MFA security
- AWS CLI verification
- Infrastructure troubleshooting
- Git repository security
- Cost-aware cloud design

---

## Future Improvements

Potential future extensions of the lab:

- Custom least-privilege IAM policy
- Remote Terraform state
- State locking
- Private subnet architecture
- CI/CD pipeline for Terraform validation
- Static analysis with security tools
- Infrastructure documentation automation
- Controlled compute deployment

These improvements are intentionally not deployed in the current lightweight version of the lab.

---

## Author

**Vladimir Meltsov**

Student in **Systems, Networks & Cloud Computing** at ESGI Paris.

Focus areas:

- CloudOps
- Systems Administration
- Networking
- Cybersecurity
- AWS
- Terraform
- Infrastructure as Code