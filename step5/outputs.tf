# Values Terraform prints after each apply. Show them again any time with
# "terraform output".

locals {
  ssh_private_key_path = pathexpand(trimsuffix(var.ssh_public_key_path, ".pub"))
}

output "web_instance_id" {
  value = aws_instance.web.id
}

output "web_public_ip" {
  description = "Changes if the instance is stopped and started, or replaced"
  value       = aws_instance.web.public_ip
}

output "ssh_web" {
  description = "Works from campus only"
  value       = "ssh -i ${local.ssh_private_key_path} ec2-user@${aws_instance.web.public_ip}"
}

output "alb_dns_name" {
  description = "The load balancer's DNS name. AWS created it; you can't choose it."
  value       = aws_lb.web.dns_name
}

output "alb_zone_id" {
  description = "The load balancer's hosted zone ID, needed for a DNS alias record in step 4"
  value       = aws_lb.web.zone_id
}

output "alb_url" {
  value = "http://${aws_lb.web.dns_name}/"
}

output "web_target_group_arn" {
  value = aws_lb_target_group.web.arn
}

output "waf_web_acl_name" {
  value = aws_wafv2_web_acl.web.name
}

output "acm_validation_record" {
  description = "The DNS record ACM needs to see before it issues the certificate"
  value = [
    for o in aws_acm_certificate.web.domain_validation_options : {
      name  = o.resource_record_name
      type  = o.resource_record_type
      value = o.resource_record_value
    }
  ]
}

output "app_url" {
  value = "https://${var.domain_name}/"
}

output "domain_name" {
  value = var.domain_name
}

output "certificate_arn" {
  value = aws_acm_certificate.web.arn
}

output "backend_instance_id" {
  value = aws_instance.backend.id
}

output "backend_private_ip" {
  value = aws_instance.backend.private_ip
}

output "ssh_backend" {
  description = "Works from campus only. SSH to backend through web. Run it with eval."
  value       = "ssh -i ${local.ssh_private_key_path} -o ProxyCommand=\"ssh -i ${local.ssh_private_key_path} -W %h:%p ec2-user@${aws_instance.web.public_ip}\" ec2-user@${aws_instance.backend.private_ip}"
}
