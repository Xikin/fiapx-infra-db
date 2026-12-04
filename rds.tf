# Sem caracteres especiais: a senha entra na URL de conexão e %, #, ? e : quebram o parse.
resource "random_password" "master" {
  length  = 40
  special = false
}

resource "aws_db_subnet_group" "this" {
  name        = "${local.name}-db-subnets"
  description = "Subnets privadas da VPC do FIAP X"
  subnet_ids  = [for s in split(",", data.aws_ssm_parameter.private_subnet_ids.value) : trimspace(s)]
}

resource "aws_db_parameter_group" "this" {
  # name_prefix: com create_before_destroy, um nome fixo colide com o grupo antigo na troca.
  name_prefix = "${local.name}-pg${var.engine_version}-"
  family      = "postgres${var.engine_version}"
  description = "PostgreSQL do FIAP X"

  # Recusa conexão sem TLS no servidor, além da checagem da própria API.
  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }

  parameter {
    name  = "log_min_duration_statement"
    value = "1000"
  }

  parameter {
    name  = "log_connections"
    value = "1"
  }

  # O padrão (-1) grava os valores dos binds (e-mails, ids) no log das queries lentas.
  parameter {
    name  = "log_parameter_max_length"
    value = "0"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_db_instance" "this" {
  #checkov:skip=CKV_AWS_157:Multi-AZ dobra o custo; fica na variável multi_az, desligada no Academy.
  #checkov:skip=CKV_AWS_293:Proteção contra exclusão fica na variável deletion_protection; no Academy o destroy é rotina.
  #checkov:skip=CKV_AWS_161:Autenticação IAM no banco exige criar roles, o que a LabRole do Academy não permite.
  #checkov:skip=CKV_AWS_354:Performance Insights com a chave gerenciada pela AWS; CMK fora do alcance da LabRole.
  #checkov:skip=CKV2_AWS_60:Sem snapshot final de propósito: no Academy o banco é recriado a cada sessão.
  #checkov:skip=CKV_AWS_118:Enhanced Monitoring exige uma role de monitoramento, que a LabRole do Academy não permite criar.
  identifier = "${local.name}-postgres"

  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  db_name  = var.db_name
  username = var.db_username
  password = random_password.master.result
  port     = 5432

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.database.id]
  parameter_group_name   = aws_db_parameter_group.this.name

  publicly_accessible = false
  multi_az            = var.multi_az

  backup_retention_period = var.backup_retention_period
  backup_window           = "06:00-07:00" # UTC: 03h–04h em Brasília
  maintenance_window      = "sun:07:30-sun:08:30"

  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true

  performance_insights_enabled    = true
  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]

  deletion_protection = var.deletion_protection
  skip_final_snapshot = true
  apply_immediately   = true
}
