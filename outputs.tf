##############################
# cloudfront :: Outputs
##############################

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = try(aws_cloudfront_distribution.this.id, null)
}

output "cloudfront_distribution_arn" {
  description = "CloudFront distribution ARN"
  value       = try(aws_cloudfront_distribution.this.arn, null)
}

output "cloudfront_distribution_domain_name" {
  description = "CloudFront distribution domain name"
  value       = try(aws_cloudfront_distribution.this.domain_name, null)
}

output "cloudfront_distribution_hosted_zone_id" {
  description = "Route 53 hosted zone ID for CloudFront"
  value       = try(aws_cloudfront_distribution.this.hosted_zone_id, null)
}

output "cloudfront_distribution_status" {
  description = "Current deployment status of the distribution"
  value       = try(aws_cloudfront_distribution.this.status, null)
}