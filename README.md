# CMP 90HX on mmpOS — step-by-step setup

[Русская инструкция](README.ru.md)

Bought a CMP 90HX and already have mmpOS running? This guide walks you through checking your setup, installing two ready-to-use NVIDIA modules and returning to the stock driver if needed. Both files are included here.

This build uses the CMP 90HX unlock from PeakMiner, adapted for mmpOS with kernel `7.3.7-mmp`.

## 1. Check your system

Open a terminal **on the computer with the CMP 90HX**. If you are using another device, open a terminal there and connect with `ssh USER@RIG_ADDRESS`. Replace `USER` with your mmpOS username and `RIG_ADDRESS` with the rig's address. Once connected, the commands below run on the rig.

```bash
uname -m
uname -r
nvidia-smi --query-gpu=name,driver_version --format=csv,noheader
```

| Command | What you should see |
| --- | --- |
| `uname -m` | `x86_64` |
| `uname -r` | Exactly `7.3.7-mmp` |
| `nvidia-smi` | CMP 90HX in the list and driver version `610.43.03` |

If a version differs or `nvidia-smi` returns an error, stop here. The installer expects this exact stock NVIDIA driver to be working already, including its libraries, firmware and `nvidia-persistenced` service.

Choose a time when you can pause mining and reboot the machine. Make sure you can reach a local or management console if you lose SSH access. This build is for headless compute. Its graphics autoload settings affect all NVIDIA cards in the machine. The installer has not been tested on a clean mmpOS installation.

## 2. Download the files

In your mmpOS terminal, run the following commands.

```bash
cd ~
git clone https://github.com/giperfast/cmp90hx-unlock-mmpos.git
cd cmp90hx-unlock-mmpos
```

If Git is unavailable on the rig, choose **Code → Download ZIP** on the project page. Transfer the ZIP to the rig over SFTP and extract it there. Open the extracted folder in the terminal. It should contain `README.md` and the `scripts` directory.

## 3. Check the files and install the modules

First, verify the two downloaded modules.

```bash
bash scripts/verify.sh --archive
```

If you see `SHA-256 OK`, run the installer with administrator privileges.

```bash
sudo bash scripts/install.sh
```

The installer backs up the stock modules and affected settings, puts the modified modules in a separate directory and updates the files Linux uses when it boots. The stock driver stays on disk. The installer also configures the NVIDIA Persistence Daemon to retry if it fails. Loaded modules and running processes stay in place until you reboot.

Once you see `Installation staged`, check which files the system will load.

```bash
bash scripts/verify.sh --staged
```

If you see an error, check the [troubleshooting table](#if-something-goes-wrong) first. Once you see `On-disk module selection OK`, reboot from the mmpOS dashboard or use the command below. Rebooting will close your SSH session.

```bash
sudo reboot
```

## 4. Make sure it works

After rebooting, reconnect to mmpOS. If you downloaded the project with Git, use the commands below. If you extracted a ZIP, open your project folder and run the second command.

```bash
cd ~/cmp90hx-unlock-mmpos
bash scripts/verify.sh --running
```

A successful check prints `Loaded SRCVERSION checks passed`. You will also see the GPU name, driver version and power readings. If the check reports that `nvidia_uvm` is missing and you have not started a GPU workload yet, start your usual miner or compute job and run the check again.

To measure the result, run Pearl with the same settings you used before. Compare the hashrate and check that your pool is accepting shares.

| Test on the working setup | Result |
| --- | --- |
| Pearl before installation | 3.01 TH/s |
| Pearl after installation at 250 W | About 86 TH/s |
| Pearl after installation with a 180 W limit | 71.64 TH/s |
| Accepted shares in Kryptex | Confirmed |
| Reboot and full power-off | The unlock persisted |

These results are from one setup. Set your power limit and miner options separately.

## How to return to the stock driver

From the project folder, run the removal script.

```bash
sudo bash scripts/uninstall.sh
```

Wait for `Original modules are selected on disk`, then reboot manually. After rebooting, run `nvidia-smi` to check that it sees the card. The driver version will still read `610.43.03` because only the two kernel modules were changed. Backups are kept under `/var/lib/cmp90hx-unlock-mmpos/`.

## If something goes wrong

| Message or symptom | What to do |
| --- | --- |
| `Kernel release`, `Driver reported by NVIDIA management library` or a `vermagic` error | Check the versions in step 1. `vermagic` is the module's compatibility label for a specific kernel build. |
| `Archive SHA-256 manifest does not match` | Download the full repository again. Both `.ko.zst` files and `SHA256SUMS` must come from the same copy. |
| `Unmanaged installation or configuration` | A previous manual install or configuration file already uses that path. Back up those files and restore the stock driver first. The installer cannot tell which changes belong to that setup. |
| `A different archive is already installed` | Remove the previous version with `uninstall.sh` and reboot first. Then install the new copy using this guide. |
| `An interrupted transaction exists` or `Rollback incomplete` | Run `sudo bash scripts/install.sh --recover` before rebooting. It restores the state before the interrupted install or removal. |
| `Original changed or is missing` | Keep the backups and recover the stock modules from a trusted copy for the same kernel and driver versions. In `active/original/`, the `*.path` files record where each matching `*.module` file belongs. Then retry removal. |
| The NVIDIA service fails to start after reboot | Check `systemctl status nvidia-persistenced.service --no-pager` for the cause. If Secure Boot or signature enforcement prevents the modules from loading, return to the stock driver. |

If you already rebooted and SSH is unavailable, use a local or management console.

<details>
<summary>If you previously installed the modules manually</summary>

Find the original modules and back up the old files and settings. The stock modules on the test rig were in `/lib/modules/7.3.7-mmp/updates/nvidia-610/`. The removal script is intended for installations made with this repository.

Move the old modified modules and their priority rule out of the system module and configuration directories. Restore the graphics module and NVIDIA service settings if you changed them for the old install. Then rebuild the module index and check which files Linux will load.

```bash
sudo depmod -a 7.3.7-mmp
modinfo -n nvidia
modinfo -n nvidia_uvm
```

If both paths point to the stock modules, rebuild the boot image and reload the service configuration.

```bash
sudo update-initramfs -u -k 7.3.7-mmp
sudo systemctl daemon-reload
```

After both commands succeed, reboot manually.

</details>

## More about the files

- [SHA-256 checksums for both modules](drivers/610.43.03/7.3.7-mmp/SHA256SUMS)
