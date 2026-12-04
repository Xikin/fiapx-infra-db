variable "region" {
  description = "Região AWS; a mesma do fiapx-infra-k8s"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Prefixo do nome de todos os recursos"
  type        = string
  default     = "fiapx"
}

variable "environment" {
  description = "Ambiente lógico (homolog ou prod)"
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["homolog", "prod"], var.environment)
    error_message = "environment deve ser 'homolog' ou 'prod'."
  }
}

variable "engine_version" {
  description = "Só a versão major do PostgreSQL; os patches vêm do auto_minor_version_upgrade"
  type        = string
  default     = "16"
}

variable "instance_class" {
  description = "db.t3.micro cabe no free tier (750 h/mês)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento inicial em GB (o free tier cobre 20)"
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "O RDS exige no mínimo 20 GB em gp3."
  }
}

variable "max_allocated_storage" {
  description = "Teto do autoscaling de storage; 0 desliga"
  type        = number
  default     = 50
}

variable "db_name" {
  description = "Nome do banco da Video API"
  type        = string
  default     = "fiapx_videos"
}

variable "db_username" {
  description = "Usuário master ('admin' e 'postgres' são reservados pelo RDS)"
  type        = string
  default     = "fiapx"
}

variable "backup_retention_period" {
  description = "Dias de backup automático; 0 desliga"
  type        = number
  default     = 7
}

variable "multi_az" {
  description = "Standby em outra AZ; dobra o custo, por isso desligado no Academy"
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "Impede o destroy; desligado porque no Academy destruir entre sessões é rotina"
  type        = bool
  default     = false
}
