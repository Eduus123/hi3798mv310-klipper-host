#!/usr/bin/env bash
set -u

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KERNEL_VER="$(uname -r)"
[ "$EUID" -eq 0 ] && SUDO="" || SUDO="sudo"

get_debian_ver() {
  if [ -f /etc/os-release ]; then
    . /etc/os-release
    echo "${VERSION_ID%%.*}"
  else
    echo "0"
  fi
}

connect_wifi() {
  sleep 3
  local WLAN_IF
  WLAN_IF="$(ip -o link show | awk -F': ' '$2 ~ /^wl/ {print $2; exit}')"

  if [ -z "$WLAN_IF" ]; then
    echo "No se detecto interfaz Wi-Fi (wlan0). Revisa 'dmesg | grep -i rtw'."
    return 1
  fi

  $SUDO ip link set "$WLAN_IF" up 2>/dev/null || true
  read -rp "¿Deseas conectar '$WLAN_IF' a una red Wi-Fi ahora? (s/N): " conn
  [[ "$conn" =~ ^[sS]$ ]] || return 0

  if command -v nmcli >/dev/null 2>&1; then
    $SUDO nmcli radio wifi on 2>/dev/null || true
    echo "Escaneando redes disponibles..."
    $SUDO nmcli device wifi rescan 2>/dev/null || true
    sleep 3
    $SUDO nmcli device wifi list
    read -rp "Nombre de la red (SSID): " ssid
    read -rsp "Contrasena: " pass; echo ""
    $SUDO nmcli device wifi connect "$ssid" password "$pass"
    ip -4 -br addr show "$WLAN_IF"
    return $?
  fi

  if [ -x /sbin/wpa_supplicant ] || command -v wpa_supplicant >/dev/null 2>&1; then
    read -rp "Nombre de la red (SSID): " ssid
    read -rsp "Contrasena: " pass; echo ""
    $SUDO mkdir -p /etc/wpa_supplicant /etc/network/interfaces.d
    {
      echo "ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev"
      echo "update_config=1"
      wpa_passphrase "$ssid" "$pass" | grep -v '#psk='
    } | $SUDO tee /etc/wpa_supplicant/wpa_supplicant.conf >/dev/null
    $SUDO chmod 600 /etc/wpa_supplicant/wpa_supplicant.conf
    cat <<WIFIEOF | $SUDO tee "/etc/network/interfaces.d/$WLAN_IF" >/dev/null
allow-hotplug $WLAN_IF
iface $WLAN_IF inet dhcp
    wpa-conf /etc/wpa_supplicant/wpa_supplicant.conf
WIFIEOF
    $SUDO pkill wpa_supplicant 2>/dev/null || true
    $SUDO /sbin/wpa_supplicant -B -i "$WLAN_IF" -c /etc/wpa_supplicant/wpa_supplicant.conf
    $SUDO /sbin/dhclient "$WLAN_IF"
    ip -4 -br addr show "$WLAN_IF"
    return 0
  fi

  echo "Driver activo en '$WLAN_IF', pero no se encontro nmcli ni wpa_supplicant."
  echo "Conecta Ethernet temporalmente e instala: sudo apt-get install -y network-manager"
}

install_wifi() {
  echo "=== [1/4] Instalando driver Wi-Fi RTL8822CS (88x2cs.ko) ==="
  if [[ "$KERNEL_VER" != 4.4.176* ]]; then
    echo "ADVERTENCIA: Tu kernel es '$KERNEL_VER' y 88x2cs.ko es para '4.4.176'."
    read -rp "¿Intentar instalarlo de todos modos? (s/N): " resp
    [[ "$resp" =~ ^[sS]$ ]] || return 1
  fi

  if [ ! -f "$REPO_DIR/88x2cs.ko" ]; then
    echo "ERROR: No se encontro 88x2cs.ko en $REPO_DIR"
    return 1
  fi

  MOD_DIR="/lib/modules/$KERNEL_VER/kernel/drivers/net/wireless"
  $SUDO mkdir -p "$MOD_DIR"
  $SUDO cp "$REPO_DIR/88x2cs.ko" "$MOD_DIR/88x2cs.ko"
  $SUDO depmod -a

  grep -qxF "88x2cs" /etc/modules || echo "88x2cs" | $SUDO tee -a /etc/modules >/dev/null
  echo "options 88x2cs rtw_power_mgnt=0 rtw_ips_mode=0 rtw_drv_log_level=2" | $SUDO tee /etc/modprobe.d/88x2cs.conf >/dev/null

  $SUDO modprobe 88x2cs 2>/dev/null || $SUDO insmod "$MOD_DIR/88x2cs.ko" rtw_power_mgnt=0 rtw_ips_mode=0 rtw_drv_log_level=2
  connect_wifi
}

