output "instance_id" {
  description = "Provisioned EC2 instance ID."
  value       = aws_instance.this.id
}

output "instance_name" {
  description = "Standardized IndusTowers workload name."
  value       = local.name
}

output "instance_type" {
  description = "Resolved EC2 instance type."
  value       = aws_instance.this.instance_type
}

output "private_ip" {
  description = "Private IP address."
  value       = aws_instance.this.private_ip
}

output "security_group_id" {
  description = "Attached security group ID (used in Act 7 drift simulation)."
  value       = aws_security_group.this.id
}

output "applied_tags" {
  description = "Standardized telco FinOps and governance tags."
  value       = local.common_tags
}
