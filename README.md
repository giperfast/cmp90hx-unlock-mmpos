# CMP 90HX on mmpOS

[Русская версия](README.ru.md)

Use these scripts to reinstall an existing pair of modified NVIDIA CMP 90HX modules on x86_64 mmpOS. They expect kernel `7.3.7-mmp`, a working NVIDIA `610.43.03` driver with matching libraries and firmware, the NVIDIA Persistence Daemon unit, and initramfs-tools.

You need your own copies of `nvidia.ko.zst` and `nvidia-uvm.ko.zst` before you can install. This repository provides scripts and the [checksums for the tested pair](drivers/610.43.03/7.3.7-mmp/SHA256SUMS). See the [build notes](patches/README.md) for what we know about the modules and their licenses.

## Installation

1. Schedule a maintenance window and make sure you can reach a local or out-of-band console after reboot. Use this setup in headless mode. The configuration blacklists automatic loading by alias of `nvidia_modeset` and `nvidia_drm` systemwide. Explicit loading and dependency-driven loading can still use the stock graphics modules.
2. Place the two modules and their original `SHA256SUMS` under `drivers/610.43.03/7.3.7-mmp/`, or pass the directory that holds them to the installer. Generate the manifest at backup time from a trusted copy, in this order.

   ```bash
   sha256sum nvidia.ko.zst nvidia-uvm.ko.zst > SHA256SUMS
   ```

3. Verify the archive and stage the installation. These commands leave the live kernel and service processes running. The check with `--staged` inspects what the next module load would select from disk.

   ```bash
   bash scripts/verify.sh --archive
   sudo bash scripts/install.sh
   bash scripts/verify.sh --staged
   ```

4. Reboot manually in the maintenance window, then run `bash scripts/verify.sh --running`. The current checkout has not been tested on a clean mmpOS installation.

The installer compares the complete module vermagic with the stock modules, checks the NVIDIA driver version, verifies both checksums and validates the expected module metadata. It saves the selected stock modules, the original initramfs and affected files under `/var/lib/cmp90hx-unlock-mmpos/`. The original module tree and NVIDIA userspace are retained. The modified pair goes under `/lib/modules/7.3.7-mmp/updates/cmp-unlocked/`. Module-specific depmod overrides keep the stock copies available for rollback. The installer rebuilds the current kernel's initramfs so that an earlier copy does not take precedence at boot.

The systemd drop-in inherits the existing daemon command, service account and runtime directory settings. The service is linked to `multi-user.target` and retries after a failure at five-second intervals. The change applies at the next service start. A repeat installation with identical files checks the existing installation and exits. A pre-existing manually managed overlay or conflicting configuration needs separate review before using the installer.

## Removal and recovery

Run `sudo bash scripts/uninstall.sh`. The script checks that the original modules still match their backups, restores prior configuration, removes the managed overlay files, rebuilds module metadata and the initramfs and checks that depmod resolves the original pair. Reboot manually to load the restored modules.

If either operation is interrupted, run `sudo bash scripts/install.sh --recover` before rebooting. It restores the state immediately before the interrupted operation. The backups and transaction records are retained for inspection. If the stock files changed or disappeared, uninstall stops. From a working system or a recovery console, restore the original driver files for this exact kernel and driver version from a trusted backup. Compare the files against `original/*.module` and restore them to the corresponding paths recorded in `original/*.path` under the active backup before retrying uninstall. If the stock package itself is damaged, use matching mmpOS recovery media or the matching stock driver package.

For a separate manual installation, first confirm a trusted stock pair under `/lib/modules/7.3.7-mmp/updates/nvidia-610/`. The rig's copies there matched the original backup. During a maintenance window, back up the manual overlay and its depmod, modprobe and persistence settings. Move the overlay and its depmod override outside the module and configuration trees. Restore the prior headless and systemd settings if they were added for that installation. Run `sudo depmod -a 7.3.7-mmp`, confirm that `modinfo -n nvidia` and `modinfo -n nvidia_uvm` resolve to the stock files, then run `sudo update-initramfs -u -k 7.3.7-mmp` and `sudo systemctl daemon-reload`. Reboot manually once those checks pass.

## Checking the unlock

| Module | Expected running SRCVERSION |
| --- | --- |
| `nvidia` | `EE08AD8A0CBC3E4075F4D09` |
| `nvidia_uvm` | `36A1D58C72E7593AA99A9E0` |

`verify.sh --running` reads the versions of the loaded modules from sysfs, checks the service and queries GPU names, driver version and power with `nvidia-smi`. This identifies the loaded build. Confirm the performance effect using the same Pearl workload and accepted shares in the pool dashboard.

Here are the Pearl results from the test rig. A later check confirmed that both modified modules were loaded and the NVIDIA Persistence Daemon was running.

| Pearl test | Result |
| --- | --- |
| Before the unlock | 3.01 TH/s |
| After the unlock at 250 W | About 86 TH/s |
| After the unlock with a 180 W power limit | 71.64 TH/s |
| Kryptex accepted shares | Confirmed |
| Reboot and full power-off | Unlock persisted in both cases |

## Compatibility

This release is tied to the exact kernel and NVIDIA driver above. Recheck both before every OS or driver upgrade. The full upstream-based build failed in `nvidia-drm-drv.c` because its DRM atomic callbacks and state helpers were incompatible with the headers for this kernel. The later build log shows successful linking of `nvidia.ko` and `nvidia-uvm.ko`. The two stock graphics modules were loaded during the SSH check. A graphical session has not been validated with the recovery installer. Secure Boot and module signature enforcement can prevent custom modules from loading. Use a kernel and trust configuration that supports your archived modules.
