##################################################
# Backend instance, in the private subnet
##################################################

# The private subnet has no route to the internet. The backend instance can
# only be reached from inside the VPC, and can only reach:
# - Amazon S3, through the VPC's S3 gateway endpoint (Amazon Linux packages
#   are stored in S3)
# - AWS Systems Manager, through the VPC's interface endpoints

data "aws_region" "current" {}

# The list of Amazon S3 address ranges in this region, kept up to date by AWS.
data "aws_prefix_list" "s3" {
  name = "com.amazonaws.${data.aws_region.current.region}.s3"
}

# --- Security group ---

resource "aws_security_group" "backend" {
  name        = "${var.environment_name}-backend"
  description = "backend instance"
  vpc_id      = data.aws_vpc.primary.id
  tags        = { Name = "${var.environment_name}-backend" }
}

resource "aws_vpc_security_group_ingress_rule" "backend_http_from_web" {
  security_group_id            = aws_security_group.backend.id
  description                  = "HTTP from the web instance"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.web.id
}

resource "aws_vpc_security_group_ingress_rule" "backend_ssh_from_web" {
  security_group_id            = aws_security_group.backend.id
  description                  = "SSH from the web instance (jump host)"
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  referenced_security_group_id = aws_security_group.web.id
}

resource "aws_vpc_security_group_egress_rule" "backend_https_s3" {
  security_group_id = aws_security_group.backend.id
  description       = "HTTPS to Amazon S3: package downloads"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  prefix_list_id    = data.aws_prefix_list.s3.id
}

resource "aws_vpc_security_group_egress_rule" "backend_https_vpc" {
  security_group_id = aws_security_group.backend.id
  description       = "HTTPS inside the VPC: Systems Manager endpoints"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = data.aws_vpc.primary.cidr_block
}

# The web instance's existing HTTP rule (port 80 to anywhere) already covers
# the backend. SSH out is new: it lets you use web as a jump host.
resource "aws_vpc_security_group_egress_rule" "web_ssh_to_backend" {
  security_group_id            = aws_security_group.web.id
  description                  = "SSH to the backend instance"
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  referenced_security_group_id = aws_security_group.backend.id
}

# --- Data volume: 5 GB of EBS storage, mounted at /data ---

resource "aws_ebs_volume" "backend_data" {
  availability_zone = data.aws_subnet.private_1a.availability_zone
  size              = 5
  type              = "gp3"
  encrypted         = true
  tags              = { Name = "backend-data" }
}

# --- The instance ---
# The same settings as web, except: private subnet, no public IP address.

resource "aws_instance" "backend" {
  ami                         = data.aws_ssm_parameter.al2023.insecure_value
  instance_type               = local.instance_type
  subnet_id                   = data.aws_subnet.private_1a.id
  vpc_security_group_ids      = [aws_security_group.backend.id]
  associate_public_ip_address = false
  key_name                    = aws_key_pair.tutorial.key_name
  iam_instance_profile        = local.instance_profile_name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = templatefile("${path.module}/backend_user_data.sh.tftpl", {
    data_volume_serial = replace(aws_ebs_volume.backend_data.id, "-", "")
  })
  user_data_replace_on_change = true

  tags = { Name = "backend" }

  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_volume_attachment" "backend_data" {
  device_name                    = "/dev/sdf"
  volume_id                      = aws_ebs_volume.backend_data.id
  instance_id                    = aws_instance.backend.id
  stop_instance_before_detaching = true
}
