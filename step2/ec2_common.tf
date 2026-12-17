# Settings shared by every EC2 instance in this tutorial.

locals {
  # 2 vCPU (burstable), 1 GB RAM, x86_64.
  instance_type = "t3.micro"

  # Created in your account by the USask AWS landing zone. You can't create
  # IAM roles yourself, but you can attach this one. It lets AWS Systems
  # Manager manage the instance.
  instance_profile_name = "DefaultEC2InstanceProfile"
}

# The newest Amazon Linux 2023 image. AWS publishes its ID in a public
# Systems Manager parameter, so it never has to be typed in.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Uploads the public half of the SSH key you made in step 0. AWS installs it
# for the ec2-user account on each instance.
resource "aws_key_pair" "tutorial" {
  key_name   = "${var.environment_name}-key"
  public_key = file(pathexpand(var.ssh_public_key_path))
}
