#!/usr/bin/env bash
# Publica o site em collab-flow.org (GitHub Pages, branch main).
# Uso: ./deploy.sh ["mensagem do commit"]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

DOMINIO="collab-flow.org"
MENSAGEM="${1:-Atualiza site CollabFlow}"

erro() { echo "Erro: $*" >&2; exit 1; }

[ "$(git branch --show-current)" = "main" ] || erro "mude para a branch main antes de publicar."

TEM_BUILD=false
if [ -f package.json ]; then
  SCRIPT_BUILD="$(npm pkg get scripts.build)"
  [ "$SCRIPT_BUILD" = "{}" ] || TEM_BUILD=true
fi

CNAME_ARQ="CNAME"
if $TEM_BUILD; then
  mkdir -p public
  CNAME_ARQ="public/CNAME"
fi
if [ ! -f "$CNAME_ARQ" ] || [ "$(cat "$CNAME_ARQ")" != "$DOMINIO" ]; then
  printf '%s' "$DOMINIO" > "$CNAME_ARQ"
  echo "CNAME corrigido em $CNAME_ARQ."
fi

if $TEM_BUILD; then
  npm run build
fi

PENDENTES="$(git status --porcelain)"
if [ -n "$PENDENTES" ]; then
  git add -A
  # O repositório é público: não deixa um .env ir junto por engano.
  SENSIVEIS="$(git diff --cached --name-only --diff-filter=d | grep -E '(^|/)\.env($|\.)|\.(pem|key)$' | grep -vE '\.env\.example$' || true)"
  if [ -n "$SENSIVEIS" ]; then
    git reset -q
    erro "arquivo sensível encontrado, nada foi enviado. Inclua no .gitignore: $SENSIVEIS"
  fi
  git commit -m "$MENSAGEM"
elif [ -z "$(git log origin/main..main --oneline)" ]; then
  echo "Nada para enviar: não há alterações pendentes."
  exit 0
else
  echo "Sem alterações novas. Enviando commits locais que ainda não foram publicados."
fi

git push origin main
echo "Enviado. O GitHub Pages atualiza https://$DOMINIO em alguns minutos."
