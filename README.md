# cloudfront_s3 Module

## Description

Creates a CloudFront distribution with an S3 origin and a built-in CloudFront Function that redirects all `www` traffic
to
the non-`www` domain. Supports HTTPS using ACM certificates (existing or created via Route 53) and optional geo
restrictions and tagging.

---

## Inputs

| Name                      | Description                                                                                                 | Type         | Default | Required     |
|---------------------------|-------------------------------------------------------------------------------------------------------------|--------------|---------|--------------|
| name                      | Name for the CloudFront distribution                                                                        | string       | -       | yes          |
| bucket_name               | Name of the S3 origin bucket                                                                                | string       | -       | yes          |
| domain_name               | Primary domain name for the CloudFront distribution                                                         | string       | -       | yes          |
| subject_alternative_names | List of alternate domain names for the distribution                                                         | list(string) | []      | no           |
| certificate_arn           | Existing ACM certificate ARN (must be in us-east-1)                                                         | string       | null    | Conditional* |
| hosted_zone_id            | Route 53 Hosted Zone ID to create DNS records and validate ACM automatically                                | string       | null    | Conditional* |
| price_class               | CloudFront price class (PriceClass_All, PriceClass_200, or PriceClass_100)                                  | string       | null    | no           |
| restrictions              | Geo restriction configuration (type: none/whitelist/blacklist, locations: list of ISO 3166-1 alpha-2 codes) | object       | null    | no           |
| enabled                   | Enable or disable the CloudFront distribution                                                               | bool         | true    | no           |
| tags                      | Tags applied to CloudFront resources                                                                        | map(string)  | {}      | no           |

* Either `certificate_arn` or `hosted_zone_id` must be provided.

---

## Outputs

| Name                                   | Description                                   |
|----------------------------------------|-----------------------------------------------|
| cloudfront_distribution_id             | CloudFront distribution ID                    |
| cloudfront_distribution_arn            | CloudFront distribution ARN                   |
| cloudfront_distribution_domain_name    | CloudFront distribution domain name           |
| cloudfront_distribution_hosted_zone_id | Route 53 hosted zone ID for CloudFront        |
| cloudfront_distribution_status         | Current deployment status of the distribution |

---

## Example Usage

```hcl
module "cloudfront_s3" {
  source = "https://github.com/bilalyasin889/cloudfront_s3.git?ref=vX.Y.Z"

  name            = "example-cdn"
  bucket_name     = "my-app-bucket"
  domain_name     = "cdn.example.com"
  subject_alternative_names = ["cdn-alt.example.com"]
  certificate_arn = aws_acm_certificate.this.arn
  hosted_zone_id  = aws_route53_zone.this.zone_id
  price_class     = "PriceClass_200"
  enabled         = true


  restrictions = {
    type = "whitelist"
    locations = ["GB", "US"]
  }


  tags = {
    Environment = "prod"
  }
}
```

---