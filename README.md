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

## 2. Cómo conectarse a la TV Box desde tu PC
Para controlar la TV Box y ejecutar el instalador no necesitas conectarle pantalla ni teclado; todo se hace desde tu PC:

### A. Conexión por red (SSH) — Recomendado
1. **Encuentra la IP de la TV Box:** entra a la página de configuración de tu router (o usa una app de escaneo de red local como *Fing* o *Advanced IP Scanner*) y busca la IP asignada a la TV Box (por ejemplo, `192.168.1.50`).
2. **Conéctate usando [PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html):**
   * En **Host Name (or IP address)** escribe la IP de la TV Box.
   * Verifica que **Port** esté en `22` y **Connection type** en **SSH**.
   * Haz clic en **Open**. La primera vez aparecerá un aviso de seguridad (*PuTTY Security Alert*); haz clic en **Accept**.
   * En la pantalla negra (`login as:`) escribe el usuario (`root` la primera vez, o `klipper` cuando ya lo hayas creado) y presiona Enter, luego escribe la contraseña y presiona Enter.
   * *(Alternativa sin instalar nada en Windows 10/11: abre **PowerShell** y escribe `ssh root@192.168.1.50` cambiando por tu IP).*

### B. Conexión por cable serial (UART) — Si no usas cable Ethernet
1. Conecta un adaptador **USB-TTL** al puerto serial interno de la placa de la TV Box (`TX`, `RX` y `GND`).
2. Abre el **Administrador de dispositivos** de Windows -> **Puertos (COM y LPT)** y anota el número de puerto (ejemplo: `COM3`).
3. Abre **[PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)**, selecciona **Connection type: Serial**, escribe tu puerto en **Serial line** (`COM3`), pon **Speed** en **`115200`** y haz clic en **Open** antes de encender la TV Box.

### C. Acceso a la impresora (Mainsail / Fluidd) al terminar todo
Una vez instalado Klipper y Mainsail (o Fluidd) en el Paso 4, solo abre el navegador web de tu PC o celular y escribe directamente la IP de la TV Box en la barra de direcciones (por ejemplo, `http://192.168.1.50`).

## 3. Usuarios y contraseñas (qué te pedirá el instalador)
> **Nota importante sobre Linux:** Cuando escribas cualquier contraseña en la consola (PuTTY o PowerShell), **no aparecerán letras ni asteriscos (`*`) en pantalla**. No es un error del teclado: escribe tu contraseña con normalidad y presiona Enter.

1. **Primer inicio de sesión (`root`):** La imagen base viene con el usuario administrador `root` y contraseña de fábrica (habitualmente `ecoo1234`, `1234` o `root`). Si deseas cambiarla por seguridad en cualquier momento, ejecuta `passwd` y escribe tu nueva clave dos veces.
2. **Contraseña de tu Wi-Fi (Paso 1 de `setup.sh`):** El instalador te la pedirá de forma interactiva y la dejará guardada para todos los reinicios futuros.
3. **Contraseña del usuario `klipper` (Paso 4 de `setup.sh`):** Klipper y KIAUH no deben instalarse como `root`. Al elegir el Paso 4 siendo `root`, el script te preguntará si deseas crear el usuario `klipper`:
   * Responde `s` y el sistema te pedirá **escribir y confirmar la contraseña que tú elijas** para `klipper`.
   * Luego pedirá datos opcionales (*Full Name*, *Room Number*, etc.): simplemente presiona **Enter** en cada uno y confirma con `Y`.
   * A partir de ese momento, inicia sesión por SSH como **`klipper`** usando esa contraseña (la misma que te pedirá cuando el script use `sudo`).

## 4. Primer acceso y configuración del Wi-Fi
> **Importante:** Al arrancar Debian 9 por primera vez, el chip Wi-Fi **no funcionará** hasta que `setup.sh` instale el driver `88x2cs.ko`. Una vez cargado, el mismo script escaneará tus redes, te pedirá el nombre (SSID) y contraseña de tu Wi-Fi y dejará la conexión guardada automáticamente.

### Opción A — Cable Ethernet + SSH (más fácil)
1. Conecta la TV Box a tu router por cable Ethernet y entra por SSH desde tu PC (Sección 2A).
2. Descarga este repositorio y abre el instalador:
   ```bash
   git clone [https://github.com/Eduus123/hi3798mv310-klipper-host.git](https://github.com/Eduus123/hi3798mv310-klipper-host.git)
   cd hi3798mv310-klipper-host
   chmod +x setup.sh
   ./setup.sh
   ```
3. En el menú, selecciona **Paso 1: Instalar driver Wi-Fi (RTL8822CS) y conectar** (o la opción **1** de flujo completo).
4. Responde `s` cuando pregunte si deseas conectar a una red ahora: aparecerá la lista de redes detectadas, escribe el **nombre de tu red (SSID)** y tu **contraseña**.
5. Al terminar verás la nueva IP inalámbrica asignada a `wlan0`. Ya puedes desconectar el cable Ethernet y conectarte por SSH usando esa nueva IP.

### Opción B — Puerto serial UART + Pendrive USB (sin cable Ethernet)
1. En tu PC, descarga este repositorio desde el botón verde **Code -> Download ZIP**, descomprímelo y copia la carpeta `hi3798mv310-klipper-host` a un pendrive formateado en **FAT32**.
2. Conéctate por puerto serial desde PuTTY (Sección 2B).
3. Enchufa el pendrive en la TV Box, móntalo desde la consola y ejecuta el instalador:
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

## 5. Continuar con la instalación y notas importantes
* **No actualices a Debian 12:** el kernel `4.4.176` funciona de forma estable hasta Debian 11 (Bullseye).
* **Reinicia después de migrar a Debian 11:** al terminar el **Paso 2** del menú, ejecuta `sudo reboot` y luego corre el **Paso 4 (KIAUH)** para crear el usuario `klipper` (si aún estás en `root`) e instalar Klipper, Moonraker y Mainsail/Fluidd.
* **Conectar tu impresora:** al finalizar, enchufa la impresora por USB y obtén la ruta de tu placa con `ls /dev/serial/by-id/` para agregarla en la sección `[mcu]` de tu `printer.cfg`.
