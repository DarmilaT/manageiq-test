terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  required_version = ">= 1.5.0"
}

# AWS Provider
provider "aws" {
  region = "us-east-1"
}

# Lookup the Outpost
data "aws_outpost" "selected" {
  id = "op-0f87c2c6671975b1e"
}

# Lookup the VPC
data "aws_vpc" "selected" {
  filter {
    name   = "tag:Name"
    values = ["VPC-edu"]
  }
}

# Lookup the subnet
data "aws_subnet" "public" {
  filter {
    name   = "tag:Name"
    values = ["edu-public"]
  }

  vpc_id = data.aws_vpc.selected.id
}

# Lookup the security group
data "aws_security_group" "selected" {
  filter {
    name   = "tag:Name"
    values = ["edu-sg"]
  }

  vpc_id = data.aws_vpc.selected.id
}

# Launch 2 Ubuntu EC2 instances on Outpost
resource "aws_instance" "ubuntu_instances" {
  count = 2

  ami = "ami-091138d0f0d41ff90"
  instance_type = "c7i.large"

  key_name = "manage-key"

  subnet_id              = data.aws_subnet.public.id
  vpc_security_group_ids = [data.aws_security_group.selected.id]

  # Enable only if the subnet supports public IP assignment
  associate_public_ip_address = true

  # Place instance on Outpost
  outpost_arn = data.aws_outpost.selected.arn

  user_data = <<-EOF
    #!/bin/bash
    apt-get update -y
  EOF

  tags = {
    Name = "ubuntu-ec2-outpost-${count.index + 1}"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Outputs
output "instance_ids" {
  description = "Instance IDs"
  value       = aws_instance.ubuntu_instances[*].id
}

output "instance_private_ips" {
  description = "Private IPs"
  value       = aws_instance.ubuntu_instances[*].private_ip
}

output "instance_public_ips" {
  description = "Public IPs"
  value       = aws_instance.ubuntu_instances[*].public_ip
}

output "outpost_arn" {
  description = "Outpost ARN"
  value       = data.aws_outpost.selected.arn
}

output "subnet_id" {
  description = "Subnet used"
  value       = data.aws_subnet.public.id
}