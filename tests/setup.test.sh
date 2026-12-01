#!/bin/bash

set -u

TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT HUP INT TERM

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

TEST_REPO="$TEST_DIR/repo"
FAKE_BIN="$TEST_DIR/bin"
mkdir -p "$TEST_REPO" "$FAKE_BIN"
printf 'local/\n' > "$TEST_REPO/.gitignore"

cat > "$FAKE_BIN/git" <<EOF
#!/bin/bash
if [ "\$1" = "-C" ]; then
    shift 2
fi
if [ "\$1" = "rev-parse" ]; then
    printf '%s\n' "$TEST_REPO"
    exit 0
fi
if [ "\$1" = "check-ignore" ]; then
    case "\$*" in
        *local/inventory.md*) exit 0 ;;
    esac
fi
exit 1
EOF
chmod +x "$FAKE_BIN/git"

cat > "$FAKE_BIN/sw_vers" <<'EOF'
#!/bin/bash
printf 'ProductName: macOS\n'
EOF
chmod +x "$FAKE_BIN/sw_vers"

cat > "$FAKE_BIN/sysctl" <<'EOF'
#!/bin/bash
if [ "$1" = "-n" ] && [ "$2" = "hw.memsize" ]; then
    printf '17179869184\n'
    exit 0
fi
exit 1
EOF
chmod +x "$FAKE_BIN/sysctl"

cat > "$FAKE_BIN/df" <<'EOF'
#!/bin/bash
printf '/dev/disk1 100000 50000 50000 50%% /\n'
EOF
chmod +x "$FAKE_BIN/df"

cp "$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)/setup.sh" "$TEST_REPO/setup.sh"
chmod +x "$TEST_REPO/setup.sh"

FAKE_APP="$TEST_DIR/UTM.app"
mkdir -p "$FAKE_APP/Contents/MacOS"
cat > "$FAKE_APP/Contents/MacOS/utmctl" <<EOF
#!/bin/bash
printf '%s\n' "\$*" >> "$TEST_DIR/utmctl.log"
printf 'fake utm help\n'
EOF
chmod +x "$FAKE_APP/Contents/MacOS/utmctl"

OUTPUT=$(PATH="$FAKE_BIN:/usr/bin:/bin" "$TEST_REPO/setup.sh" "$FAKE_APP" 2>&1) ||
    fail "valid setup did not exit 0"

if [ -n "$(grep -E 'UTM.app|utmctl|17[[:digit:]]{10}|/dev/disk' <<< "$OUTPUT" 2>/dev/null)" ]; then
    fail "setup output exposed identifying inventory"
fi

grep -q 'Cutefish session inventory' "$TEST_REPO/local/inventory.md" ||
    fail "inventory file was not created"

if grep -Eq '(^|[[:space:]])(list|status|start)([[:space:]]|$)' "$TEST_DIR/utmctl.log" 2>/dev/null; then
    fail "setup invoked a mutating or VM-state utmctl command"
fi

PATH="$FAKE_BIN:/usr/bin:/bin" "$TEST_REPO/setup.sh" relative/UTM.app >/dev/null 2>&1
[ "$?" -eq 2 ] || fail "relative argument did not exit 2"

PATH="$FAKE_BIN:/usr/bin:/bin" "$TEST_REPO/setup.sh" /missing/UTM.app >/dev/null 2>&1
[ "$?" -eq 2 ] || fail "missing argument path did not exit 2"

PATH="$FAKE_BIN:/usr/bin:/bin" "$TEST_REPO/setup.sh" a b >/dev/null 2>&1
[ "$?" -eq 2 ] || fail "extra arguments did not exit 2"

NO_CTL_APP="$TEST_DIR/NoCtl.app"
mkdir -p "$NO_CTL_APP/Contents/MacOS"
PATH="$FAKE_BIN:/usr/bin:/bin" "$TEST_REPO/setup.sh" "$NO_CTL_APP" >/dev/null 2>&1
[ "$?" -eq 1 ] || fail "missing utmctl did not exit 1"

printf 'setup tests passed\n'
