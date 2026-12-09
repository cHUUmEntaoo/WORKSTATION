# Preparar una actualización de Parrot 7

Esta fase se realiza después de revisar el diagnóstico y antes de instalar la base de desarrollo.
Los comandos se ejecutan en la terminal del equipo Parrot, uno por uno.
Si aparece un error, una instalación parcial o una retención que no se entiende, revisar su causa antes de avanzar.

## 1. Comprobar paquetes e índices

### Estado de la base de datos de paquetes

```bash
sudo dpkg --audit
```

Busca paquetes parcialmente instalados e inconsistencias en sus datos de control.
Una salida vacía sin errores indica que no detectó estos problemas; no es una auditoría completa de seguridad.
Fuente: [manual de dpkg](https://manpages.debian.org/trixie/dpkg/dpkg.1.en.html).

### Paquetes retenidos

```bash
apt-mark showhold
```

Enumera paquetes marcados para conservar su versión.
Si aparecen nombres, se revisa por qué están retenidos; no se eliminan esas marcas automáticamente.
Fuente: [manual de apt-mark](https://manpages.debian.org/trixie/apt/apt-mark.8.en.html).

### Actualizar índices de repositorios

```bash
sudo apt-get -o APT::Update::Error-Mode=any update
```

Descarga la información de paquetes desde los repositorios configurados y escribe los índices locales.
La opción exige tratar cualquier error de actualización como fallo, incluidos los transitorios.
No instala ni actualiza los paquetes del sistema.
Si falla una firma, un repositorio o la conexión, resolver el problema concreto antes de continuar.

### Comprobar dependencias

```bash
sudo apt-get check
```

Comprueba dependencias rotas y puede actualizar la caché local; no realiza una reparación mediante instalación de paquetes.

### Simular la transacción

```bash
sudo apt-get --simulate dist-upgrade
```

Muestra las instalaciones, actualizaciones y eliminaciones previstas sin aplicar esa transacción.
Revisar el resumen y la lista de eliminaciones, especialmente si afectan escritorio, arranque, red o metapaquetes de Parrot.
La simulación depende de los índices y la configuración actuales; no ejecuta scripts de los paquetes ni garantiza el resultado de la actualización real.
Fuente para los tres pasos anteriores: [manual de apt-get](https://manpages.debian.org/trixie/apt/apt-get.8.en.html).

## 2. Preparar recuperación y la actualización real

Antes de cambiar paquetes del sistema:

- Comprobar que los documentos y proyectos importantes tienen una copia recuperable fuera del disco que se va a actualizar.
- Revisar el espacio de los sistemas de archivos de arranque si `/boot` o la partición EFI están separados.
- Identificar las configuraciones que se han modificado y la forma de recuperar el acceso al equipo.
- Mantener alimentación y conexión estables durante la actualización.

Parrot recomienda `sudo parrot-upgrade` para actualizar la distribución completa.
Ese comando corresponde a una fase posterior a la revisión anterior y produce cambios reales.
Fuente: [gestión oficial de software de Parrot](https://parrotsec.org/docs/configuration/parrot-software-management/).

No se debe asumir que `parrot-upgrade` pedirá confirmación o que entiende `--simulate`.
Una implementación publicada en el repositorio oficial ejecuta APT con aceptación automática y no procesa argumentos.
Es código histórico, no una comprobación del archivo instalado en cada equipo; se revisará la implementación local cuando corresponda.
La simulación de esta guía usa explícitamente `apt-get --simulate`.
Fuente: [implementación publicada de parrot-upgrade](https://github.com/ParrotSec/apt-parrot/blob/master/parrot-upgrade).

## 3. Formato de los repositorios

Las notas de Parrot 7.5 anuncian el paso de las fuentes oficiales a `parrot.sources`, en formato deb822.
Encontrar `parrot.list` en una instalación anterior no implica por sí mismo un error ni exige reemplazarlo manualmente.
La revisión se centra en que los repositorios correspondan al sistema y funcionen correctamente.
Fuente: [notas oficiales de Parrot 7.5](https://parrotsec.org/blog/2026-12-05-parrot-7.5-release-notes/).

## 4. Registro de resultados

En el repositorio se conserva este procedimiento y una descripción de los cambios de código.
Las salidas de diagnóstico, URLs de repositorios privados y datos de la máquina se revisan localmente y se mantienen fuera del repositorio público.
El éxito de las comprobaciones no significa que la actualización o la instalación base ya estén completadas.
Después de actualizar se volverán a revisar versión, arranque y funcionamiento, y se consultará el plan del instalador base.
