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

# Sem regra de saída de propósito: o provider remove o "permitir tudo" padrão ao criar o SG,
# e as respostas às conexões de entrada saem mesmo assim (SG é stateful).
