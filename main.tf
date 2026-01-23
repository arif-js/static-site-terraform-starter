terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    # Configure these values in your terraform init command or backend config file
    # terraform init -backend-config="bucket=your-terraform-state-bucket"
    # bucket  = "your-terraform-state-bucket"
    # key     = "static-website/terraform.tfstate"
    # region  = "us-east-1"
    # encrypt = true
  }
  required_version = ">= 1.3.0"
}

provider "aws" {
  region = var.region

  default_tags {
    tags = merge(var.common_tags, {
      Environment = var.environment
      Project     = var.project_name
    })
  }
}

# Generate random suffix for bucket name to ensure uniqueness
resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

locals {
  # Create unique bucket name if default is used
  final_bucket_name = var.bucket_name == "my-static-website-bucket-change-me" ?
    "${var.project_name}-${var.environment}-${random_string.bucket_suffix.result}" :
    var.bucket_name

  common_tags = merge(var.common_tags, {
    Environment = var.environment
    Project     = var.project_name
  })
}

# S3 Bucket for website
resource "aws_s3_bucket" "website_bucket" {
  bucket = local.final_bucket_name

  tags = merge(local.common_tags, {
    Name = "StaticWebsiteBucket"
    Type = "WebsiteHosting"
  })
}

# S3 bucket versioning
resource "aws_s3_bucket_versioning" "website_versioning" {
  bucket = aws_s3_bucket.website_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

# S3 bucket server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "website_encryption" {
  bucket = aws_s3_bucket.website_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

# Enable static website hosting
resource "aws_s3_bucket_website_configuration" "website_config" {
  bucket = aws_s3_bucket.website_bucket.id

  index_document {
    suffix = var.index_document
  }

  error_document {
    key = var.error_document
  }

  routing_rules = jsonencode([{
    Condition = {
      HttpErrorCodeReturnedEquals = "404"
    }
    Redirect = {
      ReplaceKeyWith = var.error_document
    }
  }])
}

# Block public access - we'll only allow CloudFront access
resource "aws_s3_bucket_public_access_block" "website_pab" {
  bucket = aws_s3_bucket.website_bucket.id

  block_public_acls       = true
  block_public_policy     = false  # Allow policy for CloudFront access
  ignore_public_acls      = true
  restrict_public_buckets = false  # Allow policy for CloudFront access
}

# CloudFront Origin Access Control
resource "aws_cloudfront_origin_access_control" "website_oac" {
  count = var.enable_cloudfront ? 1 : 0

  name                              = "${local.final_bucket_name}-oac"
  description                       = "OAC for ${local.final_bucket_name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# S3 bucket policy for CloudFront access
resource "aws_s3_bucket_policy" "website_policy" {
  bucket = aws_s3_bucket.website_bucket.id

  depends_on = [
    aws_s3_bucket_public_access_block.website_pab
  ]

  policy = var.enable_cloudfront ? jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontServicePrincipalReadOnly"
        Effect    = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.website_bucket.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.website_cdn[0].arn
          }
        }
      }
    ]
  }) : jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.website_bucket.arn}/*"
      }
    ]
  })
}

# Upload website files
resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.website_bucket.id
  key          = var.index_document
  source       = var.index_document
  content_type = "text/html"
  etag         = filemd5(var.index_document)

  tags = merge(local.common_tags, {
    Name = "IndexDocument"
    Type = "WebsiteContent"
  })
}

resource "aws_s3_object" "error" {
  bucket       = aws_s3_bucket.website_bucket.id
  key          = var.error_document
  source       = var.error_document
  content_type = "text/html"
  etag         = filemd5(var.error_document)

  tags = merge(local.common_tags, {
    Name = "ErrorDocument"
    Type = "WebsiteContent"
  })
}

# CloudFront Distribution (CDN)
resource "aws_cloudfront_distribution" "website_cdn" {
  count = var.enable_cloudfront ? 1 : 0

  origin {
    domain_name              = aws_s3_bucket.website_bucket.bucket_regional_domain_name
    origin_id                = "S3-${aws_s3_bucket.website_bucket.id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.website_oac[0].id
  }

  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = var.index_document
  price_class         = "PriceClass_100"  # Use only North America and Europe edge locations

  # Custom error pages
  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/${var.error_document}"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/${var.error_document}"
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.website_bucket.id}"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    # Cache settings
    min_ttl     = 0
    default_ttl = 86400   # 1 day
    max_ttl     = 31536000 # 1 year
  }

  # Security headers
  response_headers_policy_id = aws_cloudfront_response_headers_policy.security_headers[0].id

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
    minimum_protocol_version       = "TLSv1.2_2021"
  }

  tags = merge(local.common_tags, {
    Name = "CloudFrontDistribution"
    Type = "CDN"
  })
}

# CloudFront response headers policy for security
resource "aws_cloudfront_response_headers_policy" "security_headers" {
  count = var.enable_cloudfront ? 1 : 0

  name    = "${var.project_name}-security-headers"
  comment = "Security headers for static website"

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = 31536000
      include_subdomains         = true
      preload                    = true
    }

    content_type_options {
      override = true
    }

    frame_options {
      frame_option = "DENY"
      override     = true
    }

    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }
  }
}
