# S3 Website Outputs
output "s3_bucket_name" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.website_bucket.id
}

output "s3_bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = aws_s3_bucket.website_bucket.arn
}

output "s3_website_endpoint" {
  description = "S3 website endpoint URL"
  value       = aws_s3_bucket_website_configuration.website_config.website_endpoint
}

output "s3_website_domain" {
  description = "S3 website domain"
  value       = aws_s3_bucket_website_configuration.website_config.website_domain
}

output "s3_website_url" {
  description = "Complete S3 website URL"
  value       = "http://${aws_s3_bucket_website_configuration.website_config.website_endpoint}"
}

# CloudFront Outputs (conditional)
output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = var.enable_cloudfront ? aws_cloudfront_distribution.website_cdn[0].id : null
}

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name"
  value       = var.enable_cloudfront ? aws_cloudfront_distribution.website_cdn[0].domain_name : null
}

output "cloudfront_url" {
  description = "CloudFront distribution URL (HTTPS)"
  value       = var.enable_cloudfront ? "https://${aws_cloudfront_distribution.website_cdn[0].domain_name}" : null
}

output "cloudfront_hosted_zone_id" {
  description = "CloudFront distribution hosted zone ID"
  value       = var.enable_cloudfront ? aws_cloudfront_distribution.website_cdn[0].hosted_zone_id : null
}

# Deployment Information
output "website_url" {
  description = "Primary website URL (CloudFront if enabled, otherwise S3)"
  value = var.enable_cloudfront ?
    "https://${aws_cloudfront_distribution.website_cdn[0].domain_name}" :
    "http://${aws_s3_bucket_website_configuration.website_config.website_endpoint}"
}

output "deployment_region" {
  description = "AWS region where resources are deployed"
  value       = var.region
}

output "bucket_name_used" {
  description = "The actual bucket name that was created (useful when using generated names)"
  value       = local.final_bucket_name
}

# Resource Tags
output "common_tags" {
  description = "Common tags applied to resources"
  value       = local.common_tags
}

# Instructions
output "next_steps" {
  description = "Instructions for accessing your website"
  value = var.enable_cloudfront ?
    "Your website is available at: https://${aws_cloudfront_distribution.website_cdn[0].domain_name} (CloudFront CDN enabled for global performance)" :
    "Your website is available at: http://${aws_s3_bucket_website_configuration.website_config.website_endpoint} (S3 direct access - consider enabling CloudFront for production)"
}