run_apt_upgrade_step() {
  local TARGET_CODENAME="$1"
  local MIRROR_URL="$2"
  echo ">>> Actualizando a Debian ($TARGET_CODENAME) desde $MIRROR_URL ..."
  echo "deb $MIRROR_URL $TARGET_CODENAME main contrib non-free" | $SUDO tee /etc/apt/sources.list >/dev/null

  export DEBIAN_FRONTEND=noninteractive
  export UCF_FORCE_CONFFOLD=1
  export NEEDRESTART_MODE=a

  $SUDO apt-get update -o Acquire::Check-Valid-Until=false || return 1
  $SUDO apt-get install -y --allow-unauthenticated debian-archive-keyring ca-certificates 2>/dev/null || true
  $SUDO apt-get upgrade -y --no-install-recommends -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" || return 1
  $SUDO apt-get dist-upgrade -y --no-install-recommends -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" || return 1
  $SUDO apt-get autoremove -y || true
  $SUDO apt-get clean
}

upgrade_debian_to_11() {
  echo "=== [2/4] Migracion Debian 9 -> 10 -> 11 (Bullseye) ==="
  local CUR_VER
  CUR_VER="$(get_debian_ver)"
  if [ "$CUR_VER" -ge 11 ] 2>/dev/null; then
    echo "El sistema ya esta en Debian $CUR_VER. No requiere migracion."
    return 0
  fi

  local FREE_MB
  FREE_MB="$(df -Pm / | awk 'NR==2 {print $4}')"
  if [ "${FREE_MB:-0}" -lt 1500 ]; then
    echo "ERROR: Espacio libre insuficiente (${FREE_MB} MB). Se requieren al menos 1500 MB."
    return 1
  fi

  echo "Se actualizara paso a paso hasta Debian 11 manteniendo el kernel $KERNEL_VER."
  echo "No desconectes la TV Box (tarda 15-30 min)."
  read -rp "¿Iniciar migracion ahora? (s/N): " confirm
  [[ "$confirm" =~ ^[sS]$ ]] || return 1

  [ ! -f /etc/apt/sources.list.orig ] && $SUDO cp /etc/apt/sources.list /etc/apt/sources.list.orig 2>/dev/null || true
  if [ -d /etc/apt/sources.list.d ] && [ -n "$(ls -A /etc/apt/sources.list.d 2>/dev/null)" ]; then
    $SUDO mkdir -p /etc/apt/sources.list.d.bak
    $SUDO mv /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d.bak/ 2>/dev/null || true
  fi

  cat <<'APTEOF' | $SUDO tee /etc/apt/apt.conf.d/99temp-migration >/dev/null
Acquire::Check-Valid-Until "false";
Acquire::AllowInsecureRepositories "true";
Acquire::AllowDowngradeToInsecureRepositories "true";
APTEOF

  if [ "$(get_debian_ver)" -lt 10 ]; then
    run_apt_upgrade_step "buster" "http://archive.debian.org/debian" || return 1
  fi

  if [ "$(get_debian_ver)" -lt 11 ]; then
    if ! run_apt_upgrade_step "bullseye" "http://deb.debian.org/debian"; then
      run_apt_upgrade_step "bullseye" "http://archive.debian.org/debian" || return 1
    fi
  fi

  $SUDO rm -f /etc/apt/apt.conf.d/99temp-migration
  if grep -q "archive.debian.org" /etc/apt/sources.list; then
    echo 'Acquire::Check-Valid-Until "false";' | $SUDO tee /etc/apt/apt.conf.d/99archive-valid >/dev/null
  fi
  echo "Migracion a Debian 11 completada. Reinicia con 'sudo reboot' antes de instalar KIAUH."
}

