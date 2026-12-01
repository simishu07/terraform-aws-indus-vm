variable "app_code" {
  type        = string
  description = "Short lowercase application identifier (3-16 chars, e.g. airtel-noc)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,15}$", var.app_code))
    error_message = "app_code must match ^[a-z][a-z0-9-]{2,15}$."
  }
}

variable "environment" {
  type        = string
  description = "Target lifecycle environment."
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be one of: dev, test, prod."
  }
}

variable "size" {
  type        = string
  description = "T-shirt compute size (S=t3.medium, M=m6i.xlarge, L=m6i.2xlarge)."
  default     = "S"

  validation {
    condition     = contains(["S", "M", "L"], var.size)
    error_message = "size must be S, M, or L."
  }
}

variable "region" {
  type        = string
  description = "AWS region (India residency policy P1 enforces ap-south-1 or ap-south-2; DR Stacks may use ap-southeast-1)."
  default     = "ap-south-1"
}

variable "tenant" {
  type        = string
  description = "IndusTowers customer tenant attribution."
  default     = "airtel"

  validation {
    condition     = contains(["internal", "airtel", "vi", "other"], var.tenant)
    error_message = "tenant must be one of: internal, airtel, vi, other."
  }
}

variable "cost_center" {
  type        = string
  description = "FinOps cost center code (e.g. CC-AIRTEL-NOC-01). Leave empty only when demonstrating Policy P2 failure."
  default     = "CC-INDUS-001"
}

variable "owner_email" {
  type        = string
  description = "Technical owner email for accountability and drift alerts."
  default     = "noc-ops@industowers-demo.example"
}

variable "data_classification" {
  type        = string
  description = "Data sensitivity classification."
  default     = "internal"

  validation {
    condition     = contains(["public", "internal", "confidential", "restricted"], var.data_classification)
    error_message = "data_classification must be public, internal, confidential, or restricted."
  }
}

variable "tower_site_id" {
  type        = string
  description = "Optional IndusTowers site/circle code (e.g. DEL-IN-8821)."
  default     = "MUM-IN-0101"
}

variable "vpc_id" {
  type        = string
  description = "Target VPC ID. If null, resolves the account default VPC (enables zero-input No-Code UX)."
  default     = null
}

variable "subnet_id" {
  type        = string
  description = "Target Subnet ID. If null, selects a subnet from the resolved VPC."
  default     = null
}

variable "ami_id" {
  type        = string
  description = "Optional AMI ID. If null, resolves latest Amazon Linux 2023 AMI via SSM."
  default     = null
}

variable "allow_public_ip" {
  type        = bool
  description = "Whether to attach a public IP. Policy P4 blocks true for confidential/restricted data."
  default     = false
}

variable "allowed_https_cidrs" {
  type        = list(string)
  description = "Approved private CIDRs allowed to reach HTTPS (443)."
  default     = ["10.0.0.0/8"]
}

variable "extra_ssh_cidrs" {
  type        = list(string)
  description = "Optional SSH (22) CIDRs. Leave empty in production; passing 0.0.0.0/0 triggers Sentinel P4 block."
  default     = []
}

variable "kms_key_id" {
  type        = string
  description = "Optional customer-managed KMS Key ARN for EBS encryption (recommended for restricted data, Policy P5)."
  default     = null
}
