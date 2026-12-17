##################################################
# Web Application Firewall (WAF) on the load balancer
##################################################

# A web ACL is a list of rules that AWS WAF checks every request against
# before the load balancer handles it. Requests no rule blocks are allowed.
#
# Each rule here uses an AWS managed rule group: a set of rules AWS writes and
# keeps up to date. These three have no subscription fee (WAF itself is still
# billed). "override_action { none {} }" keeps each group's own actions, so
# matching requests are blocked. Use "count {}" instead to only count them.

resource "aws_wafv2_web_acl" "web" {
  name        = "${var.environment_name}-waf"
  description = "Protects the ${var.environment_name} load balancer"
  scope       = "REGIONAL" # REGIONAL is for load balancers, CLOUDFRONT is for CloudFront

  default_action {
    allow {}
  }

  # Blocks addresses Amazon threat intelligence has seen attacking (bots,
  # scanners, known malicious hosts).
  rule {
    name     = "AWSManagedRulesAmazonIpReputationList"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesAmazonIpReputationList"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      sampled_requests_enabled   = true
      metric_name                = "${var.environment_name}-ip-reputation"
    }
  }

  # Blocks request patterns known to exploit software flaws, such as Log4j
  # (Log4Shell) attacks.
  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      sampled_requests_enabled   = true
      metric_name                = "${var.environment_name}-known-bad-inputs"
    }
  }

  # The core rule set: protection against common web attacks such as
  # cross-site scripting, based on the OWASP Top 10.
  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 3

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesCommonRuleSet"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      sampled_requests_enabled   = true
      metric_name                = "${var.environment_name}-common"
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    sampled_requests_enabled   = true
    metric_name                = "${var.environment_name}-waf"
  }
}

# Attach the web ACL to the load balancer.
resource "aws_wafv2_web_acl_association" "web" {
  resource_arn = aws_lb.web.arn
  web_acl_arn  = aws_wafv2_web_acl.web.arn
}
