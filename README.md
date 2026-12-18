**Language / Idioma:** **English** | [Español](README.es.md)

# Klipper Host on HiSilicon Hi3798MV310 TV Box

Minimal 3-file kit to turn a **HiSilicon Hi3798MV310** TV Box into a **Klipper** host, automating:
1. Installation of the precompiled **RTL8822CS** Wi-Fi driver (`88x2cs.ko`) with power saving disabled.
2. Step-by-step migration from **Debian 9 -> Debian 10 -> Debian 11 (Bullseye)** while keeping the `4.4.176` kernel (required for Python 3.9+ and Klipper/Moonraker dependencies).
3. **USB-Serial** port setup (`ch341`, `cp210x`, `ftdi_sio`, `cdc_acm`, and removing `brltty`).
4. **KIAUH** deployment (Klipper, Moonraker, and Mainsail/Fluidd).

> **Scope:** This repository only prepares the TV Box base OS and KIAUH. Compiling the firmware and setting up `printer.cfg` depend on your specific printer.

## Tested Hardware
- **SoC:** HiSilicon Hi3798MV310 (ARMv7) — Kernel `4.4.176 SMP mod_unload ARMv7 p2v8`
- **Onboard Wi-Fi:** Realtek RTL8822CS (SDIO `024C:C822` / `024C:D821`)
- **Base Linux Image:** `创维E900V21E_hi3798mv310_debian9`

---

