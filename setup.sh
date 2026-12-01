#!/bin/bash

set -u

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [ "$#" -gt 1 ]; then
    printf 'Usage: %s [absolute-utm-app-path]\n' "$0" >&2
    exit 2
fi

UTM_APP=
if [ "$#" -eq 1 ]; then
    case "$1" in
        /*) UTM_APP=$1 ;;
        *) printf 'UTM application path must be absolute.\n' >&2; exit 2 ;;
    esac
    if [ ! -d "$UTM_APP" ]; then
        printf 'UTM application path does not exist.\n' >&2
        exit 2
    fi
else
    if command -v mdfind >/dev/null 2>&1; then
        UTM_APP=$(mdfind 'kMDItemCFBundleIdentifier == "com.utmapp.UTM"' 2>/dev/null | head -n 1)
    fi
    if [ -z "$UTM_APP" ]; then
        for candidate in \
            /Applications/UTM.app \
            /System/Applications/UTM.app \
            "$HOME/Applications/UTM.app"
        do
            if [ -d "$candidate" ]; then
                UTM_APP=$candidate
                break
            fi
        done
    fi
fi

if [ -z "$UTM_APP" ]; then
    printf 'UTM.app was not found. Pass its absolute application path.\n' >&2
    exit 1
fi

UTMCTL="$UTM_APP/Contents/MacOS/utmctl"
if [ ! -x "$UTMCTL" ]; then
    printf 'utmctl was not found in the selected UTM application.\n' >&2
    exit 1
fi

SW_VERS=$(command -v sw_vers 2>/dev/null || true)
SYSCTL=$(command -v sysctl 2>/dev/null || true)
DF=$(command -v df 2>/dev/null || true)
GIT=$(command -v git 2>/dev/null || true)

if [ -z "$SW_VERS" ] || [ -z "$SYSCTL" ] || [ -z "$DF" ] || [ -z "$GIT" ]; then
    printf 'A required host inventory prerequisite is unavailable.\n' >&2
    exit 1
fi

if [ ! -d "$SCRIPT_DIR/.git" ] && [ -z "$($GIT -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)" ]; then
    printf 'Setup must run from inside the repository.\n' >&2
    exit 1
fi

REPO_ROOT=$($GIT -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)
if [ -z "$REPO_ROOT" ]; then
    printf 'Unable to resolve the repository root.\n' >&2
    exit 1
fi

LOCAL_FILE="$REPO_ROOT/local/inventory.md"
if ! $GIT -C "$REPO_ROOT" check-ignore -q "$LOCAL_FILE"; then
    printf 'local/inventory.md is not ignored; refusing to write identifiers.\n' >&2
    exit 1
fi

MACOS_SW_VERS=$("$SW_VERS" 2>/dev/null) || MACOS_SW_VERS=
RAM_BYTES=$("$SYSCTL" -n hw.memsize 2>/dev/null) || RAM_BYTES=
DISK_INFO=$("$DF" -k / 2>/dev/null) || DISK_INFO=
UTM_HELP=$("$UTMCTL" help 2>/dev/null) || UTM_HELP=

if [ -z "$MACOS_SW_VERS" ] || [ -z "$RAM_BYTES" ] || [ -z "$DISK_INFO" ]; then
    printf 'A required host inventory command failed.\n' >&2
    exit 1
fi

mkdir -p "$REPO_ROOT/local" || exit 1

cat > "$LOCAL_FILE" <<EOF
# Cutefish session inventory

## Host
macOS:
$MACOS_SW_VERS

RAM bytes:
$RAM_BYTES

Disk:
$DISK_INFO

## UTM
Application:
$UTM_APP

utmctl:
$UTMCTL

Help:
$UTM_HELP
EOF

printf 'Cutefish host preflight complete.\n'
exit 0
