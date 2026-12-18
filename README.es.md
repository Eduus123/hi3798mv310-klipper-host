**Idioma / Language:** [English](README.md) | **Español**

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

---

## Paso 1: Instalar la imagen base de Linux
1. Descarga `创维E900V21E_hi3798mv310_debian9.zip` desde la sección de **[Releases](https://github.com/Eduus123/hi3798mv310-klipper-host/releases)** de este repositorio.
2. Flashea la imagen en la TV Box.

> **Usuario inicial de fábrica:** La imagen arranca con el usuario `root` (la contraseña de fábrica suele ser `ecoo1234`, `1234` o `root`). Si quieres cambiarla en cualquier momento, escribe `passwd` en la consola.

---

## Paso 2: Ejecutar el instalador (`setup.sh`)
Al arrancar Debian 9 por primera vez el Wi-Fi aún no estará activo. Elige cómo cargar `setup.sh` en este primer arranque:

### Opción A — Con cable Ethernet (recomendado)
1. Conecta la TV Box a tu router por cable de red y entra por SSH como `root` (ver **Paso 4: Cómo usar SSH** más abajo).
2. Descarga este repositorio y ejecuta el instalador:
   ```bash
   git clone [https://github.com/Eduus123/hi3798mv310-klipper-host.git](https://github.com/Eduus123/hi3798mv310-klipper-host.git)
   cd hi3798mv310-klipper-host
   chmod +x setup.sh
   ./setup.sh
   ```

### Opción B — Sin Ethernet (por puerto serial UART + pendrive USB)
Si prefieres acceder por el puerto serial interno de la placa de la TV Box, puedes usar cualquiera de estos módulos conectados al USB de tu PC:

* **Adaptadores USB-TTL dedicados (recomendado, configurados a `3.3V`):** `CP2102`, `CH340G`, `FT232RL` o `PL2303`. Conecta `TX` del módulo a `RX` de la placa, `RX` a `TX` y `GND` a `GND`.
* **Arduino Uno (en modo puente USB-Serial — probado):** si no tienes un adaptador USB-TTL a mano, puedes usar un Arduino Uno colocando un **cable puente entre los pines `RESET` y `GND`** del Arduino (esto desactiva su microcontrolador para usar solo su conversor serial). Luego conecta `GND` con `GND`, `TX` con `TX` y `RX` con `RX` de la TV Box *(si no aparece texto en pantalla, invierte `TX` y `RX`)*.

> **Advertencia de voltaje:** Conecta **únicamente `TX`, `RX` y `GND`**. **Nunca conectes el pin `5V`, `3.3V` o `VCC`** del módulo o del Arduino a la TV Box; la TV Box debe encenderse con su propia fuente de poder. Ten en cuenta también que el Arduino Uno trabaja con lógica de 5V (mientras que la TV Box usa 3.3V): sirve como alternativa práctica si ya lo tienes, pero para uso prolongado se recomienda un adaptador USB-TTL de 3.3V.

**Pasos con puerto serial:**
1. En tu PC, descarga este repositorio desde el botón verde **Code -> Download ZIP**, descomprímelo y copia la carpeta `hi3798mv310-klipper-host` a un pendrive en **FAT32**.
2. Conecta tu módulo serial (o Arduino Uno) a la TV Box, abre **[PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)** en modo **Serial** (tu puerto **COM**, velocidad **`115200`**) y enciende la TV Box.
3. Enchufa el pendrive en la TV Box, móntalo y ejecuta el instalador:
   ```bash
   lsblk
   mkdir -p /mnt/usb
   mount /dev/sda1 /mnt/usb
   cd /mnt/usb/hi3798mv310-klipper-host
   bash setup.sh
   ```
   *(Si `lsblk` muestra tu pendrive con otro nombre, cambia `sda1` por el que corresponda).*

### Orden dentro del menú de `setup.sh`
1. **Paso 1 (Wi-Fi):** Instala `88x2cs.ko` sin necesidad de compilar y te pregunta tu red Wi-Fi.
2. **Paso 2 (Debian 9 -> 10 -> 11):** Actualiza el sistema a Debian 11 manteniendo el kernel `4.4.176`. **No desconectes la TV Box** (tarda 15–30 min) y **no actualices a Debian 12**.
3. **Paso 3 (USB-Serial):** Habilita los drivers para placas de impresoras 3D.
4. **Reinicia la TV Box** con `sudo reboot` (o `reboot` si estás como `root`).
5. **Paso 4 (KIAUH):** Vuelve a ejecutar `./setup.sh` y elige el Paso 4.
   * Si aún estás como `root`, el script te preguntará si deseas crear el usuario **`klipper`**. Responde `s` y **elige la contraseña que quieras usar** (te la pedirá dos veces; en los campos opcionales de nombre/teléfono solo presiona Enter y confirma con `Y`).
   * Luego inicia sesión como **`klipper`** con la contraseña que acabas de crear, ejecuta `./setup.sh` -> **Paso 4** e instala **Klipper, Moonraker y Mainsail (o Fluidd)**.

> **Nota sobre contraseñas en Linux:** Al escribir cualquier contraseña en la consola **no verás letras ni asteriscos (`*`)**. Escríbela normalmente y presiona Enter.

---

## Paso 3: Conectar por Wi-Fi a la TV Box
1. Al ejecutar el **Paso 1** de `setup.sh`, el script cargará el driver `88x2cs.ko` y te preguntará si quieres conectarte a tu red Wi-Fi (`s/N`).
2. Responde `s`: aparecerá la lista de redes cercanas.
3. Escribe el **nombre exacto de tu red (SSID)** y luego tu **contraseña de Wi-Fi**.
4. La conexión quedará guardada automáticamente para todos los reinicios futuros y en pantalla verás la **dirección IP inalámbrica** asignada a `wlan0` (por ejemplo, `192.168.1.50`).
5. Ya puedes desconectar el cable Ethernet o el cable serial y manejar la TV Box completamente por Wi-Fi.

*(Si luego olvidas la IP de la TV Box, puedes verla en la lista de dispositivos conectados de tu router).*

---

## Paso 4: Cómo usar SSH desde tu PC
Para entrar a la consola de la TV Box desde Windows (por Ethernet o ya conectada por Wi-Fi), puedes usar **PowerShell**, **CMD** o **PuTTY**:

### Con PowerShell o CMD
1. Presiona la tecla **Windows**, escribe `PowerShell` o `CMD` (*Símbolo del sistema*) y ábrelo.
2. Escribe el siguiente comando cambiando `192.168.1.50` por la IP real de tu caja (usa `root` antes de crear el usuario `klipper`, y `klipper` después):
   ```powershell
   ssh klipper@192.168.1.50
   ```
3. La primera vez te preguntará si confías en el equipo (`Are you sure you want to continue connecting?`); escribe `yes` y presiona Enter.
4. Escribe tu contraseña (no se verán caracteres) y presiona Enter.

### Con PuTTY
1. Descarga PuTTY únicamente desde la **[página oficial de Simon Tatham](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)** (o su dominio oficial [putty.software](https://putty.software/)) para evitar instaladores modificados de terceros.
2. Abre PuTTY y completa:
   * **Host Name (or IP address):** la IP de tu TV Box (ejemplo: `192.168.1.50`).
   * **Port:** `22`
   * **Connection type:** `SSH`
3. Haz clic en **Open** (la primera vez aparecerá un aviso de seguridad; pulsa **Accept**).
4. En `login as:` escribe tu usuario (`root` o `klipper`), presiona Enter, escribe tu contraseña y presiona Enter.

---

## Paso 5: Abrir Mainsail / Fluidd y conectar tu impresora
* **Interfaz web:** Una vez instalado Klipper y Mainsail (o Fluidd) desde KIAUH, abre el navegador de tu PC o celular y entra directamente a la IP de la TV Box (por ejemplo, `http://192.168.1.50`).
* **Identificar tu impresora:** Conéctala por USB a la TV Box, entra por SSH y ejecuta:
  ```bash
  ls /dev/serial/by-id/
  ```
  Copia esa ruta en la sección `[mcu]` de tu propio `printer.cfg`.
