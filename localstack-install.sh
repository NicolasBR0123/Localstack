#!/usr/bin/env bash
set -euo pipefail

name=lsaws-localstack
image=localstack/localstack:latest
usage() { echo "Uso: localstack-install [--port 1..65535 | --port auto]"; }
port=
if (( $# )); then
  if [[ $1 == --help && $# == 1 ]]; then usage; exit 0; fi
  if [[ $# != 2 || $1 != --port ]]; then usage >&2; exit 2; fi
  port=$2
  if [[ $port != auto ]]; then
    if [[ ! $port =~ ^[1-9][0-9]{0,4}$ ]] || (( port > 65535 )); then
      usage >&2; exit 2
    fi
  fi
fi
docker info >/dev/null
if [[ -z ${LOCALSTACK_AUTH_TOKEN:-} ]]; then
  read -rsp 'Token do LocalStack: ' LOCALSTACK_AUTH_TOKEN
  echo
fi
: "${LOCALSTACK_AUTH_TOKEN:?Informe o token do LocalStack}"
export LOCALSTACK_AUTH_TOKEN

# Conclua o download antes de interromper a instância em uso.
docker pull "$image"
ids=$(docker ps -aq)
for id in $ids; do
  ref=$(docker inspect -f '{{.Config.Image}}' "$id")
  container=$(docker inspect -f '{{.Name}}' "$id")
  case "${ref#docker.io/}" in
    localstack/localstack|localstack/localstack:*|localstack/localstack@*) ;;
    *) continue ;;
  esac
  case "${container#/}" in
    lsaws-localstack|lsaws-localstack-anterior-*|stupefied_bardeen)
      docker rm -fv "$id" ;;
  esac
done

if [[ -z $port ]]; then
  port=4566
  if ! python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",4566))' 2>/dev/null ||
     docker ps --format '{{.Ports}}' | grep -E ':4566->' >/dev/null; then
    port=auto
  fi
fi
mapping="127.0.0.1:${port/auto/}:4566"
docker run -d --name "$name" --label local.lsaws.managed=yes \
  -p "$mapping" -e LOCALSTACK_AUTH_TOKEN \
  -v /var/run/docker.sock:/var/run/docker.sock "$image" >/dev/null
unset LOCALSTACK_AUTH_TOKEN
address=$(docker port "$name" 4566/tcp)
url="http://${address%%$'\n'*}"
for ((i=0; i<60; i++)); do
  [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]] || break
  if curl -fsS --max-time 2 "$url/_localstack/health" 2>/dev/null |
      python3 -c 'import json,sys; sys.exit(not bool(json.load(sys.stdin).get("services")))' 2>/dev/null; then
    echo "LocalStack pronto em $url"
    exit 0
  fi
  sleep 1
done
echo "Inicialização não confirmada. Consulte: docker logs --tail 40 $name" >&2
exit 1
