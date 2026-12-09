#!/usr/bin/env bash
# Diagnóstico local: lectura solamente. Bash 4+; sin sudo, red ni archivos de salida.
set -u
export LC_ALL=C

if (( BASH_VERSINFO[0] < 4 )); then
  printf 'Se necesita Bash 4 o posterior.\n' >&2
  exit 2
fi
if (( $# > 1 )); then printf 'No se aceptan argumentos adicionales.\n' >&2; exit 2; fi
case "${1:-}" in
  --help|-h)
    printf 'Uso: bash linux/scripts/doctor.sh\nDiagnóstico de lectura, sin sudo ni red. Revisa la salida antes de compartirla.\n'
    exit 0 ;;
  '') ;;
  *) printf 'Opción desconocida. Usa --help.\n' >&2; exit 2 ;;
esac

have() { command -v "$1" >/dev/null 2>&1; }
section() { printf '\n== %s ==\n' "$1"; }
bounded() {
  have timeout || return 125
  timeout --kill-after=1s 4s "$@" 2>/dev/null
}
present() {
  if have "$1"; then printf '%s: presente\n' "$1"; else printf '%s: no encontrado\n' "$1"; fi
}
version() {
  local tool="$1" result
  shift
  if ! have "$tool"; then printf '%s: no encontrado\n' "$tool"; return; fi
  if result=$(bounded "$tool" "$@"); then
    result=${result%%$'\n'*}
    printf '%s: %s\n' "$tool" "${result:0:160}"
  else
    printf '%s: presente; versión no consultable con límite de tiempo\n' "$tool"
  fi
}

printf 'ENTERPRISE OS — diagnóstico inicial Linux\n'
printf 'Solo lectura. Sin sudo, conexión de red ni archivos de salida.\n'
printf 'Revisa esta salida antes de compartirla. No certifica seguridad ni cifrado.\n'

section 'Sistema'
if [[ -r /etc/os-release ]]; then
  while IFS='=' read -r key value; do
    case "$key" in
      ID|ID_LIKE|VERSION|VERSION_ID)
        if [[ "$value" == \"*\" ]]; then value=${value#\"}; value=${value%\"}; fi
        if [[ "$value" == \'*\' ]]; then value=${value#\'}; value=${value%\'}; fi
        printf '%s: %s\n' "$key" "$value" ;;
    esac
  done < /etc/os-release
else
  printf 'Información de distribución: no disponible\n'
fi
kernel=''
if have uname; then
  kernel=$(uname -r 2>/dev/null) || kernel=''
  printf 'Kernel: %s\nArquitectura: %s\n' "${kernel:-no disponible}" "$(uname -m 2>/dev/null)"
fi
if have nproc; then printf 'CPU lógicas disponibles: %s\n' "$(nproc 2>/dev/null)"; fi

section 'Modalidad de ejecución'
if [[ "${kernel,,}" == *microsoft* ]]; then
  printf 'WSL: indicio en el kernel\n'
else
  printf 'WSL: sin indicio en el kernel\n'
fi
virt=''
if have systemd-detect-virt; then virt=$(bounded systemd-detect-virt 2>/dev/null) || virt=''; fi
if [[ -n "$virt" && "$virt" != none ]]; then
  printf 'Virtualización detectada: %s\n' "$virt"
elif [[ -e /.dockerenv || -e /run/.containerenv ]]; then
  printf 'Contenedor: marcador local presente\n'
else
  printf 'Virtualización: no detectada o no consultable; no prueba instalación física\n'
fi
live='no confirmado'
[[ -d /run/live/medium || -d /lib/live/mount/medium ]] && live='indicios presentes'
if [[ -r /proc/cmdline ]]; then
  IFS= read -r cmdline < /proc/cmdline || cmdline=''
  [[ " $cmdline " == *' boot=live '* ]] && live='indicios presentes'
fi
printf 'Sesión Live: %s\n' "$live"

section 'Memoria y disco'
mem_total=0 mem_available=0
if [[ -r /proc/meminfo ]]; then
  while read -r key value _; do
    case "$key:$value" in
      MemTotal:*|MemAvailable:*)
        [[ "$value" =~ ^[0-9]+$ ]] || continue
        [[ "$key" == MemTotal: ]] && mem_total=$value
        [[ "$key" == MemAvailable: ]] && mem_available=$value ;;
    esac
  done < /proc/meminfo
  printf 'RAM total: %s MiB; disponible: %s MiB\n' "$((mem_total / 1024))" "$((mem_available / 1024))"
fi
if have df; then
  disk=$(bounded df -h --output=size,avail /) || disk=''
  if [[ -n "$disk" ]]; then
    disk=${disk#*$'\n'}
    printf 'Sistema de archivos de / (tamaño, disponible): %s\n' "$disk"
  else printf 'Espacio de disco: no consultable\n'; fi
fi

section 'Sesión gráfica'
case "${XDG_SESSION_TYPE:-}" in
  x11|wayland|tty) printf 'Tipo: %s\n' "$XDG_SESSION_TYPE" ;;
  *) printf 'Tipo: no informado o no reconocido\n' ;;
esac
desktop=${XDG_CURRENT_DESKTOP:-}
case "${desktop,,}" in
  *kde*|*plasma*) desktop='KDE Plasma' ;; *gnome*) desktop='GNOME' ;;
  *xfce*) desktop='XFCE' ;; *mate*) desktop='MATE' ;; *cinnamon*) desktop='Cinnamon' ;;
  *lxqt*) desktop='LXQt' ;; *lxde*) desktop='LXDE' ;; *hyprland*) desktop='Hyprland' ;;
  *sway*) desktop='Sway' ;; *i3*) desktop='i3' ;; *) desktop='no informado o no reconocido' ;;
