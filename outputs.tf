output "db_endpoint" {
  description = "Endpoint host:porta do RDS"
  value       = aws_db_instance.this.endpoint
}

output "database_url_ssm_parameter" {
  description = "Parâmetro SSM com a DATABASE_URL (SecureString)"
  value       = aws_ssm_parameter.database_url.name
}
