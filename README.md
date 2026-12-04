# fiapx-infra-db

Infraestrutura como código do **banco da Video API** do FIAP X (Hackathon SOAT, fase 5):
um RDS PostgreSQL 16 privado, criptografado e com TLS obrigatório, em Terraform.

| Repositório | Papel |
| --- | --- |
| [fiapx-video-api](https://github.com/Xikin/fiapx-video-api) | Upload, status e download dos vídeos; único usuário deste banco |
| [fiapx-video-processor](https://github.com/Xikin/fiapx-video-processor) | Worker que extrai os frames |
| [fiapx-auth-lambda](https://github.com/Xikin/fiapx-auth-lambda) | Cadastro, login e API Gateway (usuários no DynamoDB) |
| fiapx-infra-k8s | VPC, EKS, RabbitMQ e Redis |
| **fiapx-infra-db** (este) | RDS PostgreSQL da Video API |

## Arquitetura

```mermaid
flowchart LR
    subgraph vpc["VPC · criada pelo fiapx-infra-k8s"]
        nodes["Nós do EKS<br/>pods da Video API"]
        subgraph priv["Subnets privadas"]
            rds[("RDS PostgreSQL 16<br/>db.t3.micro · gp3 20 GB<br/>criptografado · TLS obrigatório<br/>backup 7 dias")]
        end
    end
    ssm[("SSM Parameter Store<br/>/fiapx/&lt;env&gt;/")]

    ssm -->|"network/vpc_id<br/>network/private_subnet_ids<br/>eks/node_security_group_id"| rds
    nodes ==>|"5432 · TLS"| rds
    rds -->|"db/database_url (SecureString)"| ssm
    ssm -.->|"Secret da API no deploy"| nodes
```

- **Acesso por identidade, não por IP:** o security group do banco só aceita a porta 5432 vinda do
  security group dos nós do EKS. O banco não tem regra de saída.
- **TLS nas duas pontas:** `rds.force_ssl = 1` faz o servidor recusar conexão sem TLS, e a
  `DATABASE_URL` publicada já leva `sslmode=require`, que é o que a Video API exige em produção.
- **Senha:** gerada pelo Terraform e publicada no SSM como `SecureString`, nunca no código ou no log.
  Ela também fica em texto claro no state: o bucket do state precisa de acesso restrito.

## Contrato com os outros repositórios (SSM)

| Parâmetro | Quem publica | Quem lê |
| --- | --- | --- |
| `/fiapx/<env>/network/vpc_id` | fiapx-infra-k8s | este repositório |
| `/fiapx/<env>/network/private_subnet_ids` (separados por vírgula) | fiapx-infra-k8s | este repositório |
| `/fiapx/<env>/eks/node_security_group_id` | fiapx-infra-k8s | este repositório |
| `/fiapx/<env>/db/database_url` | este repositório | fiapx-infra-k8s, para o Secret da Video API |

Nenhuma stack lê o state da outra: o acoplamento é só esse contrato, visível no console da AWS.

## Decisões para o AWS Academy

| Escolha | Por quê |
| --- | --- |
| `db.t3.micro`, 20 GB gp3 | Cabem no free tier |
| `multi_az` e `deletion_protection` desligados (variáveis) | Dobrariam o custo e travariam o destroy, que no lab é rotina |
| `skip_final_snapshot` | O banco é recriado a cada sessão do lab. Atenção: o destroy apaga também os backups automáticos, sem volta |
| Chaves gerenciadas pela AWS (RDS, SSM) | A LabRole não administra KMS |
| Sem Enhanced Monitoring nem autenticação IAM | Exigem criar roles, o que a LabRole não permite |
| SSM em vez de Secrets Manager | Gratuito; rotação automática não é necessária no desafio |

Os itens do Checkov que não se aplicam estão pulados no próprio código, cada um com o motivo.

## Como rodar

Pré-requisitos: Terraform 1.10+, credenciais do Learner Lab e o fiapx-infra-k8s já aplicado.

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init \
  -backend-config="bucket=<bucket-do-state>" \
  -backend-config="region=us-east-1" \
  -backend-config="key=infra-db/prod/terraform.tfstate"
terraform apply
```

Testes das validações, sem AWS: `terraform init -backend=false && terraform test`.

Ordem dos deploys: `fiapx-infra-k8s` → `fiapx-infra-db` → `fiapx-video-api` e `fiapx-video-processor` → `fiapx-auth-lambda`.

## CI/CD

| Workflow | Quando | O que faz |
| --- | --- | --- |
| `ci.yml` | PR e push em `main` | `terraform fmt`, `validate`, `test`, Checkov e gitleaks; não precisa de AWS |
| `deploy.yml` | Merge em `main` ou manual (com opção de destroy) | `terraform apply` em prod; pulado com aviso se os secrets do lab não estiverem cadastrados |

Secrets do repositório: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`
(AWS Details → AWS CLI no Learner Lab, valem 4 h) e `TF_STATE_BUCKET`.
