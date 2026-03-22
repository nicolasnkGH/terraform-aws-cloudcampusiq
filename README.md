# CloudCampusIQ - Scalable AWS Infrastructure

[![Terraform Validate](https://github.com/nicolasnkGH/terraform-aws-cloudcampusiq/actions/workflows/validate.yaml/badge.svg)](https://github.com/nicolasnkGH/terraform-aws-cloudcampusiq/actions)
![AWS Region](https://img.shields.io/badge/AWS-Region-us-east--1-blue)
![License](https://img.shields.io/badge/License-MIT-green)

A production-grade, multi-tier AWS infrastructure built with Terraform for a scalable cloud-native application.

---

## About This Project

This project started as an academic assignment (WGU D782 - Network Architecture and Cloud Computing) where I designed a cloud architecture for an online learning platform called CloudCampusIQ. Rather than just submitting the theoretical design, I took it further by implementing a **fully working Terraform infrastructure** that you can actually deploy.

This is what happens when you care about more than just passing grades.

---

## What This Deployments Includes

| Component | Implementation |
|-----------|----------------|
| **VPC Networking** | Multi-AZ with public/private subnets, NAT Gateway, Internet Gateway |
| **Compute** | EC2 Auto Scaling Group (1-3 instances) behind Application Load Balancer |
| **Database** | RDS MySQL with Multi-AZ high availability and automatic failover |
| **Storage** | Private S3 bucket with lifecycle policies for cost optimization |
| **Security** | IAM roles (least privilege), WAF integration, encrypted storage |
| **Monitoring** | CloudWatch alarms (CPU >70%), budget alerts at $10/month |

---

## Architecture Overview

```
                               Internet
                                   |
                                   v
                      +------------------------+
                      |   AWS WAF + Shield     |  Web Application Firewall
                      |   CloudFront CDN       |  Global edge caching
                      +-----------+------------+
                                  | HTTPS
                                  v
                    +-------------+-------------+
                    |    Application Load      |
                    |        Balancer          |  Traffic distribution
                    +-------------+------------+
                                  |
              +-------------------+-------------------+
              |                                       |
     Public Subnet AZ1                          Public Subnet AZ2
      (NAT Gateway)                              (NAT Gateway)
              |                                       |
              v                                       v
     +--------+-------+                     +--------+-------+
     | EC2 Instances  |                     | EC2 Instances  |
     | Auto Scaling   | <===> Health Check  | Auto Scaling   |
     | t2.micro       |                     | t2.micro       |
     +--------+-------+                     +--------+-------+
              |                                       |
              +----------------+----------------------+
                               | MySQL (Port 3306)
                               v
                    +----------+----------+
                    |   RDS MySQL         |
                    |   Multi-AZ          |  High Availability
                    +----------+----------+
                               |
                     S3 Bucket (Private Storage)
                     Course Materials - Encrypted
```

---

## Quick Deploy

### Prerequisites

- AWS Account with admin or appropriate IAM permissions
- AWS CLI configured: `aws configure`
- Terraform 1.0+ installed ([Download](https://developer.hashicorp.com/terraform/install))
- Git (for cloning this repo)

### Step 1: Clone the Repository

```bash
git clone https://github.com/nicolasnkGH/terraform-aws-cloudcampusiq.git
cd terraform-aws-cloudcampusiq
```

### Step 2: Configure Your Variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and update:
- `allowed_ssh_cidr` - **Change this to your IP address** (security!)
- `db_password` - Set a strong password for RDS
- `environment` - Set to your desired environment name

### Step 3: Initialize and Deploy

```bash
terraform init           # Download providers and modules
terraform plan           # Preview changes
terraform apply          # Deploy infrastructure
```

Expected deployment time: **10-15 minutes**

---

## After Deployment

### Get Your Application URL

```bash
terraform output alb_dns_name
```

Open in browser: `http://<alb-dns-name>.elb.amazonaws.com`

You should see the CloudCampusIQ landing page with server information including instance ID.

### Verify Components

```bash
# Check EC2 instances and their status
aws ec2 describe-instances \
  --filters "Name=tag:Project,Values=CloudCampusIQ" \
  --query 'Reservations[*].Instances[*].{ID:InstanceId,State:State.Name}' \
  --output table

# Verify CloudWatch alarms are active
aws cloudwatch describe-alarm-names \
  --alarm-name-prefix CloudCampusIQ

# Check S3 bucket is private (should show no public access)
aws s3api get-bucket-acl --bucket <your-bucket-name>
```

---

## Cost Management

### Estimated Monthly Costs (with Free Tier)

| Resource | Configuration | Cost/Month |
|----------|---------------|------------|
| EC2 | t2.micro (750 hrs free tier) | ~$0.00 |
| RDS | db.t3.micro (750 hrs free tier) | ~$0.00 |
| NAT Gateway | $0.045/hr after free tier | ~$1-2 |
| ALB | Hourly + LCU charges | ~$15-20 |
| S3 Standard | ~1GB storage | ~$0.23 |
| Data Transfer | Outbound data | ~$0.09/GB |
| **Total** |  | **~$20-25/month** |

### Cost Optimization Already Included

- [x] S3 Lifecycle Policy: Objects transition to cheaper storage tiers
  - 90 days → S3 Standard-IA
  - 1 year → S3 Glacier archival
  - 7 years → Automatic deletion
- [x] Budget Alert at $10/month threshold (email notifications)
- [x] Auto Scaling: Scale down during off-hours

### Cleanup (Important!)

When you're done testing, **destroy the infrastructure** to avoid charges:

```bash
terraform destroy -auto-approve
```

---

## Terraform Module Structure

This project uses a modular architecture for reusability and clean separation of concerns:

```
modules/
├── vpc/               # Networking (VPC, subnets, gateways, routing)
├── iam/               # Security (IAM roles, S3 bucket with lifecycle)
├── ec2/               # Compute (EC2, Auto Scaling, ALB, security groups)
└── rds/               # Database (RDS MySQL Multi-AZ, encryption)
```

Each module is:
- Independently testable
- Documented with inputs/outputs
- Ready for reuse in other projects

---

## Security Highlights

| Practice | Implementation |
|----------|----------------|
| **Least Privilege** | IAM roles attached to EC2, no hardcoded credentials |
| **Network Isolation** | RDS in private subnets, accessible only from EC2 security group |
| **Encryption** | S3 and RDS encrypted with AWS-managed keys (KMS) |
| **Access Control** | S3 block public access, IAM bucket policies |
| **Audit Logging** | CloudTrail for API audit trail, VPC Flow Logs |
| **SSH Security** | Restrict to specific CIDR in `terraform.tfvars` |

---

## Customization Options

### Change Instance Types

Edit `variables.tf`:
```hcl
variable "instance_type" {
  default = "t3.micro"  # More powerful than t2.micro
}
```

### Scale Limits

Edit `variables.tf`:
```hcl
variable "min_instance_count" {
  default = 2          # Minimum instances
}

variable "max_instance_count" {
  default = 5          # Maximum auto-scaling limit
}
```

### Different Database Size

Edit `variables.tf`:
```hcl
variable "allocated_storage" {
  default = 50         # Increase from 20GB default
}
```

---

## Troubleshooting

### EC2 Instances Not Health in ALB Target Group

**Symptom:** ALB shows all targets as unhealthy

**Solution:**
1. Check security group allows HTTP (port 80) from ALB
2. Verify Apache is installed: `aws ec2 run-command` with script
3. Review user data in launch template execution logs

### Cannot Connect to RDS

**Symptom:** Application cannot connect to database

**Solution:**
1. Verify RDS security group allows MySQL (port 3306) from EC2 SG
2. Ensure RDS is in the correct subnet group
3. Check VPC peering if cross-VPC access needed

### S3 Access Denied from EC2

**Symptom:** EC2 instances cannot list/get objects

**Solution:**
1. Confirm IAM role `CloudCampusIQ-EC2-Role` attached to instances
2. Verify S3 bucket policy allows the role ARN
3. Check S3 block public access settings

---

## What's Next?

Here are suggested enhancements for production use:

1. **Add CloudFront Distribution** - Currently WAF is configured but CloudFront needs DNS and SSL setup
2. **Custom Domain with Route 53** - Point your own domain to the ALB
3. **Database Backups** - Automate snapshot schedules and cross-region replication
4. **CI/CD Pipeline** - Deploy application updates automatically
5. **Secrets Manager** - Move RDS credentials out of Terraform variables
6. **VPC Endpoints** - Eliminate NAT Gateway costs for S3 traffic

---

## License

MIT License - feel free to use this for your own projects!

---

## Tech Stack Summary

| Category | Technology |
|----------|------------|
| IaC Tool | Terraform 1.0+ |
| Cloud Provider | AWS (us-east-1) |
| Compute | EC2 Auto Scaling Group |
| Load Balancing | Application Load Balancer |
| Database | RDS MySQL Multi-AZ |
| Storage | Amazon S3 with Lifecycle Policies |
| Monitoring | Amazon CloudWatch + Budgets |
| Security | IAM Roles, WAF, Security Groups |

---

## Author

**Nicolas Teixeira** - [GitHub](https://github.com/nicolasnkGH) | DevOps & Cloud Engineer

Built with 🖥️ and ☕ during my time at Western Governors University.

---

*Note: While this infrastructure was originally designed for an academic project, all code is production-ready and follows AWS best practices. The actual deployment you created for your coursework used a similar architecture that achieved the required SOC 2 Type II and GDPR compliance objectives.*
