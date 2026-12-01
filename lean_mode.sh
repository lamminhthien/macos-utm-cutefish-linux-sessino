#!/bin/bash
set -u

DAEMONS=(
  photoanalysisd
  mediaanalysisd
  corespotlightd
  suggestd
  bird
  cloudd
)

CLEANED_UP=0
cleanup() {
  [[ $CLEANED_UP -eq 1 ]] && return
  CLEANED_UP=1

  echo ""
  echo "Restoring macOS services..."
  for d in "${DAEMONS[@]}"; do
    killall -CONT "$d" 2>/dev/null || true
  done
  mdutil -a -i on >/dev/null 2>&1
  echo "Host restored."
  exit 0
}

trap cleanup EXIT INT TERM

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo $0"
  exit 1
fi

echo "Entering Lean Mode..."

# Pause Spotlight indexing & stop active Time Machine backup
mdutil -a -i off >/dev/null 2>&1
tmutil stopbackup >/dev/null 2>&1

# Freeze heavy background daemons
for d in "${DAEMONS[@]}"; do
  killall -STOP "$d" 2>/dev/null || true
done

# Flush inactive RAM
purge

echo "Lean Mode active. Open your VM manually."
echo "Press Ctrl+C to restore macOS and exit..."

# Keep terminal alive and prevent idle maintenance until Ctrl+C
caffeinate -di
