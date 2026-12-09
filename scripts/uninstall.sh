#!/usr/bin/env bash
set -Eeuo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
source "$REPO/scripts/transaction.sh"

[[ $# -eq 0 || ( $# -eq 1 && "$1" == --recover ) ]] || die 'Usage: uninstall.sh [--recover]'
prepare "${1:-}"

if [[ ! -d "$ACTIVE" ]]; then
    for path in "${MANAGED[@]:0:5}"; do
        if exists "$path"; then
            die "Unmanaged installation or configuration: $path"
        fi
    done
    printf '%s\n' 'No managed installation.'
    exit 0
fi

check_managed
check_stock present
snapshot uninstall
restore_files "$ACTIVE/before"
depmod -a "$KERNEL"
check_stock selected
update_boot
check_boot_selection stock
systemctl daemon-reload
mv -T -- "$ACTIVE" "$(mktemp -d "$STATE/uninstalled.XXXXXXXX")"
recover
rmdir -- "$OVERLAY" 2>/dev/null || true
printf '%s\n' 'Original modules are selected on disk. Reboot manually in a maintenance window.'
