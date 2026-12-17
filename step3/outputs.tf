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
