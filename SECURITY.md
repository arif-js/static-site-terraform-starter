# Security Policy

## 🔒 Security Overview

This repository contains Infrastructure as Code (IaC) for deploying AWS static websites. We take security seriously and have implemented multiple layers of protection.

## 🛡️ Security Features

### Infrastructure Security

- ✅ **HTTPS Enforcement** - All traffic redirected to HTTPS via CloudFront
- ✅ **Origin Access Control (OAC)** - Prevents direct S3 bucket access
- ✅ **Security Headers** - HSTS, X-Content-Type-Options, X-Frame-Options, CSP
- ✅ **Encryption at Rest** - S3 bucket encryption enabled by default
- ✅ **Versioning** - S3 bucket versioning for data protection
- ✅ **Least Privilege** - Minimal required IAM permissions
- ✅ **State Encryption** - Terraform state stored encrypted in S3

### CI/CD Security

- ✅ **Secret Management** - AWS credentials stored in GitHub Secrets
- ✅ **Security Scanning** - Automated tfsec security analysis
- ✅ **Branch Protection** - Main branch protected from direct pushes
- ✅ **Environment Isolation** - Separate environments with approval gates
- ✅ **Audit Logging** - All actions logged in GitHub Actions

### Code Security

- ✅ **No Hardcoded Secrets** - All sensitive values parameterized
- ✅ **Input Validation** - Terraform variable validation rules
- ✅ **State File Protection** - .gitignore prevents state file commits
- ✅ **Dependency Scanning** - GitHub Dependabot enabled

## 🚨 Security Considerations Before Going Public

### Critical Actions Required

1. **Remove Personal Information**
   - ✅ Bucket names contain no personal identifiers
   - ✅ State bucket names are configurable
   - ✅ No hardcoded personal data in code

2. **State File Security**
   - ✅ All .tfstate files are gitignored
   - ✅ State stored securely in encrypted S3 bucket
   - ✅ No sensitive data in repository

3. **Credential Management**
   - ✅ AWS credentials stored in GitHub Secrets only
   - ✅ No API keys or passwords in code
   - ✅ Rotate credentials regularly

4. **Access Controls**
   - ✅ Least privilege IAM policies documented
   - ✅ Repository access controls configured
   - ✅ Branch protection rules enabled

### Recommended Security Enhancements

#### For Production Deployments

1. **Enable AWS WAF**
   ```hcl
   resource "aws_wafv2_web_acl" "website_waf" {
     name  = "${var.project_name}-waf"
     scope = "CLOUDFRONT"
     
     default_action {
       allow {}
     }
     
     rule {
       name     = "RateLimitRule"
       priority = 1
       
       override_action {
         none {}
       }
       
       statement {
         rate_based_statement {
           limit              = 2000
           aggregate_key_type = "IP"
         }
       }
       
       visibility_config {
         cloudwatch_metrics_enabled = true
         metric_name                 = "RateLimitRule"
         sampled_requests_enabled   = true
       }
     }
   }
   ```

2. **Enable CloudTrail Logging**
   ```hcl
   resource "aws_cloudtrail" "website_trail" {
     name           = "${var.project_name}-cloudtrail"
     s3_bucket_name = aws_s3_bucket.cloudtrail_bucket.bucket
     
     event_selector {
       read_write_type                 = "All"
       include_management_events       = true
       exclude_management_event_sources = []
       
       data_resource {
         type   = "AWS::S3::Object"
         values = ["${aws_s3_bucket.website_bucket.arn}/*"]
       }
     }
   }
   ```

3. **Add Content Security Policy**
   ```hcl
   custom_headers_config {
     items {
       header   = "Content-Security-Policy"
       value    = "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'"
       override = true
     }
   }
   ```

4. **Enable S3 Access Logging**
   ```hcl
   resource "aws_s3_bucket_logging" "website_logging" {
     bucket = aws_s3_bucket.website_bucket.id
     
     target_bucket = aws_s3_bucket.access_logs.id
     target_prefix = "access-logs/"
   }
   ```

#### Enhanced Monitoring

1. **CloudWatch Alarms**
   ```hcl
   resource "aws_cloudwatch_metric_alarm" "high_4xx_errors" {
     alarm_name          = "${var.project_name}-high-4xx-errors"
     comparison_operator = "GreaterThanThreshold"
     evaluation_periods  = "2"
     metric_name         = "4xxErrorRate"
     namespace           = "AWS/CloudFront"
     period              = "300"
     statistic           = "Average"
     threshold           = "5"
     alarm_description   = "This metric monitors 4xx error rate"
     
     dimensions = {
       DistributionId = aws_cloudfront_distribution.website_cdn[0].id
     }
   }
   ```

2. **AWS Config Rules**
   ```hcl
   resource "aws_config_configuration_recorder" "website_config" {
     name     = "${var.project_name}-config-recorder"
     role_arn = aws_iam_role.config_role.arn
     
     recording_group {
       all_supported                 = true
       include_global_resource_types = true
     }
   }
   ```

## 🔐 IAM Security Best Practices

