# Enterprise OS — entorno de ingeniería en Linux

**Versión inicial 0.1 · 9 de diciembre de 2026**

Parrot OS será el sistema principal para desarrollo, arquitectura, bases de datos, ciencia y laboratorios de seguridad.
Este directorio contiene la receta del entorno dentro de WORKSTATION.
El primer objetivo es conocer el equipo y preparar una base verificable.

**Estado:** primer diagnóstico completado en una instalación nativa de Parrot 7.
La actualización del sistema y la aplicación del instalador base siguen pendientes de validación.
Las comprobaciones automatizadas del código se ejecutaron en un entorno Linux separado; la salida privada del diagnóstico no se publica.

## Primer paso: diagnóstico

Desde la raíz del repositorio:

```bash
bash linux/scripts/doctor.sh
```

El diagnóstico usa herramientas locales de lectura. Informa distribución, kernel, arquitectura, CPU, RAM, espacio disponible en `/`, escritorio, herramientas presentes e indicadores de seguridad.
No solicita `sudo`, instala paquetes ni envía el resultado por Internet.
No muestra claves, contraseñas, direcciones IP, hostname, números de serie ni contenido de las fuentes APT.
No ejecuta npm; si procede, consulta su versión de paquete del sistema.
Revisa el texto antes de compartirlo en la conversación y mantenlo fuera de GitHub.

El indicador de AppArmor no certifica que todos sus perfiles estén en modo efectivo.
La presencia de UFW o nftables tampoco acredita reglas de firewall activas.
El cifrado, los respaldos y la exposición real de servicios se revisarán en pasos posteriores.

## Segundo paso: preparar la actualización del sistema

Sigue la [comprobación de paquetes, repositorios y dependencias](docs/PREPARAR-ACTUALIZACION.md).
Esta fase permite revisar APT y simular su transacción antes de actualizar el sistema.

## Tercer paso: ver el plan de la base

```bash
bash linux/scripts/install-base.sh --plan
```

También se usa este modo si se omite la opción. Muestra el estado de los paquetes y los comandos propuestos sin usar la red, elevar privilegios ni escribir archivos.
Si no existe `dpkg-query`, el inventario se marca como no verificable.

| Grupo | Paquetes del manifiesto | Utilidad |
| --- | --- | --- |
| Código y acceso | `git`, `openssh-client` | Versionado y cliente SSH. |
| Descargas y verificación | `ca-certificates`, `curl`, `gnupg` | Certificados, transferencias y firmas. |
| Compilación | `build-essential`, `pkg-config` | Compiladores y dependencias nativas. |
| Python | `python3`, `python3-venv` | Python del sistema y entornos por proyecto. |
| Terminal y revisión | `ripgrep`, `jq`, `shellcheck` | Búsquedas, JSON y análisis de Bash. |

La lista es deliberadamente pequeña. Node, el editor, contenedores, PostgreSQL y herramientas científicas se incorporarán según los proyectos y recursos del equipo.

## Instalación de la base: después de revisar el diagnóstico

1. Comprobar versión de Parrot, repositorios actuales y espacio disponible.
2. Preparar y comprobar el respaldo de lo que no se puede perder.
3. Revisar la actualización oficial de la distribución. Parrot recomienda `sudo parrot-upgrade`; cualquier migración mayor se planifica aparte.
4. Revisar el plan y aplicar el módulo desde una terminal normal:

```bash
bash linux/scripts/install-base.sh --apply
```

La aplicación está habilitada únicamente si `/etc/os-release` identifica **Parrot 7**.
Exige usuario normal, terminal interactiva, `sudo`, `apt-get` y `dpkg-query`.
Actualiza índices APT, simula la transacción y solicita la instalación de paquetes ausentes con el modo interactivo de APT.
Usa `--no-remove` para rechazar transacciones que eliminen paquetes y no activa aceptación automática con `-y`.
APT puede instalar o actualizar dependencias; hay que revisar su resumen antes de aceptarlo.
Al terminar verifica que todos los paquetes del manifiesto figuren instalados.

La receta base mantiene la configuración actual de repositorios, servicios, escritorio, firewall, AppArmor, SSH y discos.
Los cambios en esas áreas se abordarán en módulos con una finalidad concreta.
La [documentación oficial de Parrot](https://parrotsec.org/docs/configuration/parrot-software-management/) explica las actualizaciones y la gestión de paquetes.

### Repetición y recuperación

Si todos los paquetes ya existen, la receta termina sin ejecutar APT.
Si falta alguno, instala los ausentes; no es un mecanismo para actualizar todo el sistema.
Un fallo de APT detiene el script. Guarda el error localmente y revisa su causa antes de continuar.

Una transacción de paquetes no se revierte borrando esta carpeta.
Revisa `/var/log/apt/history.log` localmente y utiliza el respaldo o una reversión de paquetes planificada para el caso concreto.
No se automatizan purgas, `autoremove` ni eliminación de datos como mecanismo de recuperación.

## Seguridad y GitHub

WORKSTATION es un repositorio público. Versiona recetas, código y ejemplos con valores ficticios.
Los proyectos de clientes mantendrán sus propios repositorios y su visibilidad adecuada.
Los diagnósticos, volcados de bases de datos, `.env`, claves privadas, sesiones y respaldos permanecen fuera de Git.
El archivo `.gitignore` reduce errores; cada commit requiere revisar su contenido.
Una regla de exclusión no elimina archivos ya registrados: véase [GitHub: ignorar archivos](https://docs.github.com/en/get-started/git-basics/ignoring-files).

La conexión de GitHub en ChatGPT no configura las credenciales de Git en Parrot.
La fase de autenticación local comprobará identidad y claves existentes; usará una clave SSH protegida o un flujo HTTPS oficial.
Solo una clave pública puede compartirse con GitHub; las credenciales privadas no se pegan en chats ni en el repositorio.

Para contenedores se evaluará el modo rootless: el grupo `docker` concede privilegios equivalentes a root.
Los servicios de desarrollo se publicarán en interfaces explícitas y las bases de datos tendrán acceso limitado al proyecto.
Fuentes: [privilegios de Docker](https://docs.docker.com/engine/install/linux-postinstall/), [rootless](https://docs.docker.com/engine/security/rootless/) y [publicación de puertos](https://docs.docker.com/engine/network/port-publishing/).

## Comprobación del código

```bash
python3 linux/tests/check.py
```

Las pruebas verifican sintaxis, modos informativos y barreras anteriores a una instalación mediante comandos sustitutos que bloquean APT y `sudo`.
No ejecutan una instalación real ni acreditan compatibilidad con hardware o red.
Si ShellCheck está disponible, puede revisarse también:

```bash
shellcheck linux/scripts/*.sh
```

## Portabilidad y siguientes fases

El diagnóstico está pensado para Linux con Bash 4 o posterior. La base requiere Parrot 7 para aplicar cambios.
Otros sistemas pueden consultar el plan, pero necesitan un adaptador probado para instalar.
El manifiesto APT declara nombres de paquetes; sus versiones dependen de los repositorios y no constituye un lockfile.
La reproducibilidad de cada aplicación se reforzará con versiones, lockfiles y contenedores cuando corresponda.

Consulta la [arquitectura y la secuencia de trabajo](docs/ARQUITECTURA.md) para los perfiles `web`, `datos`, `ciencia`, virtualización y personalización.
Después del diagnóstico, el próximo cambio se decidirá con el estado real del equipo.
