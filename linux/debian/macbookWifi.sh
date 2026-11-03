#!/usr/bin/env bash
#
# install-wifi.sh
# Instala el controlador WiFi Broadcom BCM4360 del MacBook Air 6,2 (2013)
# en Debian 13 (trixie): paquete broadcom-sta-dkms -> módulo propietario 'wl'.
#
# Qué hace:
#   1. Habilita 'contrib non-free' en los repos (con backup de sources.list).
#   2. Instala linux-headers-amd64 + broadcom-sta-dkms (compila vía DKMS).
#   3. Bloquea los controladores libres que no soportan el chip
#      (b43, b43legacy, ssb, bcma, brcmsmac).
#   4. Hace que 'wl' se cargue en cada arranque.
#   5. Descarga los módulos en conflicto y carga 'wl'.
#
# Es idempotente: se puede volver a ejecutar sin romper nada.
#
# Uso:  sudo bash install-wifi.sh
#
set -Eeuo pipefail

# /usr/sbin es imprescindible: ahí viven modprobe, depmod y dkms.
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

SRC=/etc/apt/sources.list
BLACKLIST=/etc/modprobe.d/broadcom-sta.conf
MODULES_LOAD=/etc/modules-load.d/wl.conf
PCI_ID="14e4:43a0"

die() { echo "ERROR: $*" >&2; exit 1; }

[[ ${EUID} -eq 0 ]] || die "ejecuta con permisos de administrador:  sudo bash $0"

trap 'echo >&2; echo "Fallo en la línea $LINENO." >&2;
      echo "Si falló la compilación, revisa:" >&2;
      echo "  /var/lib/dkms/broadcom-sta/*/build/make.log" >&2;
      /usr/sbin/dkms status 2>/dev/null || true' ERR

# ---------------------------------------------------------------- 0. Hardware
if ! lspci -nn 2>/dev/null | grep -qi "$PCI_ID"; then
  die "no se encontró el chip Broadcom BCM4360 ($PCI_ID).
Este script solo sirve para ese adaptador (MacBook Air 6,2)."
fi

# ---------------------------------------------------------------- 1. Repos
echo "==> [1/6] Repositorios de Debian"
if grep -qE '^deb http.*[[:space:]]non-free([[:space:]]|$)' "$SRC"; then
  echo "    'non-free' ya está habilitado."
else
  cp -a "$SRC" "$SRC.bak.$(date +%Y%m%d-%H%M%S)"
  sed -i '/^deb http/ s/[[:space:]]*non-free-firmware[[:space:]]*$/ contrib non-free non-free-firmware/' "$SRC"
  echo "    Añadido 'contrib non-free' (backup: $SRC.bak.*)."
fi

# ---------------------------------------------------------------- 2. Índices
echo "==> [2/6] apt-get update"
apt-get update

# ---------------------------------------------------------------- 3. Paquetes
echo "==> [3/6] Instalando cabeceras del kernel y broadcom-sta-dkms"
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  linux-headers-amd64 broadcom-sta-dkms

# ---------------------------------------------------------------- 4. Config
echo "==> [4/6] Bloqueando controladores incompatibles"
cat > "$BLACKLIST" <<'EOF'
# BCM4360 (MacBook Air 6,2): solo funciona con el módulo propietario 'wl'.
blacklist b43
blacklist b43legacy
blacklist ssb
blacklist bcma
blacklist brcmsmac
EOF
echo wl > "$MODULES_LOAD"
echo "    'wl' se cargará en cada arranque ($MODULES_LOAD)."

# ---------------------------------------------------------------- 5. DKMS
echo "==> [5/6] Comprobando la compilación de DKMS"
if ! /usr/sbin/dkms status | grep -q 'broadcom-sta.*installed'; then
  die "DKMS no reporta el módulo como instalado.
Revisa: /var/lib/dkms/broadcom-sta/*/build/make.log"
fi
echo "    OK: $(/usr/sbin/dkms status | tr '\n' ' ')"

# ---------------------------------------------------------------- 6. Cargar
echo "==> [6/6] Liberando el chip y cargando 'wl'"
for m in b43 b43legacy brcmsmac ssb bcma; do
  /usr/sbin/modprobe -r "$m" 2>/dev/null || true
done
/usr/sbin/depmod -a
/usr/sbin/modprobe -v wl

# ---------------------------------------------------------------- Resultado
echo
echo "================ RESULTADO ================"
lsmod | grep -E '^wl[[:space:]]' || true

IFACE=$(ip -br link | awk '/^wl/{print $1; exit}')
if [[ -n "${IFACE:-}" ]]; then
  echo "Interfaz WiFi: $IFACE"
  ip -br link show "$IFACE"
  echo
  echo "Conéctate con:  nmtui   (o el icono de red del escritorio)"
else
  echo "No se detectó ninguna interfaz wl*. Reinicia el equipo y vuelve a comprobar."
fi
echo "=========================================="