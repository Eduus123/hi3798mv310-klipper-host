🌐 **Language / Idioma:** **English** | [Español](README.es.md)

# Klipper Host on HiSilicon Hi3798MV310 TV Box

A minimal kit to repurpose a **HiSilicon Hi3798MV310** TV Box as a dedicated **Klipper** host, automating the hardest parts of this hardware:
1. Precompiled **RTL8822CS** Wi-Fi driver (`88x2cs.ko`) with power saving disabled to prevent drops during long prints.
2. Step-by-step migration from **Debian 9 -> Debian 10 -> Debian 11 (Bullseye)** while keeping the stock `4.4.176` kernel (required for Python 3.9+ and Klipper/Moonraker dependencies).
3. **USB-Serial** driver and permission setup (`ch341`, `cp210x`, `ftdi_sio`, `cdc_acm`, and removing `brltty`).
4. **KIAUH** deployment (Klipper, Moonraker, and Mainsail/Fluidd).

> **Scope:** This repository only sets up the TV Box base OS and KIAUH. Compiling your printer's MCU firmware and configuring `printer.cfg` depend on your specific 3D printer.

## Tested Hardware
* **SoC:** HiSilicon Hi3798MV310 (ARMv7) — Kernel `4.4.176 SMP mod_unload ARMv7 p2v8`
* **Onboard Wi-Fi:** Realtek RTL8822CS (SDIO `024C:C822` / `024C:D821`)
* **Base Linux Image:** `创维E900V21E_hi3798mv310_debian9`

---

