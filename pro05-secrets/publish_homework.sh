#!/usr/bin/env bash
# publish.sh — упаковка и публикация артефакта с проверкой результата
# Использование: ./publish.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./publish_homework.sh <версия>}"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"
ART_NAME="myapp-$VERSION.tar.gz"

# 1. упаковка каталога myapp в архив
tar -czf "$ART_NAME" -C myapp .

# 2. загружаем и запоминаем HTTP-код ответа
CODE=$(curl -s -u "admin:$PASSWORD" -o /dev/null -w "%{http_code}" \
  -T "$ART_NAME" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME")

# 3. код успешной загрузки
if [[ "$CODE" == "201" ]]; then
  echo "Опубликовано: $REPO/myapp/$VERSION/$ART_NAME"
else
  echo "Ошибка публикации: HTTP $CODE" >&2
  exit 1
fi

# Бонус: обратное скачивание и сверка sha256 (задания 9–10)
echo "Проверяем целостность: скачиваем обратно и сверяем sha256 ..."
LOCAL_SUM=$(shasum -a 256 "$ART_NAME" | awk '{print $1}')
curl -fsS -u "admin:$PASSWORD" -o "/tmp/$ART_NAME" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME"
REMOTE_SUM=$(shasum -a 256 "/tmp/$ART_NAME" | awk '{print $1}')
echo "sha256 (локально): $LOCAL_SUM"
echo "sha256 (скачано):  $REMOTE_SUM"