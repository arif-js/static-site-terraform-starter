# Terraform S3 + CloudFront Static Website CI/CD

This repository contains a complete Infrastructure as Code (IaC) solution for deploying a static website using AWS S3, CloudFront, and GitHub Actions.

## 📋 What This Repository Does

This project automates the deployment of a static website with the following AWS resources:

- **S3 Bucket**: Stores static website files (HTML, CSS, JS, images)
- **S3 Website Hosting**: Enables static website hosting on the bucket
- **CloudFront Distribution**: Provides a global CDN for fast content delivery with HTTPS
- **GitHub Actions CI/CD**: Automatically deploys infrastructure changes on push to `main` branch

## 🎯 Why Use This Approach

### Benefits

1. **Infrastructure as Code (IaC)**
   - Version-controlled infrastructure
   - Reproducible deployments
   - Easy rollback to previous states

2. **Global Content Delivery**
   - CloudFront CDN serves content from edge locations worldwide
   - Reduced latency for users across different regions
   - Automatic HTTPS with CloudFront's default certificate

3. **Automated CI/CD**
   - Push-to-deploy workflow
   - Automatic infrastructure validation
   - Slack notifications for deployment status

4. **Cost-Effective**
   - S3 is one of the cheapest storage options
   - CloudFront has a generous free tier
   - Pay only for what you use

## 🚀 Quick Start

### Prerequisites

- AWS Account with appropriate permissions
- GitHub account
- Terraform installed locally (for testing)

### Step 1: Fork or Clone This Repository

```bash
git clone <your-forked-repo-url>
cd git-cicd-s3-cloudfront
```

### Step 2: Configure GitHub Secrets

Go to your GitHub repository → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**

Add the following secrets:

| Secret Name | Description | How to Get |
|-------------|-------------|------------|
| `AWS_ACCESS_KEY_ID` | AWS access key for programmatic access | AWS IAM Console → Create access key |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key for programmatic access | Generated with access key |
| `SLACK_WEBHOOK_URL` | (Optional) Slack webhook for notifications | Slack App → Incoming Webhooks |
| `AWS_REGION` | AWS region to deploy resources | e.g., `ap-south-1` |

### Step 3: Configure GitHub Variables (Optional)

Go to **Settings** → **Secrets and variables** → **Actions** → **Variables** → **New repository variable**

| Variable Name | Description | Example |
|---------------|-------------|---------|
| `SLACK_CHANNEL` | Slack channel for notifications | `#deployments` |

### Step 4: Customize for Your Use

You **MUST** modify the following values before deploying:

#### 1. Change the S3 Bucket Name

Edit [`variables.tf`](variables.tf:6-9):

```hcl
variable "bucket_name" {
  description = "Unique S3 bucket name"
  default     = "your-unique-bucket-name-here"  # ⚠️ CHANGE THIS
}
```

> **Important**: S3 bucket names must be globally unique across all AWS accounts.

#### 2. Change the Terraform State Bucket (Optional)

Edit [`main.tf`](main.tf:9-14):

```hcl
backend "s3" {
  bucket  = "your-terraform-state-bucket"  # ⚠️ CHANGE THIS
  key     = "static-website/terraform.tfstate"
  region  = "ap-south-1"
  encrypt = true
}
```

> **Note**: You need to create this state bucket manually first, or use an existing one.

#### 3. Change the AWS Region (Optional)

Edit [`variables.tf`](variables.tf:1-4):

```hcl
variable "region" {
  description = "AWS region"
  default     = "ap-south-1"  # Change to your preferred region
}
```

#### 4. Update Website Content

Replace the placeholder files:
- [`index.html`](index.html) - Your homepage
- [`error.html`](error.html) - Your error page

### Step 5: Create Terraform State Bucket (If Needed)

If you changed the state bucket name and it doesn't exist, create it:

```bash
aws s3api create-bucket \
  --bucket your-terraform-state-bucket \
  --region ap-south-1 \
  --create-bucket-configuration LocationConstraint=ap-south-1

aws s3api put-bucket-versioning \
  --bucket your-terraform-state-bucket \
  --versioning-configuration Status=Enabled
```

### Step 6: Push to GitHub

```bash
git add .
git commit -m "Initial commit"
git push origin main
```

The GitHub Actions workflow will automatically:
1. Initialize Terraform
2. Validate the configuration
3. Generate a plan
4. Apply the changes (auto-approved on `main` branch)

### Step 7: Access Your Website

After deployment completes, check the GitHub Actions logs for the outputs:
- **S3 Website URL**: Direct S3 website endpoint
- **CloudFront URL**: CDN URL (recommended for production)

## 📁 Project Structure

```
.
├── .github/
│   └── workflows/
│       └── terraform.yml      # CI/CD pipeline configuration
├── main.tf                      # Main Terraform resources
├── variables.tf                 # Input variables
├── outputs.tf                   # Output values
├── .gitignore                   # Git ignore rules
├── index.html                   # Homepage
├── error.html                   # Error page
└── README.md                    # This file
```

## 🔧 AWS IAM Permissions Required

The GitHub Actions workflow needs the following AWS IAM permissions:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:*",
        "cloudfront:*",
        "iam:CreateServiceLinkedRole"
      ],
      "Resource": "*"
    }
  ]
}
```

For production, consider using a more restrictive policy with specific resource ARNs.

## 🛠️ Local Development

To test changes locally without triggering GitHub Actions:

```bash
# Initialize Terraform
terraform init

# Validate configuration
terraform validate

# See planned changes
terraform plan

# Apply changes
terraform apply
```

## 🔒 Security Considerations

- **State File**: Terraform state is stored in S3 with encryption enabled
- **Public Access**: S3 bucket is configured for public read access (required for static website)
- **HTTPS**: CloudFront redirects HTTP to HTTPS automatically
- **Secrets**: All sensitive values are stored in GitHub Secrets

## 📝 Notes

- The workflow auto-applies changes on the `main` branch. Consider adding branch protection rules requiring pull request reviews for production.
- S3 bucket names must be globally unique across all AWS accounts.
- CloudFront distribution takes 10-15 minutes to fully propagate on first deployment.

## 📄 License

This project is provided as-is for educational and development purposes.

## 🤝 Contributing

Feel free to fork, modify, and use this template for your own projects.
