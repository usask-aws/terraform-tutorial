##################################################
# Web instance, in a public subnet
##################################################

# --- Security group: the instance's firewall ---
# Terraform removes the "allow all outbound" rule AWS normally adds, so every
# allowed connection, in or out, is listed below.

resource "aws_security_group" "web" {
  name        = "${var.environment_name}-web"
  description = "web instance"
  vpc_id      = data.aws_vpc.primary.id
  tags        = { Name = "${var.environment_name}-web" }
}

resource "aws_vpc_security_group_ingress_rule" "web_ssh_campus" {
  security_group_id = aws_security_group.web.id
  description       = "SSH from campus"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.campus_cidr
}

# Temporary: lets you test the web page from campus. Step 2 replaces this
# rule so that only the load balancer can reach the instance.
resource "aws_vpc_security_group_ingress_rule" "web_http_campus" {
  security_group_id = aws_security_group.web.id
  description       = "HTTP from campus"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = var.campus_cidr
}

# Amazon Linux downloads packages over HTTPS, so this rule isn't needed for
# them. In step 5, nginx uses it to pass /backend/ requests to the backend
# instance.
resource "aws_vpc_security_group_egress_rule" "web_http" {
  security_group_id = aws_security_group.web.id
  description       = "HTTP out: the backend instance (step 5) and other HTTP sites"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "web_https" {
  security_group_id = aws_security_group.web.id
  description       = "HTTPS out: package downloads, AWS APIs"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# --- Data volume: 5 GB of EBS storage, mounted at /data ---
# It's a separate resource from the instance, so it (and the files on it)
# survives if the instance is ever replaced.

resource "aws_ebs_volume" "web_data" {
  availability_zone = data.aws_subnet.public_1a.availability_zone
  size              = 5
  type              = "gp3"
  encrypted         = true
  tags              = { Name = "web-data" }
}

# --- The instance ---

resource "aws_instance" "web" {
  ami                         = data.aws_ssm_parameter.al2023.insecure_value
  instance_type               = local.instance_type
  subnet_id                   = data.aws_subnet.public_1a.id
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.tutorial.key_name
  iam_instance_profile        = local.instance_profile_name

  # Require IMDSv2 for the instance metadata service.
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    encrypted   = true
  }

  # A script that runs once, as root, the first time the instance boots. It
  # mounts the data volume and installs nginx. Terraform fills in the
  # ${...} placeholders in the template.
  user_data = templatefile("${path.module}/web_user_data.sh.tftpl", {
    data_volume_serial = replace(aws_ebs_volume.web_data.id, "-", "")
  })

  # The script only runs on first boot, so if it changes, replace the instance.
  user_data_replace_on_change = true

  tags = { Name = "web" }

  lifecycle {
    # AWS publishes a new Amazon Linux image every few weeks. Without this,
    # the next apply after a new image would replace the instance.
    ignore_changes = [ami]
  }
}

resource "aws_volume_attachment" "web_data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.web_data.id
  instance_id = aws_instance.web.id

  # Stop the instance before detaching, so the mounted file system is not
  # pulled out from under it.
  stop_instance_before_detaching = true
}
