output "instance_id" {
  description = "ID of the EC2 instance (use with `aws ssm start-session`)."
  value       = aws_instance.main.id
}

output "instance_public_ip" {
  description = "Public IP address of the EC2 instance."
  value       = aws_instance.main.public_ip
}

output "vpc_id" {
  description = "ID of the created VPC."
  value       = aws_vpc.main.id
}

output "security_group_id" {
  description = "ID of the instance security group."
  value       = aws_security_group.instance.id
}
