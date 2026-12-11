#!/bin/bash
# Convierte ProDrafts a PDF y sincroniza el resultado con Google Drive.
# La configuración se lee del archivo .env situado junto a este script.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${ENV_FILE:-$SCRIPT_DIR/.env}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Error: no existe $ENV_FILE (copia .env.example a .env)" >&2
  exit 1
fi
# shellcheck source=/dev/null
source "$ENV_FILE"

# Variables obligatorias
: "${INPUT_DIR:?Falta INPUT_DIR en .env}"
: "${OUTPUT_DIR:?Falta OUTPUT_DIR en .env}"
: "${GDRIVE_DEST:?Falta GDRIVE_DEST en .env}"

# Variables opcionales
PYTHON_BIN="${PYTHON_BIN:-$SCRIPT_DIR/.venv/bin/python3}"
RCLONE_BIN="${RCLONE_BIN:-/usr/bin/rclone}"
LOG_DIR="${LOG_DIR:-$SCRIPT_DIR}"
MAX_DELETE="${MAX_DELETE:-50}"
CLEANUP_DIR="${CLEANUP_DIR:-/mnt/backup_disk/educacio}"

mkdir -p "$LOG_DIR"

# Antepone fecha, hora y sangría a cada línea
con_fecha() {
  local line
  while IFS= read -r line || [[ -n "$line" ]]; do
    printf '    [%(%Y-%m-%d %H:%M:%S)T] %s\n' -1 "$line"
  done
}

# 1. Convertir a PDF
{
  printf '\n========== Ejecución: %(%Y-%m-%d %H:%M:%S)T ==========\n' -1
  status=0
  {
    if [[ ! -d "$INPUT_DIR" ]]; then
      echo "Error: no existe la carpeta de origen: $INPUT_DIR"
      exit 1
    fi
    PYTHONUNBUFFERED=1 "$PYTHON_BIN" "$SCRIPT_DIR/prodrafts2pdf.py" \
      "$INPUT_DIR" --out-dir "$OUTPUT_DIR" -r
  } 2>&1 | con_fecha || status=$?
  printf -- '---------- Fin: %(%Y-%m-%d %H:%M:%S)T (exit=%d) ----------\n' -1 "$status"
  [[ $status -eq 0 ]] || exit "$status"
} >> "$LOG_DIR/export.log" 2>&1

# 2. Sincronizar con Google Drive
{
  echo "=== Inicio: $(date) ==="
  "$RCLONE_BIN" sync "$OUTPUT_DIR" "$GDRIVE_DEST" \
    --exclude ".*" --exclude ".*/**" \
    --max-delete "$MAX_DELETE" --log-level INFO
  echo "=== Fin: $(date) ==="
} >> "$LOG_DIR/gdrive.log" 2>&1

# 3. Limpiar archivos residuales en el disco de backup
{
  printf '\n========== Limpieza: %(%Y-%m-%d %H:%M:%S)T ==========\n' -1
  if [[ -d "$CLEANUP_DIR" ]]; then
    find "$CLEANUP_DIR" -type f \( -name "paper.prodrafts" -o -name "paper.pdf" \) -print -delete | con_fecha
  else
    echo "Aviso: no existe el directorio de limpieza: $CLEANUP_DIR" | con_fecha
  fi
} >> "$LOG_DIR/cleanup.log" 2>&1