fix_usb() {
  echo "=== [3/4] Configurando puertos USB-Serial ==="
  dpkg -l 2>/dev/null | grep -q "^ii  brltty" && $SUDO apt-get remove -y brltty
  for mod in ch341 cp210x ftdi_sio cdc_acm; do
    if $SUDO modprobe "$mod" 2>/dev/null; then
      grep -qxF "$mod" /etc/modules || echo "$mod" | $SUDO tee -a /etc/modules >/dev/null
    fi
  done
  [ "$EUID" -ne 0 ] && $SUDO usermod -aG dialout,tty "$USER"
  echo "Puertos seriales detectados:"
  ls -l /dev/serial/by-id/ 2>/dev/null || ls -l /dev/ttyUSB* /dev/ttyACM* 2>/dev/null || echo "Ninguno conectado ahora."
}

install_kiauh() {
  echo "=== [4/4] Instalando KIAUH (Klipper / Moonraker / Mainsail o Fluidd) ==="
  if [ "$(get_debian_ver)" -lt 11 ] 2>/dev/null; then
    echo "ERROR: Aun estas en Debian $(get_debian_ver). Ejecuta primero el Paso 2."
    return 1
  fi
  if [ "$EUID" -eq 0 ]; then
    echo "Estas como root. KIAUH requiere un usuario normal."
    read -rp "¿Crear usuario 'klipper' con permisos sudo/USB? (s/N): " mkusr
    if [[ "$mkusr" =~ ^[sS]$ ]]; then
      id -u klipper >/dev/null 2>&1 || adduser klipper
      usermod -aG sudo,dialout,tty klipper
      echo "Listo. Entra con 'su - klipper' y ejecuta ./setup.sh (Paso 4)."
    fi
    return 0
  fi
  $SUDO apt-get update
  $SUDO apt-get install -y git curl whiptail usbutils udev python3-venv
  [ ! -d "$HOME/kiauh" ] && git clone https://github.com/dw-0/kiauh.git "$HOME/kiauh"
  "$HOME/kiauh/kiauh.sh"
}

while true; do
  if command -v whiptail >/dev/null 2>&1; then
    CHOICE=$(whiptail --title "Klipper Host - Hi3798MV310" --menu "Debian: $(get_debian_ver) | Kernel: $KERNEL_VER" 19 68 6 \
      "1" "Flujo completo (Wi-Fi + Debian 11 + USB)" \
      "2" "Paso 1: Instalar driver Wi-Fi (RTL8822CS) y conectar" \
      "3" "Paso 2: Migrar Debian 9 -> 10 -> 11 (Python 3.9+)" \
      "4" "Paso 3: Configurar USB-Serial (CH340/CP210x/FTDI/ACM)" \
      "5" "Paso 4: Instalar/abrir KIAUH (Klipper/Moonraker/Mainsail)" \
      "6" "Salir" 3>&1 1>&2 2>&3) || exit 0
  else
    echo "1) Flujo completo | 2) Wi-Fi | 3) Debian 9->11 | 4) USB | 5) KIAUH | 6) Salir"
    read -rp "Opcion: " CHOICE
  fi
  case "$CHOICE" in
    1) install_wifi; upgrade_debian_to_11; fix_usb; echo "Reinicia con 'sudo reboot' y corre el Paso 4 como usuario normal."; break ;;
    2) install_wifi ;;
    3) upgrade_debian_to_11 ;;
    4) fix_usb ;;
    5) install_kiauh ;;
    6) exit 0 ;;
  esac
done
