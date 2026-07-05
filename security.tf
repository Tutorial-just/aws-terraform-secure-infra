resource "aws_security_group" "web" {
  name_prefix = "${var.project_name}-web-"
  description = "Security group for the CloudOps lab EC2 instance"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-web-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "ssh_from_admin" {
  security_group_id = aws_security_group.web.id
  description       = "Allow SSH only from administrator public IP"

  cidr_ipv4   = var.admin_cidr
  from_port   = 22
  ip_protocol = "tcp"
  to_port     = 22

  tags = {
    Name = "ssh-from-admin-ip"
  }
}

resource "aws_vpc_security_group_ingress_rule" "http_from_internet" {
  security_group_id = aws_security_group.web.id
  description       = "Allow HTTP from the Internet"

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 80
  ip_protocol = "tcp"
  to_port     = 80

  tags = {
    Name = "http-from-internet"
  }
}

resource "aws_vpc_security_group_egress_rule" "all_outbound" {
  security_group_id = aws_security_group.web.id
  description       = "Allow outbound traffic"

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  tags = {
    Name = "all-outbound"
  }
}