### Minimum Required Permissions

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "S3Permissions",
      "Effect": "Allow",
      "Action": [
        "s3:CreateBucket",
        "s3:DeleteBucket",
        "s3:GetBucket*",
        "s3:ListBucket",
        "s3:PutBucket*",
        "s3:DeleteObject",
        "s3:GetObject",
        "s3:PutObject"
      ],
      "Resource": [
        "arn:aws:s3:::${var.bucket_name}",
        "arn:aws:s3:::${var.bucket_name}/*"
      ]
    },
    {
      "Sid": "CloudFrontPermissions",
      "Effect": "Allow",
      "Action": [
        "cloudfront:CreateDistribution",
        "cloudfront:DeleteDistribution",
        "cloudfront:GetDistribution",
        "cloudfront:GetDistributionConfig",
        "cloudfront:ListDistributions",
        "cloudfront:UpdateDistribution",
        "cloudfront:CreateOriginAccessControl",
        "cloudfront:DeleteOriginAccessControl",
        "cloudfront:GetOriginAccessControl",
        "cloudfront:UpdateOriginAccessControl"
      ],
      "Resource": "*"
    }
  ]
}
```

### Production IAM Role Setup

```bash
# Create IAM role for GitHub Actions
aws iam create-role --role-name GitHubActionsStaticWebsite --assume-role-policy-document '{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::ACCOUNT-ID:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": "repo:YOUR-USERNAME/YOUR-REPO:*"
        }
      }
    }
  ]
}'
```

## 🔍 Security Scanning

### Automated Security Checks

1. **tfsec** - Terraform security scanning
   ```yaml
   - name: Run tfsec
     uses: aquasecurity/tfsec-action@v1.0.3
     with:
       soft_fail: true
   ```

2. **Checkov** - Infrastructure as Code scanning
   ```yaml
   - name: Run Checkov
     uses: bridgecrewio/checkov-action@master
     with:
       directory: .
       framework: terraform
   ```

3. **Dependabot** - Dependency vulnerability scanning
   ```yaml
   # .github/dependabot.yml
   version: 2
   updates:
     - package-ecosystem: "github-actions"
       directory: "/"
       schedule:
         interval: "weekly"
   ```

### Manual Security Review Checklist

- [ ] No hardcoded secrets in code
- [ ] All sensitive data in GitHub Secrets
- [ ] IAM permissions follow least privilege
- [ ] S3 bucket policies reviewed
- [ ] CloudFront security headers configured
- [ ] Terraform state properly secured
- [ ] Branch protection rules enabled
- [ ] Security scanning enabled

## 🚨 Incident Response

### Security Incident Process

1. **Immediate Actions**
   - Revoke compromised AWS credentials
   - Review CloudTrail logs for unauthorized activity
   - Check S3 access logs for suspicious patterns
   - Rotate GitHub repository secrets

2. **Investigation Steps**
   ```bash
   # Check CloudTrail events
   aws logs filter-log-events \
     --log-group-name CloudTrail/website-trail \
     --start-time $(date -d '1 hour ago' +%s)000 \
     --filter-pattern "ERROR"
   
   # Check S3 access patterns
   aws s3api get-bucket-logging \
     --bucket your-website-bucket
   ```

3. **Recovery Actions**
   - Restore from known-good Terraform state
   - Update security groups and policies
   - Implement additional monitoring
   - Document lessons learned

### Emergency Contacts

- **AWS Security**: https://aws.amazon.com/security/
- **GitHub Security**: https://github.com/security
- **Repository Owner**: [Add your contact information]

## 🔄 Regular Security Maintenance

### Monthly Tasks

- [ ] Review IAM access and permissions
- [ ] Check for unused resources
- [ ] Rotate access keys
- [ ] Review CloudTrail logs
- [ ] Update dependencies

### Quarterly Tasks

- [ ] Security architecture review
- [ ] Penetration testing (if applicable)
- [ ] Disaster recovery testing
- [ ] Security policy updates

### Annual Tasks

- [ ] Full security audit
- [ ] Risk assessment update
- [ ] Security training refresh
- [ ] Business continuity plan review

## 📞 Reporting Security Issues

### Responsible Disclosure

If you discover a security vulnerability, please report it responsibly:

1. **Do NOT** create a public GitHub issue
2. **Do NOT** discuss the vulnerability publicly
3. **DO** send details to: [your-security-email@example.com]

### What to Include

- Description of the vulnerability
- Steps to reproduce the issue
- Potential impact assessment
- Suggested remediation (if known)

### Response Timeline

- **24 hours**: Initial acknowledgment
- **72 hours**: Preliminary assessment
- **1 week**: Detailed response with timeline
- **30 days**: Resolution and disclosure (if applicable)

## 🏆 Security Recognition

We appreciate security researchers and will:

- Acknowledge your contribution (with your permission)
- Provide timeline updates throughout the process
- Credit you in our security advisories (if desired)

---

**Last Updated**: December 2024  
**Next Review**: March 2025

For questions about this security policy, please contact: [your-contact@example.com]