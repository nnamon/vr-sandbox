#!/bin/bash
# Smoke test for the vr-field image; runs inside a freshly built container.
set -u
PASS=0
FAIL=0
ok()   { echo "  PASS: $*"; PASS=$((PASS+1)); }
fail() { echo "  FAIL: $*"; FAIL=$((FAIL+1)); }
chk() {
    local label="$1"; shift
    if "$@" >/dev/null 2>&1; then ok "$label"; else fail "$label  ($* failed)"; fi
}

ARCH=$(dpkg --print-architecture)
echo "==[ host arch: $ARCH / $(uname -m) ]=="

echo "==[ base tools ]=="
for t in bash curl wget git jq file xxd unzip zip tar xz bzip2 less vim.tiny \
         ps pkill ip ping dig nc socat ssh sshpass nmap tcpdump tmux rsync \
         openssl sqlite3 readelf objdump strace gdb gdb-multiarch patchelf \
         eu-readelf getcap; do
    command -v "$t" >/dev/null 2>&1 && ok "$t" || fail "$t missing"
done
chk "binutils-multiarch x86-64 backend" sh -c 'objdump --info | grep -q "elf64-x86-64"'
chk "binutils-multiarch aarch64 backend" sh -c 'objdump --info | grep -q "elf64-littleaarch64"'

echo "==[ languages / build ]=="
for t in gcc g++ make cmake pkg-config python3 pip3 node npm go rustc cargo \
         ruby php javac java perl lua5.4; do
    command -v "$t" >/dev/null 2>&1 && ok "$t" || fail "$t missing"
done
chk "python3 requests" python3 -c 'import requests'
chk "python3 venv" python3 -c 'import venv'
chk "C compile + run" bash -c 'printf "int main(void){return 0;}\n" >/tmp/t.c && gcc /tmp/t.c -o /tmp/t && /tmp/t'
chk "C++ compile + run" bash -c 'printf "#include <iostream>\nint main(){std::cout << 1;}\n" >/tmp/t.cpp && g++ /tmp/t.cpp -o /tmp/t && /tmp/t'
chk "Node run" node -e 'process.exit(0)'
chk "Go compile + run" bash -c 'printf "package main\nimport \"fmt\"\nfunc main(){fmt.Print(1)}\n" >/tmp/t.go && (cd /tmp && go run t.go)'
chk "Rust compile + run" bash -c 'printf "fn main(){}\n" >/tmp/t.rs && rustc /tmp/t.rs -o /tmp/t && /tmp/t'
chk "Java compile + run" bash -c 'printf "class T{public static void main(String[] a){}}\n" >/tmp/T.java && (cd /tmp && javac T.java && java T)'
chk "Ruby run" ruby -e 'exit 0'
chk "PHP run" php -r 'exit(0);'
chk "Perl run" perl -e 'exit 0'
chk "Lua run" lua5.4 -e 'return'

echo "==[ multi-architecture ]=="
chk "qemu-aarch64-static" qemu-aarch64-static --version
chk "qemu-arm-static" qemu-arm-static --version
chk "qemu-riscv64-static" qemu-riscv64-static --version
chk "qemu-x86_64-static" qemu-x86_64-static --version
cat >/tmp/cross.c <<'EOF'
#include <stdio.h>
int main(void) { puts("cross-arch-ok"); return 0; }
EOF
if [ "$ARCH" = "amd64" ]; then
    if aarch64-linux-gnu-gcc -static /tmp/cross.c -o /tmp/cross-aarch64 2>/dev/null; then
        chk "aarch64 cross-compile + qemu-aarch64-static round-trip" \
            bash -c 'qemu-aarch64-static /tmp/cross-aarch64 2>&1 | grep -q cross-arch-ok'
    else
        fail "aarch64 cross-compile"
    fi
else
    if x86_64-linux-gnu-gcc -static /tmp/cross.c -o /tmp/cross-x86_64 2>/dev/null; then
        chk "x86_64 cross-compile + qemu-x86_64-static round-trip" \
            bash -c 'qemu-x86_64-static /tmp/cross-x86_64 2>&1 | grep -q cross-arch-ok'
    else
        fail "x86_64 cross-compile"
    fi
fi

echo "==[ expected absent / installable via package managers ]=="
# These are intentionally not baked in; package managers must be present.
chk "apt-get present" command -v apt-get
chk "pip present" command -v pip3
chk "npm present" command -v npm
chk "cargo present" command -v cargo
chk "go present" command -v go

echo "==[ tools.txt ]=="
chk "/tools.txt present" test -s /tools.txt

rm -rf /tmp/t.c /tmp/t.cpp /tmp/t.rs /tmp/t /tmp/t.go /tmp/T.java /tmp/T.class /tmp/cross.c /tmp/cross-aarch64 /tmp/cross-x86_64 2>/dev/null || true

echo "============================================================"
echo "  PASS=$PASS  FAIL=$FAIL"
echo "============================================================"
[ "$FAIL" -eq 0 ]
