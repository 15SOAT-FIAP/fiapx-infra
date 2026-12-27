# Contrato de recursos

Nomes e formatos que ligam a infraestrutura aos microsserviços. Renomear qualquer
item quebra quem depende dele.

> Os itens marcados como **proposta** dependem de acordo entre os donos dos serviços.

## Recursos

| Recurso | Identificador | Camada | Quem usa |
|---|---|---|---|
| VPC | tag `fiapx-vpc` | `network/` | EKS, banco, API Gateway |
| Subnets públicas | tag `fiapx-public-subnet-*` | `network/` | EKS |
| Subnets privadas | tag `fiapx-private-subnet-*` | `network/` | EKS, RDS, VPC Link |
| Security Group do EKS | tag `fiapx-eks-sg` | `network/` | EKS, API Gateway |
| Bucket de vídeos | `fiapx-videos-<account_id>` | `storage/` | API, processador |
| Fila de upload | `fiapx-video-uploaded` (DLQ `fiapx-video-uploaded-dlq`) | `messaging/` | S3 publica, processador consome |
| Fila de status | `fiapx-video-status` (DLQ `fiapx-video-status-dlq`) | `messaging/` | processador publica, API consome |

Os ADRs e o diagrama de sequência chamam as filas de `video-uploaded` e `video-status`. O nome
real na AWS e no LocalStack leva o prefixo `fiapx-`, e os serviços o recebem por variável de ambiente.

Região: `us-east-1`. Na AWS Academy os pods acessam S3 e SQS pela `LabRole` do nó,
sem chaves em variáveis de ambiente.

## Chaves no bucket

| Prefixo | Conteúdo | Quem grava | Chave (**proposta**) |
|---|---|---|---|
| `uploads/` | vídeo original | usuário, por URL pré-assinada gerada pela API | `uploads/{videoId}` |
| `results/` | `.zip` com as imagens | processador | `results/{videoId}.zip` |

As chaves não levam `userId` nem nome do arquivo: os dois ficam no banco da API, ligados ao `videoId` (UUID).

Só objetos em `uploads/` geram evento. Vídeos e resultados expiram em 7 dias, prazo **provisório**
que o time ainda precisa decidir. Depois dele, o `.zip` não pode mais ser baixado.

## Fila `fiapx-video-uploaded`

O corpo é a notificação nativa do S3. Campos relevantes:

```json
{
  "Records": [{
    "eventName": "ObjectCreated:Put",
    "eventTime": "2026-12-02T12:00:00.000Z",
    "s3": {
      "bucket": { "name": "fiapx-videos-123456789012" },
      "object": { "key": "uploads/3f2b9c1e-7a4d-4e8b-9f10-2c6d5a8b4e71", "size": 1048576 }
    }
  }]
}
```

O consumidor precisa:

- **Decodificar a chave** (URL encoding), como o S3 a envia. No formato acima não há caracteres
  que mudem com a codificação.
- **Ignorar o `s3:TestEvent`**, mensagem sem `Records` que o S3 envia ao configurar a notificação.
- **Ser idempotente**: a fila é Standard, entrega ao menos uma vez e sem garantia de ordem.
- **Apagar a mensagem só depois de concluir.** O visibility timeout é de 900 s; processamentos
  mais longos devem renová-lo com `ChangeMessageVisibility`.

Depois de 3 recebimentos sem sucesso, a mensagem vai para a `fiapx-video-uploaded-dlq`. Quem consome
essa DLQ é a API, que lê o `videoId` da chave, marca o vídeo como `FAILED` e envia o e-mail de erro.

## Fila `fiapx-video-status` (**proposta**)

```json
{
  "eventId": "uuid",
  "videoId": "uuid",
  "status": "PROCESSING | COMPLETED | FAILED",
  "resultKey": "results/3f2b9c1e-7a4d-4e8b-9f10-2c6d5a8b4e71.zip",
  "errorMessage": null,
  "occurredAt": "2026-12-02T12:00:00Z"
}
```

Sem ordem garantida: a API não deve voltar de `COMPLETED` ou `FAILED` para `PROCESSING`.

## Desenvolvimento local

```powershell
docker compose -f local/compose.yaml up -d --wait
```

Endpoint `http://localhost:4566`, bucket `fiapx-videos-000000000000`, mesmas filas,
credenciais fictícias. No S3 use acesso por caminho (*path style*).
