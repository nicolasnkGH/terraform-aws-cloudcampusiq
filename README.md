# CloudCampusIQ - AWS Infrastructure as Code

> **Author:** Nicolas Teixeira
> **University:** Western Governors University (WGU D782)
> **Date:** March 2026

## Overview

This project implements a production-ready, multi-tier cloud architecture for CloudCampusIQ - an online learning platform. The infrastructure is designed using Infrastructure as Code (IaC) principles with Terraform and AWS CloudFormation templates.

## Architecture

```
                                    Internet
                                        |
                                        v
                            +---------------------+
                            |   AWS WAF           |
                            |   CloudFront CDN    |
                            +---------------------+
                                        |
                                        v
                            +---------------------+
                            | Application Load    |
                            | Balancer (ALB)      |
                            +---------------------+
                                        |
                    +-------------------+-------------------+
                    |                                       |
          [Public Subnet 1]                       [Public Subnet 2]
                    |                                       |
                    v                                       v
            +---------------+                       +---------------+
            |  NAT Gateway  |                       |  NAT Gateway  |
            +---------------+                       +---------------+
                    |                                       |
                    v                                       v
          +-----------------------------------------------+
          |           Private Subnets                     |
          |   +----------------+     +----------------+   |
          |   | EC2 Instance 1 |     | EC2 Instance 2 |   |
          |   | (Auto Scaling) |<--->| (Auto Scaling) |   |
          |   +----------------+     +----------------+   |
          |         |                           |        |
          |         v                           v        |
          |   +------------------------------------+     |
          |   | RDS MySQL (Multi-AZ, High Avail)   |     |
          |   +------------------------------------+     |
          |                                                 |
          +------------------ S3 Bucket --------------------+
                   (Course Materials - Private)
```

## Components

| Component | Description | Purpose |
|-----------|-------------|---------|
| **VPC** | 10.0.0.0/16 with public/private subnets | Network isolation and segmentation |
| **Internet Gateway** | Enables internet access | Public subnet connectivity |
| **NAT Gateway** | Outbound internet for private subnets | EC2 updates/API calls without public exposure |
| **Application Load Balancer** | Distributes traffic across instances | Horizontal scaling and health checks |
| **Auto Scaling Group** | 1-3 EC2 instances across AZs | Automatic scaling based on demand |
| **RDS (Multi-AZ)** | MySQL with automatic failover | High availability database |
| **S3 Bucket** | Private bucket for course materials | Secure storage for videos, PDFs |
| **CloudWatch Alarms** | CPU >70% triggers scaling | Performance monitoring |

## Security Features

- **IAM Roles:** Least privilege access (EC2 instances use roles, not credentials)
- **Security Groups:** Layered defense (ALB → EC2 → RDS isolation)
- **Private Subnets:** Database and application tier not publicly accessible
- **S3 Block Public Access:** Course materials only accessible via IAM policies
- **Encryption at Rest:** S3 and RDS encrypted with AWS-managed keys
- **AWS WAF:** Web application firewall for common attacks (SQL injection, XSS)

## Cost Optimization

- **Free Tier Resources:** t2.micro instances, db.t3.micro (RDS)
- **S3 Lifecycle Policies:** Auto-transition to cheaper storage tiers:
  - 90 days inactivity → S3 Standard-IA
  - 1 year → S3 Glacier archival
  - 7 years → Automatic deletion
- **Estimated Monthly Cost:** ~$4.18 (with Free Tier eligibility)

## Prerequisites

1. AWS Account with appropriate permissions
2. AWS CLI configured (`aws configure`)
3. Terraform 1.0+ installed
4. Git cloned to local machine

## Quick Start

### Option A: Using Terraform (Recommended)

```bash
# 1. Navigate to the project directory
cd terraform-aws-cloudcampusiq

# 2. Initialize Terraform
terraform init

# 3. Review variables
cat variables.tf

# 4. Run terraform plan to preview changes
terraform plan -out=tfplan

# 5. Apply the infrastructure
terraform apply tfplan

# 6. View outputs (ALB DNS, S3 bucket name, etc.)
terraform output
```

### Option B: Using AWS CloudFormation

```bash
# Upload template to S3 first, then create stack:
aws cloudformation deploy \
  --template-file cloudformation.yaml \
  --stack-name cloudcampusiq \
  --capabilities CAPABILITY_NAMED_IAM
```

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `AWS_REGION` | us-east-1 | AWS region for deployment |
| `ENVIRONMENT` | dev | Environment (dev, staging, prod) |
| `INSTANCE_TYPE` | t2.micro | EC2 instance type |

### S3 Bucket Lifecycle Policy

The S3 bucket is configured with automatic transitions:

```
Day 0 - 89   : S3 Standard
Day 90 - 364 : S3 Standard-IA (Infrequent Access)
Day 365+     : S3 Glacier (Archival)
Day 2555+    : Delete
```

## Monitoring

### CloudWatch Alarms

| Metric | Threshold | Action |
|--------|-----------|--------|
| CPU Utilization | >70% for 5 min | Trigger Auto Scaling |
| ALB Health Checks | Unhealthy instances | Remove from rotation |
| Budget Alerts | $10/month | Email notification |

## Accessing the Application

After deployment, the application will be accessible via:

- **ALB URL:** `http://<alb-dns-name>.elb.amazonaws.com`
- **CloudFront (Optional):** Configure CloudFront distribution pointing to ALB

To test EC2 instance identity verification:

```bash
curl http://169.254.169.254/latest/meta-data/instance-id
```

## Troubleshooting

### Common Issues

1. **EC2 instances not registering with ALB:**
   - Check security group allows HTTP from ALB
   - Verify user data script installed Apache correctly
   - Check ALB target group health status

2. **Cannot access S3 from EC2:**
   - Verify IAM role attached to instance
   - Check S3 bucket policy allows the role
   - Confirm bucket name matches variable

3. **RDS connection refused:**
   - Verify security group allows MySQL (3306) from EC2 SG
   - Ensure RDS is in private subnets with valid subnet group

## Cleanup

To avoid ongoing charges:

```bash
# 1. Destroy Terraform resources
terraform destroy -auto-approve

# Or for CloudFormation:
aws cloudformation delete-stack --stack-name cloudcampusiq
```

## File Structure

```
terraform-aws-cloudcampusiq/
├── main.tf                    # Root Terraform configuration
├── variables.tf               # Input variables
├── cloudformation.yaml        # AWS CloudFormation template
├── modules/
│   ├── vpc/                   # VPC networking module
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── iam/                   # IAM roles and S3 module
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── ec2/                   # EC2 Auto Scaling module
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── rds/                   # RDS database module
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
├── .gitignore                 # Git ignore rules
└── README.md                  # This file
```

## References

- [AWS WAF Documentation](https://aws.amazon.com/documentation-overview/waf/)
- [Amazon CloudFront](https://aws.amazon.com/cloudfront/)
- [Amazon EC2 Auto Scaling](https://aws.amazon.com/ec2/)
- [Amazon RDS MySQL](https://aws.amazon.com/rds/mysql/)
- [Amazon S3 Pricing & Lifecycle](https://aws.amazon.com/s3/pricing/)

## License

This project is created for educational purposes (WGU D782 Network Architecture and Cloud Computing).
