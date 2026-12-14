# LocalStack no Ubuntu com WSL 2

Suba uma instância local do **LocalStack** para desenvolver e testar serviços da AWS no Ubuntu com WSL 2 (ou Linux). O script inicia o contêiner em segundo plano no Docker, valida o endpoint `/_localstack/health` e exibe a URL pronta para uso.

> **Atenção:** cada execução do script recria o contêiner `lsaws-localstack`, preservando o volume Docker nomeado `localstack_data` (montado em `/var/lib/localstack`). Para apenas parar e iniciar a mesma instância no dia a dia, use os comandos da seção [Uso diário](#uso-diário).

## Pré-requisitos

- **Bash**, **Docker** em execução, **curl** e **Python 3**
- Acesso ao Docker sem `sudo` (teste com `docker info`)
- Conta no [LocalStack](https://app.localstack.cloud) com um **Auth Token** e uma licença atribuída ao seu usuário (ex.: **AWS · Hobby** em **Auth Tokens → Emulator Access**) — veja o [guia oficial de autenticação](https://docs.localstack.cloud/aws/getting-started/auth-token/)

Se ainda não tem o Docker instalado no Ubuntu, siga o [guia oficial do Docker Engine](https://docs.docker.com/engine/install/ubuntu/) ou habilite a integração com WSL no Docker Desktop.

## Primeira execução

Na pasta do repositório, execute:

```bash
./localstack-install.sh
```

Na primeira execução, o Docker baixa a imagem `localstack/localstack:latest`. Quando solicitado, cole seu **token pessoal do LocalStack** e pressione Enter (a digitação fica oculta).

- Se a variável `LOCALSTACK_AUTH_TOKEN` já estiver exportada no terminal, o script usa o valor automaticamente.
- Nunca versione seu token em arquivos do repositório.

Saída esperada quando tudo sobe corretamente:

```text
LocalStack pronto em http://127.0.0.1:4566
```

## Instalar como comando global e escolher a porta

Para usar `localstack-install` a partir de qualquer diretório (repita após atualizar o script):

```bash
sudo install -m 755 ./localstack-install.sh /usr/local/bin/localstack-install
```

A porta interna do contêiner é sempre `4566`. As opções abaixo controlam a porta publicada em `127.0.0.1`:

| Comando | Comportamento |
| --- | --- |
| `localstack-install` | Usa a porta `4566`. Se estiver ocupada, escolhe uma porta livre automaticamente. |
| `localstack-install --port 4570` | Publica exatamente na porta `4570` (falha se já estiver em uso). |
| `localstack-install --port auto` | Deixa o Docker escolher uma porta livre e exibe a URL final. |
| `localstack-install --help` | Exibe as opções e variáveis de ambiente suportadas. |

### Variáveis de ambiente opcionais

- `LOCALSTACK_AUTH_TOKEN`: informa o token sem prompt interativo.
- `LOCALSTACK_IMAGE`: permite fixar uma tag específica da imagem (padrão: `localstack/localstack:latest`).

O script sempre baixa a imagem antes de substituir o contêiner gerenciado (`lsaws-localstack` / label `local.lsaws.managed=yes`). Ao recriar, apenas a camada efêmera do contêiner e eventuais volumes anônimos da instância anterior são removidos; o volume persistente `localstack_data` (`/var/lib/localstack`) é mantido.

## Verificar a API e testar com a AWS CLI

Descubra o endereço ativo (funciona inclusive com `--port auto`) e consulte o status dos serviços:

```bash
ENDPOINT="http://$(docker port lsaws-localstack 4566/tcp | head -n 1)"
curl -fsS "$ENDPOINT/_localstack/health" | python3 -m json.tool
```

Se tiver a AWS CLI instalada, teste listando os buckets S3 locais (uma lista vazia é esperada em um ambiente novo):

```bash
AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_DEFAULT_REGION=us-east-1 \
  aws --endpoint-url "$ENDPOINT" s3 ls
```

## Uso diário

| Ação | Comando |
| --- | --- |
| Consultar estado e portas | `docker ps -a --filter name=lsaws-localstack` |
| Ver os últimos logs | `docker logs --tail 40 lsaws-localstack` |
| Parar a instância | `docker stop lsaws-localstack` |
| Iniciar o contêiner existente | `docker start lsaws-localstack` |
| Remover a instância (mantém o volume) | `docker rm -fv lsaws-localstack` |
| Apagar os dados persistidos (após remover) | `docker volume rm localstack_data` |

O contêiner monta o volume nomeado `localstack_data` em `/var/lib/localstack` para manter os dados do LocalStack entre reinicializações e recriações do contêiner (o `docker rm -fv` remove apenas volumes anônimos). Ainda assim, a persistência dos recursos AWS depende de o recurso estar ativo na sua imagem/licença (verifique o campo `features.persistence` em `/_localstack/health`).

## Solução de problemas

- **`Port is already allocated`** — veja quais portas estão ocupadas com `docker ps` ou rode `localstack-install --port auto`.
- **`Permission denied` em `/var/run/docker.sock`** — teste `docker info` com o mesmo usuário. Para usar Docker sem `sudo` no Linux, siga os [passos pós-instalação do Docker](https://docs.docker.com/engine/install/linux-postinstall/).
- **`licensing.license.not_assigned`** — no painel [app.localstack.cloud](https://app.localstack.cloud), atribua uma licença AWS (ex.: **Hobby**) ao seu usuário em **Auth Tokens → Emulator Access** (ou **Settings → Users & Licenses**). Se o token tiver sido exposto, regenere-o antes de tentar novamente.
- **`Not Found` ao abrir o endereço no navegador** — acesse o caminho `/_localstack/health` na porta exibida pelo script.
