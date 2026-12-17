##################################################
# Application Load Balancer (ALB) in front of web
##################################################

# --- Security group for the load balancer ---

resource "aws_security_group" "alb" {
  name        = "${var.environment_name}-alb"
  description = "Load balancer"
  vpc_id      = data.aws_vpc.primary.id
  tags        = { Name = "${var.environment_name}-alb" }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from anywhere"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from anywhere"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# These two rules refer to security groups, not IP addresses: "anything in
# the ALB group may talk to anything in the web group on port 80".
resource "aws_vpc_security_group_egress_rule" "alb_to_web" {
  security_group_id            = aws_security_group.alb.id
  description                  = "HTTP to the web instance"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.web.id
}

resource "aws_vpc_security_group_ingress_rule" "web_http_from_alb" {
  security_group_id            = aws_security_group.web.id
  description                  = "HTTP from the load balancer"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.alb.id
}

# --- The load balancer ---
# Internet-facing, in both public subnets (an ALB needs at least two
# availability zones). AWS gives it a public IP address in each subnet. These
# addresses can change, so always use the DNS name, never an IP.

resource "aws_lb" "web" {
  name               = "${var.environment_name}-alb"
  internal           = false
  load_balancer_type = "application"
  subnets            = [data.aws_subnet.public_1a.id, data.aws_subnet.public_1b.id]
  security_groups    = [aws_security_group.alb.id]

  # Reject requests with malformed HTTP headers.
  drop_invalid_header_fields = true

  tags = { Name = "${var.environment_name}-alb" }
}

# --- Target group: where the load balancer sends requests ---

resource "aws_lb_target_group" "web" {
  name                 = "${var.environment_name}-web"
  target_type          = "instance"
  protocol             = "HTTP"
  port                 = 80
  vpc_id               = data.aws_vpc.primary.id
  deregistration_delay = 30

  # The ALB only sends traffic to the instance while this check passes.
  health_check {
    protocol            = "HTTP"
    path                = "/"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

resource "aws_lb_target_group_attachment" "web" {
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web.id
  port             = 80
}

# --- Listeners ---
# HTTPS on port 443: the ALB decrypts the request with your certificate and
# forwards it to the web instance as plain HTTP, inside the VPC.

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.web.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = aws_acm_certificate_validation.web.certificate_arn

  # TLS 1.2 and 1.3 only. Set it explicitly: the AWS default allows older,
  # weaker settings.
  ssl_policy = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}

# HTTP on port 80: no longer forwarded. Every request gets a permanent
# redirect to the same address over HTTPS.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.web.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      protocol    = "HTTPS"
      port        = "443"
      status_code = "HTTP_301"
    }
  }
}
