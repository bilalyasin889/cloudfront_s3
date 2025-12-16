##############################
# Module: cloudfront
# Description: Creates a CloudFront distribution with configurable origins, caching rules, SSL support, and optional custom domains.
##############################

locals {
  create_acm = var.certificate_arn == null && var.hosted_zone_id != null
  domains    = concat([var.domain_name], var.subject_alternative_names)
}

# -----------------------------
# Origin: S3 Bucket
# -----------------------------
resource "aws_s3_bucket" "origin_bucket" {
  bucket = var.bucket_name
  tags   = var.tags
}

# -----------------------------
# CloudFront Origin Access Control for S3 Buckets
# -----------------------------
resource "aws_cloudfront_origin_access_control" "s3_oac" {
  name                              = "${aws_s3_bucket.origin_bucket.id}-oac"
  description                       = "Origin Access Control for access private S3 bucket ${aws_s3_bucket.origin_bucket.id}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# -----------------------------
# CloudFront Function - Redirect WWW to Non-WWW
# -----------------------------
resource "aws_cloudfront_function" "redirect-www-to-non-www" {
  name    = "${replace(var.name, " ", "-")}-redirect-www"
  runtime = "cloudfront-js-2.0"
  comment = "Redirects all www traffic to non-www and adds security headers."
  publish = true
  code    = trimspace(file("${path.module}/functions/www2non.js"))
}

# -----------------------------
# ACM Certificate
# -----------------------------
resource "aws_acm_certificate" "cloudfront_cert" {
  count = local.create_acm ? 1 : 0

  region                    = "us-east-1"
  domain_name               = var.domain_name
  subject_alternative_names = var.subject_alternative_names
  validation_method         = "DNS"
  tags                      = var.tags
}

# -----------------------------
# Route53 DNS validation records
# -----------------------------
resource "aws_route53_record" "validation" {
  for_each = {
    for dvo in aws_acm_certificate.cloudfront_cert[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
    if local.create_acm
  }

  name    = each.value.name
  records = [each.value.record]
  ttl     = 300
  type    = each.value.type
  zone_id = var.hosted_zone_id
}

# -----------------------------
# Validate ACM certificate
# -----------------------------
resource "aws_acm_certificate_validation" "this" {
  count = local.create_acm ? 1 : 0

  region                  = "us-east-1"
  certificate_arn         = aws_acm_certificate.cloudfront_cert[0].arn
  validation_record_fqdns = [for record in aws_route53_record.validation : record.fqdn]
}


# -----------------------------
# CloudFront Distribution
# -----------------------------
resource "aws_cloudfront_distribution" "this" {
  enabled             = var.enabled
  is_ipv6_enabled     = true
  comment             = "CloudFront distribution for ${var.name}"
  default_root_object = "index.html"
  aliases             = local.domains
  tags                = var.tags
  price_class         = var.price_class

  origin {
    domain_name              = aws_s3_bucket.origin_bucket.bucket_regional_domain_name
    origin_id                = "S3-${aws_s3_bucket.origin_bucket.id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.s3_oac.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD", "OPTIONS"]
    target_origin_id       = "S3-${aws_s3_bucket.origin_bucket.id}"
    viewer_protocol_policy = "redirect-to-https"

    # Apply function redirect traffic from www to non www
    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.redirect-www-to-non-www.arn
    }

    # Use AWS managed policies (recommended)
    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6" # Managed: CachingOptimized
  }

  # Add error response to redirect to index.html to allow app to route
  custom_error_response {
    error_caching_min_ttl = 300
    error_code            = 403
    response_code         = 200
    response_page_path    = "/index.html"
  }

  # Restrict distribution to specified location(s) or "none"
  restrictions {
    geo_restriction {
      restriction_type = var.restrictions != null ? var.restrictions.type : "none"
      locations        = var.restrictions != null ? var.restrictions.locations : []
    }
  }

  # -----------------------------
  # Viewer Certificate - Ensure custom certificate is used to allow aliases
  # -----------------------------
  viewer_certificate {
    cloudfront_default_certificate = false
    acm_certificate_arn            = local.create_acm ? aws_acm_certificate.cloudfront_cert[0].arn : var.certificate_arn
    ssl_support_method             = "sni-only"
    minimum_protocol_version       = "TLSv1.2_2021"
  }
}

# -----------------------------
# S3 Bucket Policies for CloudFront to read objects
# -----------------------------
resource "aws_s3_bucket_policy" "cloudfront_access" {
  bucket = aws_s3_bucket.origin_bucket.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowCloudFrontServicePrincipal"
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.origin_bucket.arn}/*"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.this.arn
          }
        }
      }
    ]
  })
}

# -----------------------------
# Add Route53 Records for CloudFront
# -----------------------------
# Add A records for IPv4
resource "aws_route53_record" "cf_aliases" {
  for_each = var.hosted_zone_id != null ? { for d in local.domains : d => d } : {}

  zone_id = var.hosted_zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.this.domain_name
    zone_id                = aws_cloudfront_distribution.this.hosted_zone_id
    evaluate_target_health = false
  }
}

# Add AAAA records for IPv6
resource "aws_route53_record" "cf_aliases_ipv6" {
  for_each = var.hosted_zone_id != null ? { for d in local.domains : d => d } : {}

  zone_id = var.hosted_zone_id
  name    = each.value
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.this.domain_name
    zone_id                = aws_cloudfront_distribution.this.hosted_zone_id
    evaluate_target_health = false
  }
}
