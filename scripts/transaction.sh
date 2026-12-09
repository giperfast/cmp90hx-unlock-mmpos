#!/usr/bin/env bash

readonly STATE=/var/lib/cmp90hx-unlock-mmpos
readonly ACTIVE="$STATE/active" PENDING="$STATE/pending"
readonly DEPMOD_CONF=/etc/depmod.d/99-cmp-unlocked.conf
readonly HEADLESS_CONF=/etc/modprobe.d/99-cmp-headless.conf
readonly SERVICE_CONF="/etc/systemd/system/$SERVICE.d/zz-cmp90hx-unlock.conf"
readonly SERVICE_WANT="/etc/systemd/system/multi-user.target.wants/$SERVICE"
readonly INITRD="/boot/initrd.img-$KERNEL"
readonly -a MANAGED=(
    "$OVERLAY/${ARCHIVES[0]}" "$OVERLAY/${ARCHIVES[1]}"
    "$DEPMOD_CONF" "$HEADLESS_CONF" "$SERVICE_CONF" "$SERVICE_WANT"
)

exists() {
    [[ -e "$1" || -L "$1" ]]
}

replace() {
    local source=$1 target=$2 parent staging
    parent=$(dirname -- "$target")
    mkdir -p -- "$parent" || return 1
    staging=$(mktemp -d "$parent/.cmp90hx.XXXXXXXX") || return 1
    if ! cp -a -- "$source" "$staging/file" || ! mv -Tf -- "$staging/file" "$target"; then
        rm -rf -- "$staging"
        return 1
    fi
    rmdir -- "$staging"
}

snapshot() {
    local operation=$1 i tmp
    tmp=$(mktemp -d "$STATE/snapshot.XXXXXXXX")
    printf '%s\n' "$operation" > "$tmp/operation"
    mkdir -- "$tmp/before"
    for i in "${!MANAGED[@]}"; do
        if exists "${MANAGED[i]}"; then
            cp -a -- "${MANAGED[i]}" "$tmp/before/$i"
        fi
    done
    cp -a -- "$INITRD" "$tmp/initrd"
    mv -T -- "$tmp" "$PENDING"
}

restore_files() {
    local directory=$1 i path
    for i in "${!MANAGED[@]}"; do
        path=${MANAGED[i]}
        if exists "$directory/$i"; then
            replace "$directory/$i" "$path" || return 1
        else
            rm -f -- "$path" || return 1
        fi
    done
}

recover() {
    [[ -d "$PENDING" ]] || return 0
    local operation
    operation=$(cat -- "$PENDING/operation") || return 1
    case "$operation" in
        install|uninstall) ;;
        *) printf 'Unknown transaction in %s\n' "$PENDING" >&2; return 1 ;;
    esac
    if [[ "$operation" == install || -d "$ACTIVE" ]]; then
        printf 'Recovering interrupted %s.\n' "$operation" >&2
        restore_files "$PENDING/before" || return 1
        if ! cmp -s -- "$PENDING/initrd" "$INITRD"; then
            replace "$PENDING/initrd" "$INITRD" || return 1
        fi
        depmod -a "$KERNEL" || return 1
        systemctl daemon-reload || return 1
    fi
    mv -T -- "$PENDING" "$(mktemp -d "$STATE/recovered.XXXXXXXX")" || return 1
}

cleanup() {
    local status=$?
    trap - EXIT INT TERM
    if (( status != 0 )) && ! recover; then
        printf 'Rollback incomplete. Preserve %s and rerun with --recover before rebooting.\n' "$PENDING" >&2
    fi
    exit "$status"
}

prepare() {
    check_kernel
    (( EUID == 0 )) || die 'Run with sudo or as root'
    need flock modinfo depmod update-initramfs lsinitramfs systemctl
    [[ ! -L "$STATE" ]] || die "Unexpected symlink: $STATE"
    install -d -m 0700 -- "$STATE"
    exec 9>"$STATE/lock"
    flock -n 9 || die 'Another driver transaction is running'
    if [[ "${1:-}" == --recover ]]; then
        recover || die "Recovery failed. Backup is at $PENDING"
        printf '%s\n' 'No pending transaction.'
        exit 0
    fi
    [[ ! -e "$PENDING" ]] || die 'An interrupted transaction exists. Rerun with --recover.'
    [[ -f "$INITRD" && ! -L "$INITRD" ]] || die "Expected a regular initramfs at $INITRD"
    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
}

record_stock() {
    local archive=$1 i module file stock_src
    mkdir -- "$PENDING/original"
    for i in "${!MODULES[@]}"; do
        module=${MODULES[i]}
        file=$(modinfo -k "$KERNEL" -n "$module")
        file=$(readlink -f -- "$file")
        [[ -f "$file" && "$file" == "$(readlink -f -- "$MODULE_ROOT")/"* && "$file" != */cmp-unlocked/* ]] ||
            die "No original $module in the system module tree"
        expect "$(modinfo -F version "$file")" "$DRIVER" "$module original version"
        expect "$(modinfo -F vermagic "$archive/${ARCHIVES[i]}")" "$(modinfo -F vermagic "$file")" "$module vermagic"
        stock_src=$(modinfo -F srcversion "$file")
        [[ -n "$stock_src" && "$stock_src" != "${SOURCE_VERSIONS[i]}" ]] || die "Cannot distinguish original $module"
        printf '%s\n' "$file" > "$PENDING/original/$i.path"
        cp -a -- "$file" "$PENDING/original/$i.module"
    done
}

check_stock() {
    local lookup=$1 i path actual
    for i in "${!MODULES[@]}"; do
        path=$(cat -- "$ACTIVE/original/$i.path")
        cmp -s -- "$path" "$ACTIVE/original/$i.module" || die "Original changed or is missing: $path"
        if [[ "$lookup" == selected ]]; then
            actual=$(modinfo -k "$KERNEL" -n "${MODULES[i]}")
            expect "$(readlink -f -- "$actual")" "$path" "${MODULES[i]} restored path"
        fi
    done
}

check_managed() {
    local i source target
    for i in "${!MANAGED[@]}"; do
        source="$ACTIVE/deployed/$i"
        target=${MANAGED[i]}
        if [[ -L "$source" ]]; then
            [[ -L "$target" && "$(readlink -- "$target")" == "$(readlink -- "$source")" ]] ||
                die "Managed link was changed: $target"
        elif [[ ! -f "$target" || -L "$target" ]] || ! cmp -s -- "$source" "$target"; then
            die "Managed file was changed: $target"
        fi
    done
}

update_boot() {
    update-initramfs -u -k "$KERNEL"
    lsinitramfs "$INITRD" > "$PENDING/initrd.list"
}

check_boot_selection() {
    local mode=$1 i path entry entry_name leaf
    for i in "${!MODULES[@]}"; do
        case "$mode" in
            overlay) path="updates/cmp-unlocked/${ARCHIVES[i]}" ;;
            stock)
                path=$(cat -- "$ACTIVE/original/$i.path")
                path=${path#*/modules/"$KERNEL"/}
                ;;
        esac
        leaf=${ARCHIVES[i]%.ko.zst}
        while IFS= read -r entry; do
            entry_name=${entry##*/}
            case "${entry_name//_/-}" in
                "$leaf".ko|"$leaf".ko.*)
                    [[ "$entry" == *"/$KERNEL/$path" ]] || die "Unexpected module in initramfs: $entry"
                    ;;
            esac
        done < "$PENDING/initrd.list"
    done
}
