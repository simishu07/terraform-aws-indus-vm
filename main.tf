locals {
  sizes = {
    S = "t3.medium"
    M = "m6i.xlarge"
    L = "m6i.2xlarge"
  }

  name = "indus-${var.tenant}-${var.app_code}-${var.environment}"

  base_tags = {
    AppCode            = var.app_code
    Environment        = var.environment
    Tenant             = var.tenant
    OwnerEmail         = var.owner_email
    DataClassification = var.data_classification
    TowerSiteID        = var.tower_site_id
    Region             = var.region
    ManagedBy          = "Terraform"
    Source             = "HCP-Terraform"
  }

  # Omit CostCenter tag when cost_center == "" so Policy P2 (mandatory-tags) can be demonstrated cleanly.
  common_tags = var.cost_center != "" ? merge(local.base_tags, { CostCenter = var.cost_center }) : local.base_tags
}

data "aws_vpc" "default" {
  count   = var.vpc_id == null ? 1 : 0
  default = true
}

locals {
  resolved_vpc_id = var.vpc_id != null ? var.vpc_id : data.aws_vpc.default[0].id
}

data "aws_subnets" "resolved" {
  count = var.subnet_id == null ? 1 : 0
  filter {
    name   = "vpc-id"
    values = [local.resolved_vpc_id]
  }
}

data "aws_ssm_parameter" "al2023" {
  count = var.ami_id == null ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  resolved_subnet_id = var.subnet_id != null ? var.subnet_id : data.aws_subnets.resolved[0].ids[0]
  resolved_ami_id    = var.ami_id != null ? var.ami_id : data.aws_ssm_parameter.al2023[0].value
}

resource "aws_security_group" "this" {
  name_prefix = "${local.name}-sg-"
  description = "IndusTowers standard VM security group (${var.tenant}/${var.app_code})"
  vpc_id      = local.resolved_vpc_id

  tags = merge(local.common_tags, {
    Name = "${local.name}-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "https" {
  for_each          = toset(var.allowed_https_cidrs)
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = each.value
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS from approved internal CIDR"

  tags = local.common_tags
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  for_each          = toset(var.extra_ssh_cidrs)
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = each.value
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "SSH ingress rule (flagged by Sentinel P4 if 0.0.0.0/0)"

  tags = local.common_tags
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Outbound HTTPS/package updates"

  tags = local.common_tags
}

resource "aws_instance" "this" {
  ami                         = local.resolved_ami_id
  instance_type               = local.sizes[var.size]
  subnet_id                   = local.resolved_subnet_id
  vpc_security_group_ids      = [aws_security_group.this.id]
  associate_public_ip_address = var.allow_public_ip

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted   = true
    kms_key_id  = var.kms_key_id
    volume_type = "gp3"
    volume_size = 20
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    hostnamectl set-hostname "${local.name}"
    cat >/etc/indus-metadata.json <<META
    {
      "app_code": "${var.app_code}",
      "tenant": "${var.tenant}",
      "environment": "${var.environment}",
      "tower_site_id": "${var.tower_site_id}"
    }
    META
  EOF

  tags = merge(local.common_tags, {
    Name = local.name
  })
}

# Continuous Validation (Act 7): continuously verifies runtime posture after apply
check "imds_and_encryption_posture" {
  assert {
    condition     = aws_instance.this.metadata_options[0].http_tokens == "required" && aws_instance.this.root_block_device[0].encrypted == true
    error_message = "Continuous Validation failed: IMDSv2 or root EBS encryption drifted on ${local.name}."
  }
}
