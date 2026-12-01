#!/usr/bin/env bash
# Negatív tesztek az internet felől (a rendszergazda gépéről vagy bármely külső gépről).
# Használat:  ./external-negative-tests.sh <VM A publikus IP>
set -u
PIP=${1:?VM A publikus IP-je}
for p in 80 5432 8000; do
  if timeout 5 bash -c "</dev/tcp/$PIP/$p" 2>/dev/null; then
    echo "[FAIL] $PIP:$p kívülről elérhető"
  else
    echo "[PASS] $PIP:$p kívülről nem elérhető (NSG)"
  fi
done
echo "SSH (22) csak az NSG-ben engedélyezett admin IP-ről:"
timeout 5 bash -c "</dev/tcp/$PIP/22" 2>/dev/null && echo "[INFO] 22 nyitott erről a gépről (admin IP)" || echo "[INFO] 22 zárt erről a gépről"
