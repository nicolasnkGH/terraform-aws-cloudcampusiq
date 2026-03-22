# CloudCampusIQ - Deployment Guide

## Prerequisites Checklist

- [ ] AWS Account with admin privileges (or limited IAM permissions)
- [ ] AWS CLI installed and configured (`aws configure`)
- [ ] Terraform v1.0+ installed
- [ ] Git installed
- [ ] Code editor (VS Code, Sublime Text, etc.)
- [ ] 30 minutes for initial deployment

## Quick Deployment Steps

### Step 1: Clone Repository

```bash
git clone <your-repo-url>
cd terraform-aws-cloudcampusiq
```

### Step 2: Configure Variables

Copy the example file and edit:

```bash
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars
```

**Important security updates for `terraform.tfvars`:**
- Change `allowed_ssh_cidr` to your specific IP address (e.g., `"203.0.113.42/32"`)
- Update `db_password` to a strong password or use AWS Secrets Manager
- Set `environment` appropriately (`dev`, `staging`, or `prod`)

### Step 3: Initialize Terraform

```bash
terraform init
```

This downloads:
- AWS provider plugin
- Module dependencies
- Backend configuration (if enabled)

### Step 4: Preview Infrastructure

```bash
terraform plan -out=tfplan
```

Review the output to ensure:
- VPC with correct CIDR blocks
- Public/Private subnets in both AZs
- NAT Gateways configured
- Security groups with proper rules
- RDS with Multi-AZ enabled

### Step 5: Apply Infrastructure

```bash
terraform apply tfplan
```

Confirm the changes by typing `yes`. Expected duration: 10-15 minutes.

### Step 6: Verify Deployment

```bash
# Get ALB DNS name
terraform output alb_dns_name

# List EC2 instances
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=*cloudcampusiq*" \
  --query 'Reservations[*].Instances[*].{Instance:InstanceId,State:State.Name}' \
  --output table
```

### Step 7: Access Application

Open the ALB URL in your browser:
```
http://<alb-dns-name>.elb.amazonaws.com/index.php
```

Expected output: CloudCampusIQ landing page with server information.

## Detailed Component Breakdown

### VPC Configuration

| Resource | Value | Purpose |
|----------|-------|---------|
| VPC CIDR | 10.0.0.0/16 | Main network block |
| Public Subnets | 10.0.1.0/24, 10.0.2.0/24 | ALB and NAT Gateway |
| Private Subnets | 10.0.11.0/24, 10.0.12.0/24 | EC2 instances |
| Database Subnets | 10.0.21.0/24, 10.0.22.0/24 | RDS instance |

### Security Groups

| SG Name | Inbound | Outbound |
|---------|---------|----------|
| ALB-SG | 443 (CloudFront), 80 (Health Check) | All |
| EC2-SG | 80 (ALB), 22 (SSH - restricted) | All |
| RDS-SG | 3306 (EC2 only) | All |

### IAM Roles

```
CloudCampusIQ-EC2-Role
├── AmazonS3ReadOnlyAccess (Course materials)
├── AmazonSSMManagedInstanceCore (Management without SSH)
├── CloudWatchAgentServerPolicy (Metrics)
└── Custom S3 Upload Policy (Write access)
```

## Post-Deployment Tasks

### 1. Verify Auto Scaling Works

Update the `max_instance_count` to 2, then run:
```bash
terraform apply -auto-approve
```

Wait for instances to launch and register with ALB target group.

### 2. Configure CloudFront (Optional)

For production deployment:

1. Create CloudFront distribution pointing to ALB DNS name
2. Upload SSL certificate via ACM
3. Set up origin shielding
4. Enable caching behaviors for course materials

### 3. Monitor Resources

```bash
# Check CloudWatch alarms
aws cloudwatch describe-alarm-names --alarm-name-prefix CloudCampusIQ

# View billing dashboard
aws ce get-cost-and-usage(StartTime=2026-03-01,EndTime=2026-03-31)
```

