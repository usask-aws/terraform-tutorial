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

output "web_url" {
  description = "Works from campus only"
  value       = "http://${aws_instance.web.public_ip}/"
}

output "ssh_web" {
  description = "Works from campus only"
  value       = "ssh -i ${local.ssh_private_key_path} ec2-user@${aws_instance.web.public_ip}"
}
