# Contrato com o fiapx-infra-k8s, que cria o Secret da Video API a partir daqui.
# SecureString usa a chave gerenciada aws/ssm (gratuita).
resource "aws_ssm_parameter" "database_url" {
  #checkov:skip=CKV_AWS_337:Chave gerenciada aws/ssm; CMK fora do alcance da LabRole do Academy.
  name        = "${local.ssm_prefix}/db/database_url"
  description = "DATABASE_URL da Video API (Prisma, TLS obrigatorio)"
  type        = "SecureString"
  value = format(
    "postgresql://%s:%s@%s/%s?schema=public&sslmode=require&connection_limit=5&pool_timeout=20",
    aws_db_instance.this.username,
    random_password.master.result,
    aws_db_instance.this.endpoint,
    aws_db_instance.this.db_name,
  )
}
