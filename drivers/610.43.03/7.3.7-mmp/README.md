# NVIDIA 610.43.03 / mmpOS 7.3.7-mmp

Run `bash scripts/verify.sh --archive` from the repository root to verify both files against [SHA256SUMS](SHA256SUMS).

The public copy of `nvidia.ko.zst` replaces the machine identifier in the build label. That is the only change in the decompressed file. `nvidia-uvm.ko.zst` matches the tested backup byte for byte. The public copy was checked offline and was not loaded into a running kernel.

Из корня репозитория запустите `bash scripts/verify.sh --archive`, чтобы сверить файлы с [SHA256SUMS](SHA256SUMS).

В публичной копии `nvidia.ko.zst` обезличено имя сборочной машины. Это единственное изменение в распакованном файле. `nvidia-uvm.ko.zst` побайтно совпадает с проверенной резервной копией. Публичную копию проверили на диске, без загрузки в ядро.

[Build notes / Заметки о сборке](../../../patches/README.md) · [NVIDIA license notice / Лицензионное уведомление NVIDIA](COPYING.NVIDIA)
