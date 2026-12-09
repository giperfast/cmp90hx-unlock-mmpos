# Файлы драйвера / Driver files

[Русский](#русский) · [English](#english)

## Русский

Эти файлы уже включены в репозиторий. Для установки оставьте их в этой папке и выполняйте команды из [основной инструкции](../../../README.ru.md).

| Файл | Что это |
| --- | --- |
| `nvidia.ko.zst` | Основной модуль драйвера NVIDIA |
| `nvidia-uvm.ko.zst` | Модуль управления памятью GPU для вычислительных задач CUDA |
| [SHA256SUMS](SHA256SUMS) | Контрольные суммы обоих файлов |
| [COPYING.NVIDIA](COPYING.NVIDIA) | Лицензионное уведомление NVIDIA |

Распаковывать `.zst` не нужно. Чтобы проверить скачанные файлы, откройте **корневую папку репозитория** и выполните `bash scripts/verify.sh --archive`. Если увидите `SHA-256 OK`, оба файла совпадают с опубликованными контрольными суммами.

В публичной копии основного модуля убрано имя сборочной машины из строки сборки. Других изменений в распакованном модуле нет. Файл UVM побайтно совпадает с проверенной резервной копией. Публичную пару проверили на диске, без загрузки в ядро. [Заметки о сборке](../../../patches/README.md#русский).

## English

These files come with the repository. Leave them in this folder and follow the [main installation guide](../../../README.md).

| File | What it contains |
| --- | --- |
| `nvidia.ko.zst` | The main NVIDIA driver module |
| `nvidia-uvm.ko.zst` | The GPU memory management module used by CUDA workloads |
| [SHA256SUMS](SHA256SUMS) | Checksums for both files |
| [COPYING.NVIDIA](COPYING.NVIDIA) | NVIDIA's license notice |

Leave the `.zst` files compressed. To check your download, open the **top-level repository folder** and run `bash scripts/verify.sh --archive`. If you see `SHA-256 OK`, both files match the published checksums.

The public copy of the main module removes the machine name from the build label. The rest of the decompressed module is unchanged. The UVM file matches the tested backup byte for byte. The public pair was verified on disk and has not been loaded into a running kernel. [Build notes](../../../patches/README.md#english).
