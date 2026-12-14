#!/usr/bin/env bash
set -euo pipefail

name="lsaws-localstack"
image="${LOCALSTACK_IMAGE:-localstack/localstack:latest}"
port=""

usage() {
  cat <<'USAGE'
Uso: localstack-install [--port <1..65535|auto>] [--help]

Opções:
  --port <N|auto>  Define a porta local em 127.0.0.1 (padrão: 4566, ou auto se ocupada)
  -h, --help       Mostra esta ajuda e sai

Variáveis de ambiente opcionais:
  LOCALSTACK_AUTH_TOKEN  Token do LocalStack (evita o prompt interativo)
  LOCALSTACK_IMAGE       Imagem Docker a usar (padrão: localstack/localstack:latest)
USAGE
}

while (( $# > 0 )); do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --port)
      if (( $# < 2 )); then
        echo "Erro: --port requer um valor." >&2
        usage >&2
        exit 2
      fi
      port="$2"
      shift 2
      ;;
    --port=*)
      port="${1#--port=}"
      shift
      ;;
    *)
      echo "Erro: opção desconhecida '$1'." >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -n "$port" && "$port" != "auto" ]]; then
  if [[ ! "$port" =~ ^[1-9][0-9]{0,4}$ ]] || (( port > 65535 )); then
    echo "Erro: porta inválida '$port' (use 1..65535 ou auto)." >&2
    exit 2
  fi
fi

for cmd in docker curl python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Erro: dependência obrigatória não encontrada: $cmd" >&2
    exit 1
  fi
done

if ! docker info >/dev/null 2>&1; then
  echo "Erro: não foi possível conectar ao Docker. Verifique se o Docker está em execução e se seu usuário tem permissão em /var/run/docker.sock." >&2
  exit 1
fi

if [[ -z "${LOCALSTACK_AUTH_TOKEN:-}" ]]; then
  read -rsp 'Token do LocalStack: ' LOCALSTACK_AUTH_TOKEN
  echo
fi
: "${LOCALSTACK_AUTH_TOKEN:?Informe o token do LocalStack}"
export LOCALSTACK_AUTH_TOKEN

# Conclui o download antes de interromper a instância em uso
docker pull "$image"

# Remove apenas o contêiner gerenciado por este script
existing_ids="$(
  {
    docker ps -aq --filter "name=^/${name}$"
    docker ps -aq --filter "label=local.lsaws.managed=yes"
  } | sort -u
)"
if [[ -n "$existing_ids" ]]; then
  # shellcheck disable=SC2086
  docker rm -fv $existing_ids >/dev/null
fi

if [[ -z "$port" ]]; then
  port=4566
  if ! python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 4566))' 2>/dev/null ||
     docker ps --format '{{.Ports}}' | grep -qE ':4566->'; then
    port=auto
  fi
fi

if [[ "$port" == "auto" ]]; then
  mapping="127.0.0.1::4566"
else
  mapping="127.0.0.1:${port}:4566"
fi

docker run -d \
  --name "$name" \
  --label local.lsaws.managed=yes \
  -p "$mapping" \
  -e LOCALSTACK_AUTH_TOKEN \
  -v localstack_data:/var/lib/localstack \
  -v /var/run/docker.sock:/var/run/docker.sock \
  "$image" >/dev/null

unset LOCALSTACK_AUTH_TOKEN

address="$(docker port "$name" 4566/tcp | head -n 1)"
url="http://${address}"

for ((i = 0; i < 60; i++)); do
  if [[ "$(docker inspect -f '{{.State.Running}}' "$name")" != "true" ]]; then
    echo "O contêiner '$name' encerrou durante a inicialização:" >&2
    docker logs --tail 30 "$name" >&2
    exit 1
  fi
  if curl -fsS --max-time 2 "$url/_localstack/health" 2>/dev/null |
     python3 -c 'import json, sys; sys.exit(not bool(json.load(sys.stdin).get("services")))' 2>/dev/null; then
    echo "LocalStack pronto em $url"
    exit 0
  fi
  sleep 1
done

echo "Inicialização não confirmada após 60s. Consulte: docker logs --tail 40 $name" >&2
exit 1
