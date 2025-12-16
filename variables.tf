##############################
# cloudfront :: Variables
###############################

variable "name" {
  type        = string
  description = "Name for the CloudFront distribution"
}

variable "bucket_name" {
  type        = string
  description = "Name of the S3 origin bucket"
}

variable "domain_name" {
  type        = string
  description = "Primary domain name for the CloudFront distribution"
}

variable "subject_alternative_names" {
  type        = list(string)
  default     = []
  description = "List of alternate domain names for the distribution"
}

variable "certificate_arn" {
  type        = string
  default     = null
  description = "Existing ACM certificate ARN (must be in us-east-1)"

  validation {
    condition     = var.certificate_arn != null || var.hosted_zone_id != null
    error_message = "You must provide at least one of 'certificate_arn' or 'hosted_zone_id'."
  }
}

variable "hosted_zone_id" {
  type        = string
  default     = null
  description = "Route 53 Hosted Zone ID to create DNS records and validate ACM automatically"
}

variable "price_class" {
  type        = string
  default     = null
  description = "CloudFront price class (PriceClass_All, PriceClass_200, or PriceClass_100)"

  validation {
    condition = (var.price_class == null ||
    contains(["PriceClass_All", "PriceClass_200", "PriceClass_100"], var.price_class))
    error_message = "price_class must be one of: PriceClass_All, PriceClass_200, PriceClass_100"
  }
}

variable "restrictions" {
  type = object({
    type      = string
    locations = list(string)
  })

  default     = null
  description = "Geo restriction configuration (type: none/whitelist/blacklist, locations: list of ISO 3166-1 alpha-2 codes)"

  # Validate type value
  validation {
    condition = (var.restrictions == null ||
    contains(["none", "whitelist", "blacklist"], lower(var.restrictions.type)))
    error_message = "restrictions.type must be one of: none, whitelist, blacklist."
  }

  # Validate ISO 3166-1 alpha-2 codes
  validation {
    condition = (var.restrictions == null ||
      alltrue([
        for c in var.restrictions.locations :
        can(regex("^[A-Z]{2}$", upper(c)))
    ]))
    error_message = "restrictions.locations must contain only ISO 3166-1 alpha-2 country codes (e.g., GB, US, FR)."
  }
}

variable "enabled" {
  type        = bool
  default     = true
  description = "Enable or disable the CloudFront distribution"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to CloudFront resources"
}
