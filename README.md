# Klipper Host en TV Box HiSilicon Hi3798MV310

Kit mínimo de 3 archivos para convertir una TV Box **HiSilicon Hi3798MV310** en un host de **Klipper**, automatizando:
1. Instalación del driver Wi-Fi **RTL8822CS** (`88x2cs.ko`) precompilado y sin ahorro de energía.
2. Migración paso a paso de **Debian 9 -> Debian 10 -> Debian 11 (Bullseye)** manteniendo el kernel `4.4.176` (necesaria para Python 3.9+ y dependencias de Klipper/Moonraker).
3. Configuración de puertos **USB-Serial** (`ch341`, `cp210x`, `ftdi_sio`, `cdc_acm` y eliminación de `brltty`).
4. Despliegue de **KIAUH** (Klipper, Moonraker y Mainsail/Fluidd).

> **Alcance:** Este repositorio prepara únicamente el sistema base de la TV Box y KIAUH. La compilación del firmware y el archivo `printer.cfg` dependen de cada impresora.

## Hardware probado y herramientas
* **SoC:** HiSilicon Hi3798MV310 (ARMv7) — Kernel `4.4.176 SMP mod_unload ARMv7 p2v8`
* **Wi-Fi integrado:** Realtek RTL8822CS (SDIO `024C:C822` / `024C:D821`)
* **Imagen base de Linux:** `创维E900V21E_hi3798mv310_debian9`
* **Cliente SSH / Serial recomendado (Windows):** descarga PuTTY únicamente desde su **[página oficial de Simon Tatham](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)** (o su dominio oficial [putty.software](https://putty.software/)) para evitar instaladores modificados de terceros.

## 1. Descargar e instalar la imagen base de Linux
Descarga la imagen `创维E900V21E_hi3798mv310_debian9.zip` desde la sección de **[Releases](https://github.com/Eduus123/hi3798mv310-klipper-host/releases)** de este repositorio y flashea la TV Box.

## 2. Primer acceso y configuración del Wi-Fi
> **Importante:** Al arrancar Debian 9 por primera vez, el chip Wi-Fi **no funcionará** hasta que `setup.sh` instale el driver `88x2cs.ko`. Una vez cargado, el mismo script escaneará tus redes, te pedirá el nombre (SSID) y contraseña de tu Wi-Fi y dejará la conexión guardada para todos los reinicios futuros.

Elige una de estas dos opciones para entrar por primera vez y activar el Wi-Fi:

### Opción A — Cable Ethernet + SSH (más fácil)
1. Conecta la TV Box a tu router mediante un cable de red Ethernet y revisa en tu router qué dirección IP le asignó.
2. Abre **[PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)**, selecciona **SSH** (puerto `22`), escribe la IP de la TV Box e inicia sesión.
3. Descarga este repositorio y abre el instalador:
   ```bash
   git clone [https://github.com/Eduus123/hi3798mv310-klipper-host.git](https://github.com/Eduus123/hi3798mv310-klipper-host.git)
   cd hi3798mv310-klipper-host
   chmod +x setup.sh
   ./setup.sh
   ```
4. En el menú, selecciona **Paso 1: Instalar driver Wi-Fi (RTL8822CS) y conectar** (o la opción **1** de flujo completo).
5. Cuando el script te pregunte si deseas conectar a una red Wi-Fi ahora, responde `s`: aparecerá la lista de redes detectadas, escribe el **nombre de tu red (SSID)** y tu **contraseña** (al escribir la contraseña no se muestran caracteres; presiona Enter al terminar).
6. Al finalizar verás la nueva IP inalámbrica asignada a `wlan0`. Ya puedes desconectar el cable Ethernet y conectarte por SSH usando esa nueva IP.

### Opción B — Puerto serial UART + Pendrive USB (sin cable Ethernet)
1. En tu PC, descarga este repositorio desde el botón verde **Code -> Download ZIP**, descomprímelo y copia la carpeta `hi3798mv310-klipper-host` a un pendrive formateado en **FAT32**.
2. Conecta tu adaptador USB-TTL a los pines seriales (UART) de la TV Box, abre **[PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)**, elige **Serial**, pon tu puerto **COM** y velocidad **`115200`**, y enciende la TV Box.
3. Enchufa el pendrive en la TV Box, móntalo desde la consola serial y ejecuta el instalador:
   ```bash
   lsblk
   mkdir -p /mnt/usb
   mount /dev/sda1 /mnt/usb
   cd /mnt/usb/hi3798mv310-klipper-host
   bash setup.sh
   ```
   *(Si `lsblk` muestra tu pendrive con otro nombre, reemplaza `sda1` por el que corresponda).*
4. En el menú, elige **Paso 1: Instalar driver Wi-Fi (RTL8822CS) y conectar**. El script instalará `88x2cs.ko` directamente desde el pendrive (sin necesidad de internet).
5. Responde `s` cuando pregunte si quieres conectarte ahora, elige tu red de la lista e ingresa el **SSID** y la **contraseña**.
6. Anota la dirección IP que aparecerá en `wlan0`: con el Wi-Fi ya activo e internet funcionando, puedes continuar con el **Paso 2 (Debian 9 -> 11)** o desconectar el cable serial y seguir por SSH desde PuTTY.

## 3. Continuar con la instalación y notas importantes
* **No actualices a Debian 12:** el kernel `4.4.176` funciona de forma estable hasta Debian 11 (Bullseye).
* **Reinicia después de migrar a Debian 11:** al terminar el **Paso 2** del menú, ejecuta `sudo reboot` e inicia sesión con un usuario normal (no `root`) para correr el **Paso 4 (KIAUH)** e instalar Klipper, Moonraker y Mainsail/Fluidd.
* **Conectar tu impresora:** al finalizar, enchufa la impresora por USB y obtén la ruta de tu placa con `ls /dev/serial/by-id/` para agregarla en la sección `[mcu]` de tu `printer.cfg`.
