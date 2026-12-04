# Providers mockados: roda sem AWS (terraform init -backend=false && terraform test).
mock_provider "aws" {}
mock_provider "random" {}

run "defaults_validos" {
  command = plan

  assert {
    condition     = aws_db_parameter_group.this.family == "postgres16"
    error_message = "family deveria seguir engine_version."
  }
}

run "rejeita_usuario_que_quebra_a_url" {
  command = plan
  variables { db_username = "fi@px" }
  expect_failures = [var.db_username]
}

run "rejeita_engine_version_com_minor" {
  command = plan
  variables { engine_version = "16.4" }
  expect_failures = [var.engine_version]
}

run "rejeita_teto_de_storage_menor_que_o_inicial" {
  command = plan
  variables { max_allocated_storage = 20 }
  expect_failures = [var.max_allocated_storage]
}
