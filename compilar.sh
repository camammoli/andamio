#!/bin/sh
# Compila ANDAMIO.BAS con QB64-PE y deja el ejecutable ANDAMIO al lado. QB64-PE en $QB64PE (por defecto ~/Programas/qb64pe).
set -e
QB="${QB64PE:-$HOME/Programas/qb64pe}"
f=$(realpath "$(dirname "$0")/ANDAMIO.BAS")
cd "$QB" && ./qb64pe -x "$f" -o "${f%.*}"
echo "Listo: ${f%.*}"
