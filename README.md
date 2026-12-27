# fiapx-infra

Infraestrutura da plataforma de processamento de vídeos **FIAP X** (Hackathon SOAT),
provisionada com **Terraform** na AWS Academy e implantada por **GitHub Actions**.

## Camadas

Cada diretório é uma raiz Terraform com state próprio no bucket `fiapx-tfstate-<account_id>`.

| Diretório | State | Conteúdo |
|---|---|---|
| `network/` | `network/terraform.tfstate` | VPC, subnets em 2 AZs, Internet e NAT Gateway, endpoint do S3, Security Groups |
| `messaging/` | `messaging/terraform.tfstate` | Filas SQS `video-uploaded` e `video-status`, cada uma com DLQ |
| `storage/` | `storage/terraform.tfstate` | Bucket de vídeos, CORS, expiração e evento para a fila de upload |

As camadas se ligam por nomes e tags, descritos em
[`docs/CONTRATO-RECURSOS.md`](docs/CONTRATO-RECURSOS.md), sem `terraform_remote_state`.

## Restrições do AWS Academy

- O bucket de vídeos é criado por uma stack do CloudFormation (`fiapx-videos-bucket`), porque a
  política do lab nega `s3:GetBucketObjectLockConfiguration`, que o recurso `aws_s3_bucket` lê.
  A stack só apaga o bucket vazio: antes de um `destroy` local, rode
  `aws s3 rm s3://fiapx-videos-<account_id> --recursive`. O `destroy.yml` já faz isso.
- O envio de e-mail pelo SES é negado para a `LabRole` (`ses:SendEmail` e `ses:SendRawEmail`).
  Por isso a API notifica pelo Resend ([ADR-0001](https://github.com/15SOAT-FIAP/ms-fiapx-video-api/blob/main/docs/adr/0001-usar-o-resend-para-notificar-o-cliente.md)).

## Fluxo do upload

```mermaid
flowchart LR
    U[Usuário] -->|URL pré-assinada| S3[(Bucket de vídeos<br/>uploads/)]
    S3 -->|ObjectCreated| Q1[fiapx-video-uploaded]
    Q1 --> P[ms-fiapx-video-processor]
    Q1 -.3 falhas.-> D1[DLQ]
    D1 --> A
    P -->|results/| S3
    P --> Q2[fiapx-video-status]
    Q2 --> A[ms-fiapx-video-api]
    Q2 -.5 falhas.-> D2[DLQ]
```

## Ordem de execução

`network` e `messaging` são independentes. `storage` precisa de `messaging`, porque o S3
valida a fila ao configurar a notificação. Para destruir: `storage`, depois `messaging`;
`network` por último quando houver recursos dentro da VPC.

## Pipelines

| Workflow | Quando | O que faz |
|---|---|---|
| `validate.yml` | PR e push na `main` | `fmt`, `validate` e `terraform test`, sem AWS |
| `pr-plan.yml` | PR | comenta o plano; é ignorado com aviso se a sessão do Academy expirou |
| `deploy.yml` | manual ou `workflow_call` | aplica uma camada ou todas |
| `destroy.yml` | manual ou `workflow_call` | destrói uma camada ou todas |

Secrets da organização: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`
(renovar a cada sessão), `AWS_ACCOUNT_ID` e `DISCORD_WEBHOOK_URL`.

## Execução local

Requer Terraform `>= 1.15`. A camada precisa do bucket de state já criado
(o `deploy.yml` cria na primeira execução).

```bash
cd network
cp backend.hcl.example backend.hcl   # preencha o account_id
terraform init -backend-config=backend.hcl
terraform plan
```

Testes, sem credenciais:

```bash
terraform init -backend=false
terraform test
```

Para S3 e SQS locais, veja [o contrato](docs/CONTRATO-RECURSOS.md#desenvolvimento-local).
