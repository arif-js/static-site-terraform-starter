# AWS Static Website with Terraform and GitHub Actions CI/CD

[![Terraform](https://img.shields.io/badge/Terraform-1.9.5-623CE4?style=flat&logo=terraform)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-S3%20%7C%20CloudFront-FF9900?style=flat&logo=amazon-aws)](https://aws.amazon.com/)
[![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-CI%2FCD-2088FF?style=flat&logo=github-actions)](https://github.com/features/actions)
[![Security](https://img.shields.io/badge/Security-Enhanced-green?style=flat&logo=shield)](https://github.com/)

A production-ready Infrastructure as Code (IaC) solution for deploying secure static websites using AWS S3, CloudFront CDN, and automated GitHub Actions CI/CD pipeline.

## 🏗️ Architecture Overview

This solution deploys a highly available, secure, and cost-effective static website with:

```mermaid
graph TB
    A[GitHub Repository] --> B[GitHub Actions CI/CD]
    B --> C[Terraform State S3 Bucket]
    B --> D[AWS S3 Website Bucket]
    D --> E[CloudFront Distribution]
    E --> F[Global Edge Locations]
    F --> G[End Users Worldwide]
    
    H[Security Headers] --> E
    I[SSL/TLS Certificate] --> E
    J[Origin Access Control] --> D
```

### AWS Resources Created

- **S3 Bucket**: Encrypted storage for static website files with versioning
- **CloudFront Distribution**: Global CDN with security headers and HTTPS enforcement
- **Origin Access Control (OAC)**: Secure access between CloudFront and S3
- **Security Policies**: Least-privilege IAM and bucket policies

## 🚀 Quick Start

### Prerequisites

- AWS Account with appropriate IAM permissions
- GitHub account
- Domain name (optional, for custom domains)

### 1. Fork This Repository

Click the "Fork" button or clone this repository:

```bash
git clone https://github.com/YOUR-USERNAME/terraform-aws-static-website.git
cd terraform-aws-static-website
```

### 2. Create Terraform State Bucket

Create an S3 bucket for storing Terraform state:

```bash
# Replace 'your-unique-state-bucket-name' with your chosen bucket name
aws s3api create-bucket \
  --bucket your-unique-state-bucket-name \
  --region us-east-1

aws s3api put-bucket-versioning \
  --bucket your-unique-state-bucket-name \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption \
  --bucket your-unique-state-bucket-name \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      },
      "BucketKeyEnabled": true
    }]
  }'
```

### 3. Configure GitHub Secrets

Navigate to your repository → **Settings** → **Secrets and variables** → **Actions**

#### Required Secrets:

| Secret Name | Description | Example |
|-------------|-------------|---------|
| `AWS_ACCESS_KEY_ID` | AWS IAM access key | `AKIA...` |
| `AWS_SECRET_ACCESS_KEY` | AWS IAM secret key | `wJalr...` |
| `TF_STATE_BUCKET` | S3 bucket for Terraform state | `your-unique-state-bucket-name` |

#### Optional Secrets:

| Secret Name | Description |
|-------------|-------------|
| `SLACK_WEBHOOK_URL` | Slack webhook for deployment notifications |

#### Required Variables:

| Variable Name | Description | Default | Example |
|---------------|-------------|---------|---------|
| `BUCKET_NAME` | Unique S3 bucket name for website | `my-static-website-bucket-change-me` | `my-company-website` |
| `AWS_REGION` | AWS deployment region | `us-east-1` | `eu-west-1` |
| `PROJECT_NAME` | Project identifier | `static-website` | `my-portfolio` |
| `ENVIRONMENT` | Environment name | `prod` | `dev`, `staging`, `prod` |

#### Optional Variables:

| Variable Name | Description | Default |
|---------------|-------------|---------|
| `SLACK_CHANNEL` | Slack channel for notifications | `#deployments` |
| `TF_STATE_KEY` | Terraform state file key | `static-website/terraform.tfstate` |

### 4. Customize Your Website

Replace the placeholder files with your content:

- **`index.html`** - Your homepage
- **`error.html`** - Custom error page

### 5. Deploy Your Website

Push to the `main` branch to trigger deployment:

```bash
git add .
git commit -m "Deploy my static website"
git push origin main
```

The GitHub Actions workflow will:
1. ✅ Validate Terraform configuration
2. 🔍 Run security scanning with tfsec
3. 📋 Generate deployment plan
4. 🚀 Deploy infrastructure
5. 📢 Send Slack notifications (if configured)

### 6. Access Your Website

After successful deployment, find your website URL in:
- GitHub Actions logs (workflow outputs)
- AWS CloudFront console
- Slack notification (if configured)

## 🔧 Configuration Options

### Environment Variables

Customize deployment by setting repository variables:

```hcl
# terraform.tfvars (for local testing)
bucket_name    = "my-company-website-prod"
region         = "us-east-1"
environment    = "prod"
project_name   = "company-website"
enable_cloudfront = true
```

### Advanced Configuration

Edit `variables.tf` for additional customization:

- **Security headers** configuration
- **Cache behavior** settings
- **Geographic restrictions**
- **Custom error pages**

## 🔒 Security Features

### Built-in Security

- ✅ **HTTPS Enforcement** - All traffic redirected to HTTPS
- ✅ **Security Headers** - HSTS, X-Content-Type-Options, X-Frame-Options
- ✅ **Origin Access Control** - Direct S3 access blocked
- ✅ **State Encryption** - Terraform state encrypted at rest
- ✅ **Least Privilege** - Minimal required permissions
- ✅ **Resource Tagging** - Full resource tracking

### Security Scanning

The pipeline includes automated security scanning:
- **tfsec** - Terraform security analysis
- **Dependency scanning** - GitHub Dependabot
- **Secret scanning** - Prevents credential commits

### Security Considerations

⚠️ **Before Making Repository Public:**

1. **Never commit state files** - `.tfstate` files contain sensitive data
2. **Use unique bucket names** - Avoid personal identifiers
3. **Rotate credentials** - Regularly update AWS access keys
4. **Review permissions** - Use least-privilege IAM policies
5. **Enable logging** - CloudTrail and S3 access logs
6. **Set up monitoring** - CloudWatch alarms for unusual activity

## 🏢 Production Recommendations

### Custom Domain Setup

1. **Purchase domain** in Route 53 or external registrar
2. **Create SSL certificate** in AWS Certificate Manager
3. **Configure CNAME** records pointing to CloudFront
4. **Update CloudFront** distribution with custom domain

### Enhanced Security

```hcl
# Additional security configurations
variable "allowed_countries" {
  description = "Allowed countries for geo-restriction"
  type        = list(string)
  default     = ["US", "CA", "GB"]  # Customize as needed
}

variable "web_acl_arn" {
  description = "AWS WAF Web ACL ARN for additional protection"
  type        = string
  default     = null
}
```

### Monitoring and Logging

- **CloudWatch** - Monitor CloudFront metrics
- **S3 Access Logs** - Track bucket access
- **CloudTrail** - API call auditing
- **AWS Config** - Resource compliance monitoring

## 🔄 CI/CD Pipeline

### Workflow Stages

1. **Validate** - Format checking, validation, security scanning
2. **Plan** - Generate and review Terraform plan
3. **Deploy** - Apply changes to infrastructure
4. **Notify** - Send deployment status via Slack

### Branch Protection

Recommended GitHub branch protection rules:

- ✅ Require pull request reviews
- ✅ Require status checks to pass
- ✅ Require branches to be up to date
- ✅ Restrict pushes to main branch

### Environment Management

The pipeline supports multiple environments:

```yaml
# .github/workflows/terraform.yml
deploy-dev:
  if: github.ref == 'refs/heads/develop'
  environment: development

deploy-prod:
  if: github.ref == 'refs/heads/main'
  environment: production
```

## 📊 Cost Optimization

### AWS Free Tier

This solution utilizes AWS Free Tier resources:
- **S3**: 5GB storage, 20,000 GET requests
- **CloudFront**: 1TB data transfer, 10M requests
- **Route 53**: $0.50/month per hosted zone (if using custom domain)

### Cost Monitoring

Set up AWS Budgets and Cost Alerts:

```bash
aws budgets create-budget \
  --account-id YOUR-ACCOUNT-ID \
  --budget '{
    "BudgetName": "StaticWebsiteBudget",
    "BudgetLimit": {
      "Amount": "10",
      "Unit": "USD"
    },
    "TimeUnit": "MONTHLY",
    "BudgetType": "COST"
  }'
```

## 🛠️ Local Development

### Prerequisites

- Terraform >= 1.3.0
- AWS CLI configured
- Valid AWS credentials

### Local Commands

```bash
# Initialize Terraform
terraform init -backend-config="bucket=your-state-bucket"

# Validate configuration
terraform validate

# Plan changes
terraform plan -var="bucket_name=my-test-bucket"

# Apply changes
terraform apply -var="bucket_name=my-test-bucket"

# Destroy resources (cleanup)
terraform destroy
```

### Testing Changes

Use Terraform workspaces for isolated testing:

```bash
# Create test workspace
terraform workspace new testing

# Deploy to test workspace
terraform apply -var="environment=test"

# Switch back to default
terraform workspace select default
```

## 🔧 Troubleshooting

### Common Issues

**Issue**: `BucketAlreadyExists` error
```bash
# Solution: Choose a globally unique bucket name
# S3 bucket names must be unique across all AWS accounts
```

**Issue**: CloudFront distribution takes long to deploy
```bash
# Expected: CloudFront deployments take 10-15 minutes
# This is normal AWS behavior for global distribution
```

**Issue**: Terraform state locked
```bash
# Solution: Force unlock (use carefully)
terraform force-unlock LOCK_ID
```

### Debug Mode

Enable detailed Terraform logging:

```bash
export TF_LOG=DEBUG
export TF_LOG_PATH=terraform.log
terraform plan
```

### Getting Help

- 📖 [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- 🏗️ [AWS S3 Static Website Hosting Guide](https://docs.aws.amazon.com/AmazonS3/latest/userguide/WebsiteHosting.html)
- ⚡ [CloudFront Distribution Configuration](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/distribution-web.html)

## 📄 Project Structure

```
.
├── .github/
│   └── workflows/
│       └── terraform.yml           # CI/CD pipeline
├── main.tf                         # Main Terraform configuration
├── variables.tf                    # Input variables and validation
├── outputs.tf                      # Output values
├── .gitignore                      # Git ignore patterns
├── index.html                      # Website homepage
├── error.html                      # Error page
└── README.md                       # This documentation
```

## 📝 IAM Permissions

### Minimum Required Permissions

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:CreateBucket",
        "s3:DeleteBucket",
        "s3:GetBucket*",
        "s3:ListBucket",
        "s3:PutBucket*",
        "s3:DeleteObject",
        "s3:GetObject",
        "s3:PutObject",
        "cloudfront:CreateDistribution",
        "cloudfront:DeleteDistribution",
        "cloudfront:GetDistribution",
        "cloudfront:GetDistributionConfig",
        "cloudfront:ListDistributions",
        "cloudfront:UpdateDistribution",
        "cloudfront:CreateOriginAccessControl",
        "cloudfront:DeleteOriginAccessControl",
        "cloudfront:GetOriginAccessControl",
        "cloudfront:UpdateOriginAccessControl",
        "cloudfront:CreateResponseHeadersPolicy",
        "cloudfront:DeleteResponseHeadersPolicy",
        "cloudfront:GetResponseHeadersPolicy",
        "cloudfront:UpdateResponseHeadersPolicy"
      ],
      "Resource": "*"
    }
  ]
}
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Code Style

- Follow Terraform best practices
- Use meaningful resource names
- Add comments for complex configurations
- Include validation for variables

## 📋 Changelog

### v2.0.0 (Latest)
- ✅ Enhanced security with Origin Access Control (OAC)
- ✅ Added security headers policy
- ✅ Improved CI/CD pipeline with multi-stage validation
- ✅ Added tfsec security scanning
- ✅ Better error handling and notifications
- ✅ Removed hardcoded personal identifiers

### v1.0.0
- 🎉 Initial release with basic S3 + CloudFront setup

## 📄 License

This project is provided as-is for educational and development purposes. Feel free to use, modify, and distribute according to your needs.

## 🙏 Acknowledgments

- [HashiCorp Terraform](https://www.terraform.io/) - Infrastructure as Code
- [AWS](https://aws.amazon.com/) - Cloud infrastructure
- [GitHub Actions](https://github.com/features/actions) - CI/CD platform

---

**⭐ If this project helped you, please consider giving it a star!**

For questions or support, please [open an issue](https://github.com/YOUR-USERNAME/terraform-aws-static-website/issues).