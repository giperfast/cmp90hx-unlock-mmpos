# Как собраны модули / How the modules were built

[Русский](#русский) · [English](#english)

## Русский

Если вы хотите установить драйвер, начните с [пошаговой инструкции](../README.ru.md). В этой папке собраны сведения о происхождении файлов и совместимости.

### Что удалось собрать

За основу взяли открытые модули NVIDIA `610.43.03` и заголовки ядра mmpOS `7.3.7-mmp`. Полная сборка остановилась на графической части. Код NVIDIA для управления экраном ожидал другие функции и типы данных, чем предоставляло это ядро. В журнале ошибки указаны в `nvidia-drm/nvidia-drm-drv.c` рядом с `drm_atomic_state` и `drm_atomic_commit`.

При следующей сборке удалось получить два модуля для вычислений, `nvidia.ko` и `nvidia-uvm.ko`. Именно эта пара включена в репозиторий. Установщик даёт ей приоритет при загрузке и отключает автоматическую загрузку графических модулей по алиасам. Штатные графические файлы остаются на диске и могут загружаться явно или как зависимости. Рабочий стол через NVIDIA с этим установщиком не проверялся.

### Как отличить штатные модули от модифицированных

`SRCVERSION` — это идентификатор сборки, который можно прочитать у модуля. Версия драйвера в обеих колонках — `610.43.03`.

| Модуль | Штатный на рабочей системе | Модифицированный |
| --- | --- | --- |
| `nvidia` | `3888686C90422DC4D7DA9EC` | `EE08AD8A0CBC3E4075F4D09` |
| `nvidia_uvm` | `1EBDCC8C884CBAAE4132E64` | `36A1D58C72E7593AA99A9E0` |

### Исходники и лицензии

Автор репозитория внёс изменения и разрешил публикацию бинарников. Сохранились журналы сборки, а временный каталог, исходные патчи и скрипты сборки найти не удалось. Журналы не подтверждают наличия отдельного исправления для графической части.

Исходный проект принадлежит NVIDIA Corporation & Affiliates. Открытые модули NVIDIA распространяются по двойной лицензии MIT/GPLv2, и опубликованные файлы сохранили метку `Dual MIT/GPL`. У других компонентов драйвера могут быть свои условия. [Исходный релиз NVIDIA](https://github.com/NVIDIA/open-gpu-kernel-modules/releases/tag/610.43.03) · [Лицензионное уведомление из релиза](../drivers/610.43.03/7.3.7-mmp/COPYING.NVIDIA) · [Условия NVIDIA для других компонентов драйвера](https://www.nvidia.com/en-us/drivers/nvidia-license/).

## English

If you want to install the driver, start with the [step-by-step guide](../README.md). This page explains where the files came from and what we know about compatibility.

### What built successfully

The build started with NVIDIA's open `610.43.03` modules and the headers for mmpOS kernel `7.3.7-mmp`. The full build stopped in the graphics code. NVIDIA's display code expected functions and data types that differed from what this kernel provided. The build log reports errors in `nvidia-drm/nvidia-drm-drv.c` involving `drm_atomic_state` and `drm_atomic_commit`.

A later build produced the two compute modules, `nvidia.ko` and `nvidia-uvm.ko`. Those are the modules included here. The installer gives them priority when Linux loads modules and disables alias-based autoloading of the graphics modules. The stock graphics files stay on disk and can still be loaded explicitly or as dependencies. A desktop session using NVIDIA has not been tested with this installer.

### How to tell the stock and modified builds apart

`SRCVERSION` is a build identifier you can read from a module. Both columns use NVIDIA driver version `610.43.03`.

| Module | Stock on the working setup | Modified |
| --- | --- | --- |
| `nvidia` | `3888686C90422DC4D7DA9EC` | `EE08AD8A0CBC3E4075F4D09` |
| `nvidia_uvm` | `1EBDCC8C884CBAAE4132E64` | `36A1D58C72E7593AA99A9E0` |

### Source and licenses

The repository maintainer made the changes and authorized publishing the binaries. The build logs survived. The temporary build directory, source patches and build scripts could not be recovered. The logs do not establish that a separate graphics fix was made.

NVIDIA Corporation & Affiliates holds the upstream copyright. NVIDIA's open modules are dual licensed under MIT/GPLv2, and the published files retain the `Dual MIT/GPL` module label. Other driver components can have separate terms. [Upstream NVIDIA release](https://github.com/NVIDIA/open-gpu-kernel-modules/releases/tag/610.43.03) · [License notice from that release](../drivers/610.43.03/7.3.7-mmp/COPYING.NVIDIA) · [NVIDIA terms for other driver components](https://www.nvidia.com/en-us/drivers/nvidia-license/).
