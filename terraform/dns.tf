# ROUTE 53 & HTTPS CONFIGURATION
# --------------------------------------------

# Domain name to configure when one becomes available.
variable "domain_name" {
  description = "Domain name for Tech Challenge 1 V2"
  type        = string
  default     = ""
}

# Enable DNS and HTTPS only after a domain is available.
variable "enable_custom_domain" {
  description = "Enable Route 53 and ACM resources"
  type        = bool
  default     = false
}

# AWS CERTIFICATE MANAGER
# --------------------------------------------

# Request a public SSL/TLS certificate when
# custom domain support is enabled.

resource "aws_acm_certificate" "main" {
  count = var.enable_custom_domain ? 1 : 0

  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name    = "techchallenge1-certificate"
    Project = "Tech-Challenge-1-V2"
  }
}

# ROUTE 53 HOSTED ZONE
# --------------------------------------------

# Create a public DNS hosted zone only when
# custom domain support is enabled.

resource "aws_route53_zone" "main" {
  count = var.enable_custom_domain ? 1 : 0

  name = var.domain_name

  tags = {
    Name    = "techchallenge1-hosted-zone"
    Project = "Tech-Challenge-1-V2"
  }
}

# ROUTE 53 ALIAS RECORD
# --------------------------------------------

# Point our future domain to the Application Load Balancer.

resource "aws_route53_record" "app" {
  count = var.enable_custom_domain ? 1 : 0

  zone_id = aws_route53_zone.main[0].zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = true
  }
}

# ACM CERTIFICATE DNS VALIDATION
# --------------------------------------------

# Create DNS records to prove domain ownership.

resource "aws_route53_record" "certificate_validation" {
  for_each = var.enable_custom_domain ? {
    for dvo in aws_acm_certificate.main[0].domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  zone_id = aws_route53_zone.main[0].zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60

  records = [each.value.record]

  allow_overwrite = true
}

# ACM CERTIFICATE VALIDATION
# --------------------------------------------

# Wait for ACM to validate domain ownership
# before using the certificate with HTTPS.

resource "aws_acm_certificate_validation" "main" {
  count = var.enable_custom_domain ? 1 : 0

  certificate_arn = aws_acm_certificate.main[0].arn

  validation_record_fqdns = [
    for record in aws_route53_record.certificate_validation :
    record.fqdn
  ]
}