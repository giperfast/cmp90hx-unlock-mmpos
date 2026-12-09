#!/usr/bin/env bash

readonly KERNEL=7.3.7-mmp DRIVER=610.43.03
readonly MODULE_ROOT="/lib/modules/$KERNEL"
readonly OVERLAY="$MODULE_ROOT/updates/cmp-unlocked"
readonly SERVICE=nvidia-persistenced.service
readonly SRC_NVIDIA=EE08AD8A0CBC3E4075F4D09
readonly SRC_UVM=36A1D58C72E7593AA99A9E0
readonly -a MODULES=(nvidia nvidia_uvm)
readonly -a ARCHIVES=(nvidia.ko.zst nvidia-uvm.ko.zst)
readonly -a SOURCE_VERSIONS=("$SRC_NVIDIA" "$SRC_UVM")

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
readonly REPO
readonly DEFAULT_ARCHIVE="$REPO/drivers/$DRIVER/$KERNEL"

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

need() {
    for command in "$@"; do
        command -v "$command" >/dev/null || die "Required command: $command"
    done
}

expect() {
    local actual=$1 expected=$2 label=$3
    [[ "$actual" == "$expected" ]] || die "$label: expected $expected, found ${actual:-<empty>}"
}

check_kernel() {
    expect "$(uname -s)" Linux 'Operating system'
    expect "$(uname -r)" "$KERNEL" 'Kernel release'
    expect "$(uname -m)" x86_64 'Machine architecture'
}

check_archive() {
    local directory=$1 file expected actual
    for file in SHA256SUMS "${ARCHIVES[@]}"; do
        [[ -f "$directory/$file" && ! -L "$directory/$file" ]] ||
            die "Missing regular archive file: $directory/$file"
    done
    if command -v sha256sum >/dev/null; then
        actual=$(cd -- "$directory" && sha256sum -- "${ARCHIVES[@]}")
    else
        need shasum
        actual=$(cd -- "$directory" && shasum -a 256 -- "${ARCHIVES[@]}")
    fi
    expected=$(cat -- "$directory/SHA256SUMS")
    [[ "$actual" == "$expected" ]] || die 'Archive SHA-256 manifest does not match the two modules'
    printf 'SHA-256 OK (%s)\n' "$directory"
}

check_archive_metadata() {
    local directory=$1 i file vermagic
    need modinfo
    for i in "${!ARCHIVES[@]}"; do
        file="$directory/${ARCHIVES[i]}"
        expect "$(modinfo -F name "$file")" "${MODULES[i]}" "$file module name"
        expect "$(modinfo -F version "$file")" "$DRIVER" "$file version"
        expect "$(modinfo -F srcversion "$file")" "${SOURCE_VERSIONS[i]}" "$file SRCVERSION"
        vermagic=$(modinfo -F vermagic "$file")
        expect "${vermagic%% *}" "$KERNEL" "$file vermagic release"
    done
}

check_selection() {
    local i module selected
    for i in "${!MODULES[@]}"; do
        module=${MODULES[i]}
        selected=$(modinfo -k "$KERNEL" -n "$module")
        expect "$(readlink -f -- "$selected")" "$(readlink -f -- "$OVERLAY/${ARCHIVES[i]}")" "$module selected path"
        expect "$(modinfo -k "$KERNEL" -F srcversion "$module")" "${SOURCE_VERSIONS[i]}" "$module selected SRCVERSION"
    done
}
