#!/usr/bin/env bash
set -Eeuo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
source "$REPO/scripts/transaction.sh"

[[ $# -le 1 ]] || die 'Usage: install.sh [archive-directory | --recover]'
prepare "${1:-}"

archive=${1:-$DEFAULT_ARCHIVE}
check_archive "$archive"
check_archive_metadata "$archive"

if [[ -d "$ACTIVE" ]]; then
    check_managed
    check_stock present
    check_selection
    for i in "${!ARCHIVES[@]}"; do
        cmp -s -- "$archive/${ARCHIVES[i]}" "${MANAGED[i]}" || die 'A different archive is already installed'
    done
    printf '%s\n' 'Already installed. Use verify.sh to check the running driver.'
    exit 0
fi

for path in "${MANAGED[@]:0:5}"; do
    if exists "$path"; then
        die "Unmanaged installation or configuration: $path"
    fi
done
[[ ! -L "$OVERLAY" ]] || die "Unexpected symlink: $OVERLAY"
if [[ -d "$OVERLAY" && -n "$(ls -A -- "$OVERLAY")" ]]; then
    die "Unmanaged modules in $OVERLAY"
fi

need nvidia-smi
versions=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader)
[[ -n "$versions" ]] || die 'NVIDIA management library did not report a driver version'
while IFS= read -r version; do
    expect "$version" "$DRIVER" 'Driver reported by NVIDIA management library'
done <<< "$versions"

unit=$(systemctl show -p FragmentPath --value "$SERVICE")
[[ "$unit" == /* && -f "$unit" ]] || die "Systemd unit is missing: $SERVICE"
expect "$(systemctl show -p LoadState --value "$SERVICE")" loaded "$SERVICE load state"
if exists "$SERVICE_WANT"; then
    [[ -L "$SERVICE_WANT" ]] || die "Unexpected existing file: $SERVICE_WANT"
    expect "$(readlink -f -- "$SERVICE_WANT")" "$(readlink -f -- "$unit")" "$SERVICE_WANT"
fi

snapshot install
record_stock "$archive"
mkdir -- "$PENDING/deployed"
deployed="$PENDING/deployed"
for i in "${!ARCHIVES[@]}"; do
    install -m 0644 -- "$archive/${ARCHIVES[i]}" "$deployed/$i"
done
cp -- "$archive/SHA256SUMS" "$deployed/SHA256SUMS"
(
    cd -- "$deployed"
    for i in "${!ARCHIVES[@]}"; do
        ln -- "$i" "${ARCHIVES[i]}"
    done
    check_archive "$deployed"
    check_archive_metadata "$deployed"
)
cat > "$deployed/2" <<EOF_CONFIG
override nvidia $KERNEL updates/cmp-unlocked
override nvidia-uvm $KERNEL updates/cmp-unlocked
EOF_CONFIG
cat > "$deployed/3" <<'EOF_CONFIG'
blacklist nvidia_drm
blacklist nvidia_modeset
EOF_CONFIG
cat > "$deployed/4" <<'EOF_CONFIG'
[Unit]
StartLimitIntervalSec=0

[Service]
Restart=on-failure
RestartSec=5s
EOF_CONFIG
if [[ -L "$SERVICE_WANT" ]]; then
    cp -a -- "$SERVICE_WANT" "$deployed/5"
else
    ln -s -- "$unit" "$deployed/5"
fi

for i in "${!MANAGED[@]}"; do
    replace "$deployed/$i" "${MANAGED[i]}"
done
depmod -a "$KERNEL"
check_selection
update_boot
check_boot_selection overlay
systemctl daemon-reload
expect "$(systemctl show -p Restart --value "$SERVICE")" on-failure "$SERVICE restart policy"
mv -T -- "$PENDING" "$ACTIVE"
printf '%s\n' 'Installation staged. Reboot manually in a maintenance window, then run verify.sh.'
