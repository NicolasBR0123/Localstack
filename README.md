# LocalStack no Ubuntu com WSL 2

Suba uma instância local para desenvolver com serviços da AWS. O script inicia o LocalStack em segundo plano no Docker e imprime o endereço da API quando a verificação de saúde passa.

**Cada execução do script recria o ambiente.** Use-o para começar do zero. Para apenas parar e voltar a ligar o mesmo contêiner, veja os comandos de uso diário abaixo.

## Primeira execução

No terminal do Ubuntu, você precisa de Bash, Docker em execução, curl e Python 3. Confira se o seu usuário consegue acessar o Docker com `docker info`. Para instalar o Docker Engine diretamente no Ubuntu, siga o [guia oficial do Docker](https://docs.docker.com/engine/install/ubuntu/).

Entre na pasta do repositório que contém este README e o script. Para rodar com a porta local 4570:

```bash
bash ./localstack-install.sh --port 4570
```

Na primeira execução, o Docker baixa a imagem. Quando solicitado, cole seu **token pessoal do LocalStack** no terminal e pressione Enter. A digitação fica oculta. Se a variável `LOCALSTACK_AUTH_TOKEN` já estiver exportada, o script usa seu valor. Mantenha o token fora dos arquivos versionados. Na conta LocalStack, confira se **Auth Tokens → Emulator Access** mostra uma licença para AWS, por exemplo **AWS · Hobby**. [Guia de autenticação](https://docs.localstack.cloud/aws/getting-started/auth-token/)

Ao terminar, a saída esperada para esse exemplo é:

```text
LocalStack pronto em http://127.0.0.1:4570
```

## Instalar o comando e escolher a porta

Para usar o comando a partir de qualquer pasta, execute uma vez na raiz do repositório. Repita após atualizar o script:

```bash
sudo install -m 755 ./localstack-install.sh /usr/local/bin/localstack-install
```

Escolha **uma** das formas abaixo para iniciar. A porta interna do contêiner é sempre 4566. A opção controla a porta do Ubuntu, publicada apenas em `127.0.0.1`.

| Comando | Porta usada no Ubuntu |
| --- | --- |
| `localstack-install` | Tenta 4566. Se detectar que está ocupada, pede ao Docker uma porta livre. |
| `localstack-install --port 4570` | Solicita exatamente 4570. Se estiver ocupada, o Docker informa o conflito. |
| `localstack-install --port auto` | O Docker escolhe uma porta livre e o script mostra o endereço final. |
| `localstack-install --help` | Mostra as opções sem iniciar a instalação. |

O script atualiza a imagem antes de substituir o contêiner `lsaws-localstack`. A limpeza também abrange instâncias antigas desta instalação chamadas `lsaws-localstack-anterior-*` ou `stupefied_bardeen` que usem a imagem `localstack/localstack`. Os contêineres removidos perdem seus dados locais e volumes anônimos. A substituição acontece antes da tentativa de publicar a nova porta.

## Verificar a API e usar o endpoint

Descubra o endereço da instância em execução e consulte sua saúde, inclusive quando o Docker escolheu a porta automaticamente:

```bash
ENDPOINT="http://$(docker port lsaws-localstack 4566/tcp)"
curl -fsS "$ENDPOINT/_localstack/health" | python3 -m json.tool
```

O JSON mostra a versão e o estado de cada serviço. Se você tiver a AWS CLI instalada, pode usar o mesmo endpoint para listar os buckets S3 locais. Uma lista vazia é normal em um ambiente novo.

```bash
AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_DEFAULT_REGION=us-east-1 \
  aws --endpoint-url "$ENDPOINT" s3 ls
```

## Uso diário

| Ação | Comando |
| --- | --- |
| Consultar estado e portas | `docker ps -a --filter name=lsaws-localstack` |
| Ver as últimas mensagens | `docker logs --tail 40 lsaws-localstack` |
| Parar a instância | `docker stop lsaws-localstack` |
| Ligar o contêiner existente | `docker start lsaws-localstack` |

Reutilizar o contêiner não garante a persistência dos recursos AWS entre reinicializações. Consulte o campo `features.persistence` na resposta de saúde.

## Se aparecer um erro

- **Port is already allocated** — veja as portas publicadas com `docker ps`. Para recriar em uma porta livre, rode `localstack-install --port auto`.
- **Permission denied em docker.sock** — execute `docker info` com o mesmo usuário que roda o script. Para configurar acesso sem sudo, consulte os [passos do Docker para Linux](https://docs.docker.com/engine/install/linux-postinstall/).
- **licensing.license.not_assigned** — confira no workspace a licença AWS atribuída ao usuário do token. Se o token estiver exposto, regenere-o antes de tentar novamente.
- **Not Found ao abrir o endereço no navegador** — consulte o caminho `/_localstack/health` na porta exibida pelo script.