## Step 1: Install the Base Linux Image
1. Download `创维E900V21E_hi3798mv310_debian9.zip` from the **[Releases](https://github.com/Eduus123/hi3798mv310-klipper-host/releases)** section of this repository.
2. Flash the image onto the TV Box.

> **Default factory user:** The image boots with the `root` user (the factory password is usually `ecoo1234`, `1234`, or `root`). If you want to change it at any time, type `passwd` in the terminal.

---

## Step 2: Run the Installer (`setup.sh`)
When booting Debian 9 for the first time, Wi-Fi will not be active yet. Choose how to load `setup.sh` on this first boot:

### Option A — With an Ethernet Cable (Recommended)
1. Connect the TV Box to your router using an Ethernet cable and log in via SSH as `root` (see **Step 4: How to Use SSH** below).
2. Clone this repository and run the installer:
   ```bash
   git clone [https://github.com/Eduus123/hi3798mv310-klipper-host.git](https://github.com/Eduus123/hi3798mv310-klipper-host.git)
   cd hi3798mv310-klipper-host
   chmod +x setup.sh
   ./setup.sh
   ```

### Option B — Without Ethernet (UART Serial Port + USB Flash Drive)
If you prefer to access the TV Box through its internal UART serial port, you can use any of these modules connected to your PC's USB port:

- **Dedicated USB-TTL adapters (recommended, set to `3.3V`):** `CP2102`, `CH340G`, `FT232RL`, or `PL2303`. Connect the module's `TX` to the board's `RX`, `RX` to `TX`, and `GND` to `GND`.
- **Arduino Uno (in USB-Serial bridge mode — tested):** if you don't have a USB-TTL adapter on hand, you can use an Arduino Uno by placing a **jumper wire between the `RESET` and `GND` pins** on the Arduino (this disables its microcontroller so you only use its serial converter). Then connect `GND` to `GND`, `TX` to `TX`, and `RX` to `RX` on the TV Box *(if no text appears on screen, swap `TX` and `RX`)*.

> **Voltage Warning:** Connect **only `TX`, `RX`, and `GND`**. **Never connect the `5V`, `3.3V`, or `VCC` pin** from the adapter or Arduino to the TV Box; the TV Box must be powered with its own power supply. Also keep in mind that the Arduino Uno uses 5V logic (while the TV Box uses 3.3V): it works as a practical alternative if you already have one, but a 3.3V USB-TTL adapter is recommended for prolonged use.

**Steps using the serial port:**
1. On your PC, download this repository from the green **Code -> Download ZIP** button, extract it, and copy the `hi3798mv310-klipper-host` folder to a **FAT32** USB flash drive.
2. Connect your serial module (or Arduino Uno) to the TV Box, open **[PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)** in **Serial** mode (your **COM** port, speed **`115200`**), and power on the TV Box.
3. Plug the USB flash drive into the TV Box, mount it, and run the installer:
   ```bash
   lsblk
   mkdir -p /mnt/usb
   mount /dev/sda1 /mnt/usb
   cd /mnt/usb/hi3798mv310-klipper-host
   bash setup.sh
   ```
   *(If `lsblk` shows your flash drive under a different name, replace `sda1` with the matching one).*

### Order Inside the `setup.sh` Menu
1. **Step 1 (Wi-Fi):** Installs `88x2cs.ko` without compiling and asks for your Wi-Fi network.
2. **Step 2 (Debian 9 -> 10 -> 11):** Upgrades the system to Debian 11 while keeping the `4.4.176` kernel. **Do not unplug the TV Box** (takes 15–30 min) and **do not upgrade to Debian 12**.
3. **Step 3 (USB-Serial):** Enables drivers for 3D printer mainboards.
4. **Reboot the TV Box** with `sudo reboot` (or `reboot` if logged in as `root`).
5. **Step 4 (KIAUH):** Run `./setup.sh` again and select Step 4.
  - If you are still logged in as `root`, the script will ask if you want to create the **`klipper`** user. Answer `s` and **choose the password you want to use** (it will ask for it twice; press Enter on the optional name/phone fields and confirm with `Y`).
  - Then log in as **`klipper`** with the password you just created, run `./setup.sh` -> **Step 4**, and install **Klipper, Moonraker, and Mainsail (or Fluidd)**.

> **Note on Linux passwords:** When typing any password in the terminal, **you will not see any letters or asterisks (`*`)**. Type it normally and press Enter.

---

## Step 3: Connect the TV Box to Wi-Fi
1. When running **Step 1** of `setup.sh`, the script will load the `88x2cs.ko` driver and ask if you want to connect to your Wi-Fi network (`s/N`).
2. Answer `s`: a list of nearby networks will appear.
3. Enter your exact **network name (SSID)** and then your **Wi-Fi password**.
4. The connection will be saved automatically for all future reboots, and the **wireless IP address** assigned to `wlan0` will be displayed on screen (for example, `192.168.1.50`).
5. You can now unplug the Ethernet or serial cable and manage the TV Box completely over Wi-Fi.

*(If you forget the TV Box's IP later, you can find it in your router's connected devices list).*

---

## Step 4: How to Use SSH from Your PC
To access the TV Box terminal from Windows (over Ethernet or once connected to Wi-Fi), you can use **PowerShell**, **CMD**, or **PuTTY**:

### Using PowerShell or CMD
1. Press the **Windows** key, type `PowerShell` or `CMD` (*Command Prompt*), and open it.
2. Run the following command, replacing `192.168.1.50` with your TV Box's actual IP (use `root` before creating the `klipper` user, and `klipper` afterward):
   ```powershell
   ssh klipper@192.168.1.50
   ```
3. The first time, it will ask if you trust the device (`Are you sure you want to continue connecting?`); type `yes` and press Enter.
4. Type your password (no characters will appear) and press Enter.

### Using PuTTY
1. Download PuTTY only from **[Simon Tatham's official page](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html)** (or its official domain [putty.software](https://putty.software/)) to avoid modified third-party installers.
2. Open PuTTY and fill in:
  - **Host Name (or IP address):** your TV Box IP (example: `192.168.1.50`).
  - **Port:** `22`
  - **Connection type:** `SSH`
3. Click **Open** (the first time a security alert will appear; click **Accept**).
4. At `login as:`, type your username (`root` or `klipper`), press Enter, type your password, and press Enter.

---

## Step 5: Open Mainsail / Fluidd and Connect Your Printer
- **Web interface:** Once Klipper and Mainsail (or Fluidd) are installed via KIAUH, open a browser on your PC or phone and go directly to the TV Box's IP (for example, `http://192.168.1.50`).
- **Identify your printer:** Connect it to the TV Box via USB, log in via SSH, and run:
  ```bash
  ls /dev/serial/by-id/
  ```
  Copy that path into the `[mcu]` section of your `printer.cfg`.