esac
printf 'Escritorio: %s\n' "$desktop"

section 'Herramientas presentes'
version git --version
version python3 -I -S --version
NODE_OPTIONS='' version node --version
if have npm; then
  # npm puede cargar configuración y escribir registros: no se ejecuta.
  npm_version=''
  if [[ "$(command -v npm)" == /usr/bin/npm ]] && have dpkg-query; then
    # dpkg-query requires a literal format expression.
    # shellcheck disable=SC2016
    npm_version=$(bounded dpkg-query -W '-f=${Version}' npm) || npm_version=''
  fi
  printf 'npm: presente; paquete del sistema: %s (npm no ejecutado)\n' "${npm_version:-versión no consultada}"
else printf 'npm: no encontrado\n'; fi
version docker --version
version podman --version
version psql --version

section 'Privilegios y protecciones'
if (( EUID == 0 )); then printf 'Cuenta actual: root\n'; else printf 'Cuenta actual: sin privilegios root\n'; fi
groups=''
if have id; then groups=$(id -Gn 2>/dev/null) || groups=''; fi
case " $groups " in
  *' sudo '*|*' wheel '*) printf 'Grupo sudo/wheel: presente; permisos efectivos no comprobados\n' ;;
  *) printf 'Grupo sudo/wheel: no detectado; permisos efectivos no comprobados\n' ;;
esac
case " $groups " in *' docker '*) printf 'Grupo docker: presente\n' ;; *) printf 'Grupo docker: no detectado\n' ;; esac
if [[ -r /sys/module/apparmor/parameters/enabled ]]; then
  IFS= read -r apparmor < /sys/module/apparmor/parameters/enabled || apparmor=''
  case "$apparmor" in Y) printf 'AppArmor en kernel: habilitado\n' ;; N) printf 'AppArmor en kernel: deshabilitado\n' ;; *) printf 'AppArmor en kernel: estado no reconocido\n' ;; esac
else printf 'AppArmor en kernel: no consultable\n'; fi
service=''
if have systemctl; then service=$(bounded systemctl is-active apparmor.service) || :; fi
case "$service" in
  active|inactive|failed|activating|deactivating) printf 'Servicio AppArmor: %s; perfiles no auditados\n' "$service" ;;
  *) printf 'Servicio AppArmor: no consultable\n' ;;
esac
for firewall in nft ufw firewall-cmd iptables; do present "$firewall"; done
printf 'Firewall: presencia de herramientas no demuestra reglas activas.\n'

section 'Inventario APT sin contenido'
shopt -s nullglob
apt_count=0
for apt_file in /etc/apt/sources.list /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
  [[ -f "$apt_file" ]] && ((apt_count += 1))
done
printf 'Archivos de fuentes APT encontrados: %s\n' "$apt_count"
for parrot_file in parrot.list parrot.sources; do
  if [[ -f "/etc/apt/sources.list.d/$parrot_file" ]]; then
    printf '%s: presente\n' "$parrot_file"
  else printf '%s: no encontrado\n' "$parrot_file"; fi
done
printf '\nDiagnóstico terminado. Instalación, cifrado, copias y reglas de red requieren revisión posterior.\n'