## Step 1: Flash the Base Linux Image
1. Download `创维E900V21E_hi3798mv310_debian9.zip` from the **[Releases](https://github.com/Eduus123/hi3798mv310-klipper-host/releases)** section of this repository.
2. Flash the image onto the TV Box.

> **Default login:** The base image boots with the `root` user (the factory password is usually `ecoo1234`, `1234`, or `root`). You can change it at any time by running `passwd` in the terminal.

---

## Step 2: Run the Installer (`setup.sh`)
On first boot with Debian 9, Wi-Fi will not work yet until the driver is loaded. Choose how to load `setup.sh` on this first boot:

### Option A — Ethernet Cable (Recommended)
1. Plug the TV Box into your router via Ethernet and connect via SSH as `root` (see **Step 4: How to Use SSH** below).
2. Clone this repository and launch the installer:
   ```bash
   git clone [https://github.com/Eduus123/hi3798mv310-klipper-host.git](https://github.com/Eduus123/hi3798mv310-klipper-host.git)
   cd hi3798mv310-klipper-host
   chmod +x setup.sh
   ./setup.sh
   ```

### Option B — No Ethernet (UART Serial Console + USB Flash Drive)
If you prefer to access the TV Box via its internal UART serial pins, you can use any of these modules plugged into your PC's USB port:

* **Dedicated USB-TTL adapters (recommended, set to `3.3V`):** `CP2102`, `CH340G`, `FT232RL`, or `PL2303`. Connect adapter `TX` to board `RX`, `RX` to `TX`, and `GND` to `GND`.
* **Arduino Uno (as a USB-Serial bridge — tested):** If you don't have a USB-TTL adapter on hand, you can use an Arduino Uno by placing a **jumper wire between `RESET` and `GND`** on the Arduino (this bypasses its microcontroller and uses only its USB-serial chip). Then connect `GND` to `GND`, `TX` to `TX`, and `RX` to `RX` on the TV Box *(if no text appears on boot, swap `TX` and `RX`)*.

> **Voltage Warning:** Connect **only `TX`, `RX`, and `GND`**. **Never connect `5V`, `3.3V`, or `VCC`** from the adapter or Arduino to the TV Box; power the TV Box with its own power supply. Also note that an Arduino Uno uses 5V logic while the TV Box uses 3.3V — it works as a practical workaround if you already own one, but a 3.3V USB-TTL adapter is recommended for regular use.

**Steps via serial console:**
1. On your PC, download this repository via the green **Code -> Download ZIP** button, extract it, and copy the `hi3798mv310-klipper-host` folder to a **FAT32** USB flash drive.
2. Connect your serial adapter (or Arduino Uno) to the TV Box, open **[PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)** in **Serial** mode (your **COM** port, speed **`115200`**), and power on the TV Box.
3. Plug the USB flash drive into the TV Box, mount it, and run the installer:
   ```bash
   lsblk
   mkdir -p /mnt/usb
   mount /dev/sda1 /mnt/usb
   cd /mnt/usb/hi3798mv310-klipper-host
   bash setup.sh
   ```
   *(If `lsblk` lists your drive under a different name, replace `sda1` accordingly).*

### Order inside the `setup.sh` Menu
1. **Step 1 (Wi-Fi):** Installs `88x2cs.ko` without compiling and prompts for your Wi-Fi network.
2. **Step 2 (Debian 9 -> 10 -> 11):** Upgrades the OS to Debian 11 while preserving the `4.4.176` kernel. **Do not unplug the TV Box** (takes 15–30 min) and **do not upgrade to Debian 12**.
3. **Step 3 (USB-Serial):** Enables USB-Serial drivers and permissions for 3D printer mainboards.
4. **Reboot the TV Box** with `sudo reboot` (or `reboot` if logged in as `root`).
5. **Step 4 (KIAUH):** Run `./setup.sh` again and choose Step 4.
   * If you are still logged in as `root`, the script will offer to create the **`klipper`** user. Answer `s` and **set your own password** (entered twice; press Enter on the optional name/phone prompts and confirm with `Y`).
   * Log in as **`klipper`** with your new password, run `./setup.sh` -> **Step 4**, and install **Klipper, Moonraker, and Mainsail (or Fluidd)**.

> **Note on Linux passwords:** When typing any password in the terminal, **no characters or asterisks (`*`) will appear**. Type it normally and press Enter.

---

## Step 3: Connect the TV Box to Wi-Fi
1. When running **Step 1** of `setup.sh`, the script loads `88x2cs.ko` and asks if you want to connect to a Wi-Fi network (`s/N`).
2. Answer `s`: a list of nearby networks will appear.
3. Type your exact **network name (SSID)** and **Wi-Fi password**.
4. The connection is saved permanently for future reboots, and the screen will display the new wireless **IP address** assigned to `wlan0` (for example, `192.168.1.50`).
5. You can now unplug the Ethernet or serial cable and manage the TV Box completely over Wi-Fi.

*(If you ever forget the TV Box's IP address, check your router's connected devices list).*

---

## Step 4: How to Use SSH from Your PC
To access the TV Box terminal from Windows (over Ethernet or Wi-Fi), you can use **PowerShell**, **CMD**, or **PuTTY**:

### Using PowerShell or CMD (Built into Windows — No Install Needed)
1. Press the **Windows** key, type `PowerShell` or `CMD` (*Command Prompt*), and open it.
2. Run the following command, replacing `192.168.1.50` with your TV Box's IP address (use `root` before creating the `klipper` user, and `klipper` afterward):
   ```powershell
   ssh klipper@192.168.1.50
   ```
3. On first connection, type `yes` to confirm the host fingerprint and press Enter.
4. Type your password (nothing will appear on screen) and press Enter.

### Using PuTTY
1. Download PuTTY only from **[Simon Tatham's official page](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)** (or the official domain [putty.software](https://putty.software/)) to avoid third-party bundled installers.
2. Open PuTTY and fill in:
   * **Host Name (or IP address):** your TV Box IP (e.g., `192.168.1.50`)
   * **Port:** `22`
   * **Connection type:** `SSH`
3. Click **Open** (click **Accept** on the first-time security alert).
4. At `login as:`, type your username (`root` or `klipper`), press Enter, then enter your password and press Enter.

---

## Step 5: Open Mainsail / Fluidd and Connect Your Printer
* **Web interface:** Once Klipper and Mainsail (or Fluidd) are installed via KIAUH, open a browser on your PC or phone and go to your TV Box's IP address (e.g., `http://192.168.1.50`).
* **Find your printer's serial ID:** Plug your 3D printer into the TV Box via USB, connect via SSH, and run:
  ```bash
  ls /dev/serial/by-id/
  ```
  Paste that path under `[mcu]` in your `printer.cfg`.
