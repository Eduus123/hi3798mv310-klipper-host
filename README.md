# Klipper Host en TV Box HiSilicon Hi3798MV310

Kit mínimo de 3 archivos para convertir una TV Box **HiSilicon Hi3798MV310** en un host de **Klipper**, automatizando:
1. Instalación del driver Wi-Fi **RTL8822CS** (`88x2cs.ko`) precompilado y sin ahorro de energía.
2. Migración paso a paso de **Debian 9 -> Debian 10 -> Debian 11 (Bullseye)** manteniendo el kernel `4.4.176` (necesaria para Python 3.9+ y dependencias de Klipper/Moonraker).
3. Configuración de puertos **USB-Serial** (`ch341`, `cp210x`, `ftdi_sio`, `cdc_acm` y eliminación de `brltty`).
4. Despliegue de **KIAUH** (Klipper, Moonraker y Mainsail/Fluidd).

> **Alcance:** Este repositorio prepara únicamente el sistema base de la TV Box y KIAUH. La compilación del firmware y el archivo `printer.cfg` dependen de cada impresora.

## Hardware probado
* **SoC:** HiSilicon Hi3798MV310 (ARMv7) — Kernel `4.4.176 SMP mod_unload ARMv7 p2v8`
* **Wi-Fi integrado:** Realtek RTL8822CS (SDIO `024C:C822` / `024C:D821`)
* **Imagen base de Linux:** `创维E900V21E_hi3798mv310_debian9`

## 1. Descargar e instalar la imagen base de Linux
Descarga la imagen `创维E900V21E_hi3798mv310_debian9.zip` desde la sección de **[Releases](https://github.com/Eduus123/hi3798mv310-klipper-host/releases)** de este repositorio y flashea la TV Box.

## 2. Primer acceso (antes de tener Wi-Fi)
Al arrancar Debian 9 por primera vez el Wi-Fi aún no estará activo. Elige una de estas dos opciones:

* **Opción A — Cable Ethernet + SSH (recomendado):** Conecta la TV Box al router por cable de red, busca su IP en tu router, entra por SSH (por ejemplo con PuTTY) y ejecuta:
  ```bash
  git clone [https://github.com/Eduus123/hi3798mv310-klipper-host.git](https://github.com/Eduus123/hi3798mv310-klipper-host.git)
  cd hi3798mv310-klipper-host
  chmod +x setup.sh
  ./setup.sh
  ```
  Una vez configurado el Wi-Fi con el Paso 1 del menú, puedes desconectar el cable Ethernet.

* **Opción B — Puerto serial UART (PuTTY a 115200 baudios) + Pendrive USB:** Descarga este repositorio en tu PC, cópialo a un pendrive en FAT32, conéctalo a la TV Box y ejecuta en la consola serial:
  ```bash
  lsblk
  mkdir -p /mnt/usb
  mount /dev/sda1 /mnt/usb
  cd /mnt/usb/hi3798mv310-klipper-host
  bash setup.sh
  ```

## 3. Notas importantes
* **No actualices a Debian 12:** el kernel `4.4.176` funciona de forma estable hasta Debian 11 (Bullseye).
* **Reinicia después de migrar a Debian 11:** al terminar el Paso 2 del menú, ejecuta `sudo reboot` e inicia sesión con un usuario normal (no `root`) para correr el Paso 4 (KIAUH).
* **Conectar tu impresora:** al finalizar, enchufa la impresora por USB y obtén la ruta de tu placa con `ls /dev/serial/by-id/` para agregarla en la sección `[mcu]` de tu `printer.cfg`.
