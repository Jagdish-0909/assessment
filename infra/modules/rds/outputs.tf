output "endpoint" {
  description = "RDS instance endpoint"
  value       = aws_db_instance.main.endpoint
}

output "address" {
  description = "RDS instance hostname"
  value       = aws_db_instance.main.address
}

output "port" {
  description = "RDS instance port"
  value       = aws_db_instance.main.port
}

output "db_password_ssm_arn" {
  description = "SSM parameter ARN for the database password"
  value       = aws_ssm_parameter.db_password.arn
}
