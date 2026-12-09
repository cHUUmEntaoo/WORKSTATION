#!/usr/bin/env bash
# Enterprise OS: base minima de desarrollo. El modo predeterminado solo informa.
set -euo pipefail

usage() {
    cat <<'USAGE'
Uso: bash linux/scripts/install-base.sh [--plan | --apply | --help]

  --plan   Muestra paquetes ausentes y comandos propuestos; no hace cambios.
           Es el modo predeterminado. No usa sudo, red ni escribe archivos.
  --apply  Instala los paquetes ausentes en Parrot 7 mediante APT.
           Ejecutar como usuario normal. APT pide confirmacion si es necesaria.
  --help   Muestra esta ayuda.

Antes de --apply: revisar el diagnostico, los repositorios y el respaldo;
actualizar Parrot por separado con su procedimiento oficial.
USAGE
}

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

workstation_mode=--plan
if (( $# > 1 )); then usage >&2; exit 2; fi
if (( $# == 1 )); then workstation_mode=$1; fi
case "$workstation_mode" in
    --plan|--apply) ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

# Se leen valores como texto: no se ejecuta os-release ni el manifiesto.
os_value() {
    local workstation_key=$1
    [[ -r /etc/os-release ]] || return 0
    awk -F= -v key="$workstation_key" '
        $1 == key {
            value = substr($0, index($0, "=") + 1)
            gsub(/^"|"$/, "", value)
            gsub(/^\047|\047$/, "", value)
            print value
            exit
        }
    ' /etc/os-release
}

workstation_os=$(os_value ID)
workstation_version=$(os_value VERSION_ID)
workstation_supported=false
if [[ "$workstation_os" == parrot && "$workstation_version" =~ ^7([.]|$) ]]; then
    workstation_supported=true
fi
printf 'Enterprise OS / Linux - base v0.1\n'
printf 'Sistema detectado: %s %s\n' "${workstation_os:-desconocido}" "${workstation_version:-sin-version}"
printf 'Modo: %s\n' "$workstation_mode"

if [[ "$workstation_mode" == --apply ]]; then
    [[ "$workstation_supported" == true ]] || fail 'La aplicacion esta limitada a Parrot 7. En otros sistemas usa solo --plan o doctor.sh.'
    (( EUID != 0 )) || fail 'Ejecuta el script como usuario normal, sin sudo delante de bash.'
    [[ -t 0 && -t 1 ]] || fail 'La instalacion requiere una terminal interactiva para revisar APT.'
    for workstation_command in sudo apt-get dpkg-query; do
        command -v "$workstation_command" >/dev/null 2>&1 || fail "Falta una herramienta requerida: $workstation_command"
    done
fi

workstation_script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
workstation_package_file="$workstation_script_dir/../packages/base.apt.txt"
[[ -r "$workstation_package_file" ]] || fail 'No se encuentra packages/base.apt.txt junto al script. Descarga el modulo completo.'

workstation_packages=()
while IFS= read -r workstation_package || [[ -n "$workstation_package" ]]; do
    [[ -z "$workstation_package" || "$workstation_package" == \#* ]] && continue
    [[ "$workstation_package" =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || fail 'Nombre de paquete no valido en el manifiesto.'
    workstation_packages+=("$workstation_package")
done < "$workstation_package_file"
(( ${#workstation_packages[@]} > 0 )) || fail 'El manifiesto esta vacio.'

workstation_missing=()
workstation_inventory_available=false
if command -v dpkg-query >/dev/null 2>&1; then workstation_inventory_available=true; fi
printf '\nEstado de los paquetes:\n'
for workstation_package in "${workstation_packages[@]}"; do
    workstation_status=desconocido
    if [[ "$workstation_inventory_available" == true ]]; then
        workstation_status=$(dpkg-query -W -f='${db:Status-Status}' "$workstation_package" 2>/dev/null || true)
    fi
    if [[ "$workstation_status" == installed ]]; then
        printf '  presente  %s\n' "$workstation_package"
    else
        if [[ "$workstation_inventory_available" == true ]]; then
            printf '  pendiente %s\n' "$workstation_package"
        else
            printf '  no verificable %s (dpkg-query no disponible)\n' "$workstation_package"
        fi
        workstation_missing+=("$workstation_package")
    fi
done

if [[ "$workstation_supported" != true ]]; then
    printf '\nSolo vista informativa: este sistema no tiene adaptador de instalacion habilitado.\n'
fi

if (( ${#workstation_missing[@]} == 0 )); then
    printf '\nTodos los paquetes de la base ya estan instalados. No se requiere instalar nada.\n'
    printf 'La actualizacion del sistema y la configuracion de proyectos se realizan por separado.\n'
    exit 0
fi

printf '\nOperacion propuesta en Parrot 7 (paquetes de los repositorios ya configurados):\n'
printf '  sudo apt-get -o APT::Update::Error-Mode=any update\n'
printf '  sudo apt-get --simulate --no-remove --no-install-recommends install'
printf ' %q' "${workstation_missing[@]}"
printf '\n  sudo apt-get --no-remove --no-install-recommends install'
printf ' %q' "${workstation_missing[@]}"
printf '\n\nAPT puede instalar o actualizar dependencias: revisa su resumen.\n'

if [[ "$workstation_mode" == --plan ]]; then
    printf 'Vista previa terminada. No se ejecuto APT ni se solicito elevacion.\n'
    exit 0
fi

printf '\nActualizando indices APT; cualquier error detiene la instalacion.\n'
sudo apt-get -o APT::Update::Error-Mode=any update
printf '\nComprobando la resolucion de dependencias sin instalar.\n'
sudo apt-get --simulate --no-remove --no-install-recommends install "${workstation_missing[@]}"
printf '\nInstalacion interactiva. Puedes rechazar el resumen de APT.\n'
sudo apt-get --no-remove --no-install-recommends install "${workstation_missing[@]}"

for workstation_package in "${workstation_packages[@]}"; do
    workstation_status=$(dpkg-query -W -f='${db:Status-Status}' "$workstation_package" 2>/dev/null || true)
    [[ "$workstation_status" == installed ]] || fail "APT termino pero el paquete no figura instalado: $workstation_package"
done
printf '\nBase instalada y comprobada con dpkg. Siguiente fase: GitHub y entornos por proyecto.\n'
