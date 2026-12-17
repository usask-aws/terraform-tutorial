##################################################
# TLS certificate for HTTPS, from AWS Certificate Manager (ACM)
##################################################

# A public certificate for your servicehosting.ca name. ACM issues it only
# after it sees a DNS record proving the name is yours (DNS validation).
# servicehosting.ca is managed by USask in another AWS account, so Terraform
# can't create that record: you request it (see the README). The record must
# stay in place permanently. ACM checks it again each time it renews the
# certificate.
resource "aws_acm_certificate" "web" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  tags = { Name = var.domain_name }

  lifecycle {
    # If the certificate ever has to be replaced, make the new one first so
    # the HTTPS listener is never left without one.
    create_before_destroy = true
  }
}

# Doesn't create anything in AWS. It waits until ACM has issued the
# certificate, so the HTTPS listener in alb.tf never uses one that isn't ready.
resource "aws_acm_certificate_validation" "web" {
  certificate_arn = aws_acm_certificate.web.arn
}
