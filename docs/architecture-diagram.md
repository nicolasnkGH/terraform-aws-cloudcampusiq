# CloudCampusIQ - Architecture Diagram

## ASCII Diagram

```
                                    +----------------+
                                    |      Internet  |
                                    +-------+--------+
                                            |
                                            v
                                  +---------+---------+
                                  |   AWS WAF +       |
                                  |   Shield Advanced |
                                  +---------+---------+
                                            |
                                            v
                    +-------------------------------------+
                    |     CloudFront Distribution         |
                    |  (SSL/TLS Termination @ Edge)       |
                    |  d7av226b54xc6.cloudfront.net      |
                    +------------------+------------------+
                                       |
                           HTTPS Only|443
                                       v
                          +-----------+-----------+
                          |   Application         |
                          |   Load Balancer (ALB) |
                          |  sec-alb-1234567890   |
                          +-----------+-----------+
                                      /           \
                     HTTPS Traffic    /             \ HTTPS Traffic
                                    /               \
              +---------------------+                 +---------------------+
              |    Public Subnet A1 (us-east-1a)       |  Public Subnet A2 (us-east-1b)
              +---------------------------------------+-----------------------------+
              | NAT Gateway                          |  NAT Gateway                |
              | sec-nat-gw-a1                         |  sec-nat-gw-a2              |
              +---------------------------------------+-----------------------------+
              |                                     |                                 |
              v                                     v                                 v
              +---------------+           +---------------+           +---------------+
              | EC2 Instance 1|           | EC2 Instance 2|           | ELB Health    |
              | t2.micro      |<----------| t2.micro      |<----------|   Checks      |
              | (Auto Scaling) |           | (Auto Scaling) |           +---------------+
              | Apache/PHP    |           | Apache/PHP    |
              +-------+-------+           +-------+-------+
                      |                             |
                      | MySQL Connection            |
                      v                             |
              +-------+-----------------------------+------+
              |       Private Database Subnets             |
              |  +------------------------------------+    |
              |  |      RDS MySQL Multi-AZ            |    |
              |  |      db.t3.micro                   |    |
              |  |      cloudcampus-admin             |    |
              |  |      sec-rds-1234567890            |    |
              |  +------------------------------------+    |
              +--------------------------------------------+

                    +------------------+
                    |  S3 Bucket       |
                    |  course-materials|
                    |  cloudcampus-iq  |
                    |  (Private)       |
                    +--------+---------+
                             |
                      s3:GetObject/
                      s3:PutObject
                          via IAM Role


Key Components:
1. CloudFront CDN - Global edge caching for course materials, SSL termination
2. AWS WAF - Web application firewall protecting against SQL injection, XSS
3. ALB - Distributes traffic across EC2 instances in private subnets
4. NAT Gateways - Outbound internet access for EC2 (updates, APIs) without public IPs
5. EC2 Auto Scaling - Horizontal scaling 1-3 instances across AZs
6. RDS Multi-AZ - High availability MySQL with automatic failover
7. S3 Private Bucket - Secure storage for videos, PDFs, course materials

Security Layers:
[Internet] -> [WAF/CloudFront (Public)] -> [ALB (Public Subnet)] -> [EC2 (Private)] -> [RDS (Database)]
                              |                                              |
                        Security Group: 443                           Security Group: 3306
                        Only from CloudFront                        Only from EC2 SG

IAM Roles Applied:
- AmazonS3ReadOnlyAccess - S3 bucket read access for course materials
- AmazonSSMManagedInstanceCore - Systems Manager management (no SSH needed)
- CloudWatchAgentServerPolicy - Metrics and logging to CloudWatch
- Custom S3 upload policy - Write access for syllabus updates

Monitoring:
+------------------+     +------------------+
|  CloudWatch      |     |  AWS Budgets     |
+------------------+     +------------------+
- CPU >70% for 5min |    | $10.00 threshold |
- ALB Health Checks |   | Current: ~$4/mo  |
- Memory/Disk I/O   |   | Email alerts     |
+------------------+     +------------------+
```

## Architecture Layers

### Layer 1: Edge & CDN
- **AWS CloudFront** - Global content delivery network
- **AWS WAF** - Web Application Firewall
- **ACM Certificate** - SSL/TLS for HTTPS

### Layer 2: Load Balancing
- **Application Load Balancer (ALB)** - HTTP/HTTPS traffic distribution
- **Security Group**: Port 443 from CloudFront, Port 80 health checks

### Layer 3: Compute
- **EC2 Auto Scaling Group** - 1-3 instances across AZs
- **Amazon Linux 2023** with Apache/PHP
- **IAM Role**: `CloudCampusIQ-EC2-Role` with least privilege

### Layer 4: Storage
- **S3 Bucket** (Private) - Course materials storage
- Lifecycle policies for cost optimization

### Layer 5: Database
- **RDS MySQL Multi-AZ** - High availability
- **Security Group**: Port 3306 from EC2 security group only

## Network Flow

1. User -> Internet
2. Internet -> CloudFront (Edge Cache) + WAF Protection
3. CloudFront -> ALB (HTTPS:443)
4. ALB -> EC2 Instance (HTTP:80) via health check
5. EC2 -> S3 (via IAM Role for course materials)
6. EC2 -> RDS MySQL (port 3306 for application data)

## Compliance Alignment

| Requirement | Implementation |
|-------------|----------------|
| SOC 2 Type II | IAM roles, encryption, audit logging |
| GDPR | Data isolation, access control, encryption |
| FERPA | Private subnets, S3 block public access |
