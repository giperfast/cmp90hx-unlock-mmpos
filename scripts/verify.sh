#!/usr/bin/env bash
set -Eeuo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

case "${1:---running}" in
    --archive)
        [[ $# -le 2 ]] || die 'Usage: verify.sh --archive [directory]'
        check_archive "${2:-$DEFAULT_ARCHIVE}"
        exit
        ;;
    --staged|--running)
        [[ $# -le 1 ]] || die 'Usage: verify.sh [--staged|--running]'
        ;;
    *)
        die 'Usage: verify.sh [--archive [directory] | --staged | --running]'
        ;;
esac

check_kernel
need modinfo
check_archive_metadata "$OVERLAY"
check_selection
printf 'On-disk module selection OK for %s / %s.\n' "$KERNEL" "$DRIVER"
[[ "${1:-}" != --staged ]] || exit 0

need nvidia-smi systemctl
for i in "${!MODULES[@]}"; do
    module=${MODULES[i]}
    file="/sys/module/$module/srcversion"
    [[ -r "$file" ]] || die "$module is not loaded or its SRCVERSION is not exposed"
    expect "$(< "$file")" "${SOURCE_VERSIONS[i]}" "$module loaded SRCVERSION"
done
expect "$(< /sys/module/nvidia/version)" "$DRIVER" 'Loaded NVIDIA driver version'
systemctl is-active "$SERVICE" || die "$SERVICE is not active"
gpu=$(nvidia-smi --query-gpu=name,driver_version,power.draw,power.limit --format=csv)
printf '%s\n' "$gpu"
[[ "$gpu" == *90HX* ]] || die 'CMP 90HX was not detected by nvidia-smi'
printf '%s\n' 'Loaded SRCVERSION checks passed. Measure unlock throughput and accepted shares in the miner.'
