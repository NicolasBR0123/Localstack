# LocalStack no Ubuntu (WSL 2)

Guia rápido para instalar e executar o LocalStack no Ubuntu pelo WSL 2, usando Docker Desktop como mecanismo de contêineres.

## O que você precisa

- Windows com WSL 2 e Ubuntu instalado.
- Docker Desktop instalado e em execução no Windows.
- Node.js e npm no Ubuntu/WSL.
- Conta LocalStack. O plano Hobby é gratuito para uso pessoal e não comercial.

> O LocalStack roda dentro de um contêiner Docker. O pacote `lstk` instala o CLI, mas não instala o Docker.

## 1. Ative Docker Desktop no Ubuntu/WSL

No Docker Desktop, abra **Settings → Resources → WSL Integration** e habilite a integração para a distribuição Ubuntu. Aplique as mudanças.

Feche as janelas do Ubuntu. Em seguida, no **PowerShell do Windows** (não no terminal Ubuntu), execute:

```powershell
wsl --shutdown
```

Abra o Ubuntu novamente e verifique a conexão:

```bash
docker --version
docker info
```

Se `docker info` exibir os detalhes do servidor sem erro, o Docker está acessível no WSL.

## 2. Instale o LocalStack CLI

No Ubuntu:

```bash
npm install -g @localstack/lstk
lstk --version
```

A instalação global não cria arquivos na pasta atual; por isso `ls` pode continuar mostrando a pasta vazia.

## 3. Inicie o LocalStack

```bash
lstk start
```

Na primeira execução, o CLI pode abrir o navegador para autenticação. Entre na sua conta e conclua o fluxo. O token pessoal precisa ter licença AWS atribuída no workspace. No plano Hobby, confira na página **Auth Tokens** se aparece **AWS · Hobby**.

Não publique o token no Git, em prints ou em mensagens. Se ele for exposto, regenere-o na conta LocalStack.

## 4. Verifique e use

Com o LocalStack iniciado, o endpoint padrão é:

```text
http://localhost:4566
```

Verifique o estado e os logs:

```bash
lstk status
lstk logs
```

Para parar a instância:

```bash
lstk stop
```

## Teste opcional com AWS CLI

O endpoint local não usa uma conta AWS real. Credenciais de exemplo podem ser usadas nos clientes locais. Com AWS CLI instalado:

```bash
AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test \
aws --endpoint-url=http://localhost:4566 s3 mb s3://meu-bucket
```

Se você usa o wrapper incluído no LocalStack CLI, pode executar comandos AWS com `lstk aws`.

## Problemas comuns

### `docker: command not found` no Ubuntu

A integração WSL do Docker Desktop não está ativa para a distribuição Ubuntu, ou o WSL ainda não foi reiniciado. Ative a integração nas configurações do Docker Desktop e execute `wsl --shutdown` pelo PowerShell.

### `permission denied` ao acessar `/var/run/docker.sock`

Em uma instalação nativa do Docker Engine no Ubuntu, confira se o usuário está no grupo `docker`:

```bash
id -nG
```

Se necessário:

```bash
sudo usermod -aG docker "$USER"
```

Feche o Ubuntu e abra-o novamente para atualizar os grupos. O grupo `docker` concede privilégios equivalentes a administrador; habilite-o apenas em uma máquina em que você confia.

### `docker info` funciona, mas `lstk doctor` diz `container.engine.unreachable`

O comando `docker` e o `lstk` podem estar tentando acessar mecanismos diferentes. No Windows, prefira usar somente a integração WSL do Docker Desktop para essa distro. Evite misturar o Docker Engine instalado dentro do Ubuntu com Docker Desktop enquanto diagnostica a conexão.

Rode:

```bash
docker context show
docker context inspect
lstk --json doctor
```

O endpoint do Docker precisa estar acessível ao CLI. Se o diagnóstico continuar falhando, consulte a [documentação de troubleshooting do `lstk`](https://docs.localstack.cloud/aws/developer-tools/running-localstack/lstk/faq-and-troubleshooting/).

### `licensing.license.not_assigned`

Confira na página **Auth Tokens** se o token usado está ligado a uma licença **AWS · Hobby** no workspace. Gere um token novo se o anterior foi exposto. Não cole tokens em issues públicas ou no README.

### Instalação do Docker Engine diretamente no Ubuntu

Também é possível instalar Docker Engine pelos [passos oficiais para Ubuntu](https://docs.docker.com/engine/install/ubuntu/). Nesse caso, inicie o daemon no Ubuntu e confira `docker info`. No WSL, o `wsl --shutdown` para reiniciar a distribuição deve ser executado pelo PowerShell do Windows, não dentro do Ubuntu.

## Referências

- [Instalação do LocalStack](https://docs.localstack.cloud/aws/getting-started/installation/)
- [Autenticação e Auth Token](https://docs.localstack.cloud/aws/getting-started/auth-token/)
- [Docker Desktop com WSL 2](https://docs.docker.com/desktop/features/wsl/)
- [Troubleshooting do `lstk`](https://docs.localstack.cloud/aws/developer-tools/running-localstack/lstk/faq-and-troubleshooting/)