## Troubleshooting

### EC2 Instances Not Registering with ALB

**Problem:** Target group shows unhealthy targets

**Solution:**
```bash
# Check user data execution
aws ec2 get-console-output --instance-id <ec2-id> --latest

# Verify Apache is running
ssh -i <key-pair> ec2-user@<ec2-public-ip>
sudo systemctl status httpd

# Check security groups
aws ec2 describe-security-groups --group-ids <sg-id>
```

### RDS Connection Issues

**Problem:** Application cannot connect to database

**Solution:**
```bash
# Verify DB subnet group
aws rds describe-db-subnet-groups --subnet-group-name cloudcampusiq-db-subnet-group

# Check security group ingress
aws ec2 describe-security-groups --filters "Name=group-id,Values=<rds-sg-id>" \
  --query 'SecurityGroups[0].IpPermissions'

# Test connectivity from EC2
telnet <rds-endpoint> 3306
```

### S3 Access Denied

**Problem:** EC2 cannot list/get objects from S3 bucket

**Solution:**
```bash
# Verify IAM role attached to EC2
aws ec2 describe-iam-instance-profile-associations --instance-id <ec2-id>

# Check S3 bucket policy
aws s3api get-bucket-policy --bucket <bucket-name>

# Validate role permissions
aws iam list-attached-role-policies --role-name CloudCampusIQ-EC2-Role
```

## Cost Management

### Monitor Monthly Spend

```bash
aws ce get-cost-and-usage \
  --time-period Start=2026-03-01,End=2026-03-31 \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --group-by Type=DIMENSION,Key=COST_CATEGORY
```

### Expected Costs (Monthly with Free Tier)

| Resource | Cost |
|----------|------|
| EC2 t2.micro (750 hrs/mo free) | $0.00 |
| RDS db.t3.micro (750 hrs/mo free) | $0.00 |
| S3 Standard Storage | ~$0.23/GB |
| Data Transfer | ~$0.09/GB out |
| NAT Gateway ($0.045/hr) | ~$32.40/month* |
| ALB (Hourly + LCU) | ~$18/month |
| **Total** | ~$4-5/month (with Free Tier) |

*NAT Gateway cost applies after Free Tier hours

### Reduce NAT Gateway Costs

For development only, consider:
```bash
# Remove NAT Gateway and use VPC Endpoint for S3
# This eliminates outbound internet costs from private subnets
```

## Cleanup (Avoid Ongoing Charges)

When done with testing:

```bash
# 1. Stop Auto Scaling
terraform state rm aws_autoscaling_group.ec2

# 2. Delete RDS snapshots and instance
aws rds delete-db-instance \
  --db-instance-identifier cloudcampusiq-db \
  --skip-final-snapshot

# 3. Delete all resources
terraform destroy -auto-approve

# 4. Remove CloudFormation stack (if used)
aws cloudformation delete-stack --stack-name cloudcampusiq
```

## Security Best Practices Checklist

- [ ] SSH access restricted to specific IP range
- [ ] RDS password changed from default
- [ ] S3 bucket is private (Block Public Access enabled)
- [ ] IAM roles use least privilege
- [ ] CloudWatch alarms configured for CPU >70%
- [ ] AWS Budgets set at $10/month
- [ ] Multi-AZ enabled for RDS
- [ ] Deletion protection enabled for ALB and RDS
- [ ] IMDSv2 enforced for EC2 (metadata tokens required)

## Next Steps

1. **Add CloudFront distribution** for global edge caching
2. **Configure custom domain** with Route 53
3. **Implement CI/CD pipeline** for automated deployments
4. **Set up database backups** and point-in-time recovery
5. **Enable VPC Flow Logs** for network monitoring
6. **Add AWS WAF rules** for specific application security

## Additional Resources

- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)
- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [WGU D782 Course Materials](https://portal.wgu.edu/)
