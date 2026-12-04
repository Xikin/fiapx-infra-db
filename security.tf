# Só os nós do EKS (pods da Video API) falam com o banco; nada de faixa de IP.
resource "aws_security_group" "database" {
  name        = "${local.name}-db"
  description = "RDS PostgreSQL do FIAP X"
  vpc_id      = data.aws_ssm_parameter.vpc_id.value
}

resource "aws_vpc_security_group_ingress_rule" "from_eks_nodes" {
  security_group_id = aws_security_group.database.id
  description       = "PostgreSQL a partir dos nos do EKS"

  referenced_security_group_id = data.aws_ssm_parameter.node_security_group_id.value
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}

# Regra explícita para o SG não herdar o "permitir tudo" de saída.
resource "aws_vpc_security_group_egress_rule" "database_none" {
  security_group_id = aws_security_group.database.id
  description       = "Sem trafego de saida iniciado pelo banco"

  cidr_ipv4   = "127.0.0.1/32"
  ip_protocol = "-1"
}
