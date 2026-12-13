#!/usr/bin/env bash
# pipeline_homework.sh — pro09: мини-CI/CD (публикация → деплой → проверка), самодостаточный
# Использование: ./pipeline_homework.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./pipeline_homework.sh <версия>}"
PASSWORD="aA12345!"   # пароль администратора
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"

echo "=== Этап 1: публикация $VERSION ==="
# код из решения pro02 (publish_homework.sh)
ART_NAME="myapp-$VERSION.tar.gz"
tar -czf "$ART_NAME" -C ../pro09-pipeline/myapp .
CODE=$(curl -s -u "admin:$PASSWORD" -o /dev/null -w "%{http_code}" \
  -T "$ART_NAME" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME")
if [[ "$CODE" == "201" ]]; then
  echo "Опубликовано: $REPO/myapp/$VERSION/$ART_NAME"
else
  echo "Ошибка публикации: HTTP $CODE" >&2
  exit 1
fi

echo "=== Этап 2: деплой ==="
# код из решения pro03 (deploy_homework.sh)
versions=$(curl -fsS -u "admin:$PASSWORD" "$ART_URL/api/storage/$REPO/myapp/" \
  | grep -o '"uri" : "/[^"]*"' \
  | sed 's#"uri" : "/##; s#"##' \
  | sort -V)
latest=$(echo "$versions" | tail -n 1)
echo "Последняя версия: $latest"
file="myapp-$latest.tar.gz"
curl -fsS -u "admin:$PASSWORD" -o "/tmp/$file" \
  "$ART_URL/$REPO/myapp/$latest/$file"
rm -rf deploy && mkdir deploy
tar -xzf "/tmp/$file" -C deploy
echo "Развёрнута версия: $(cat deploy/VERSION)"

echo "=== Этап 3: проверка ==="
ACTUAL=$(cat deploy/VERSION)
if [[ "$ACTUAL" == "$VERSION" ]]; then
  echo "OK: в продуктиве версия $ACTUAL"
else
  echo "ПРОВАЛ: просили $VERSION, а развернулась $ACTUAL" >&2
  exit 1
fi
