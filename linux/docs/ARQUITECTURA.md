# Arquitectura del entorno Linux

## 1. Objetivo y estado

Construir un entorno de ingeniería cuyo sistema principal sea Parrot OS: desarrollo web, arquitectura de software, bases de datos, ciencia y laboratorios de seguridad.
El módulo `linux/` documenta esa transición dentro de WORKSTATION y concentra los nuevos pasos para Linux.
Los proyectos de producto mantendrán sus propios repositorios, dependencias y documentación.

**Estado inicial:** diagnóstico y preparación de una instalación base por etapas.
No se ha ejecutado una instalación ni una prueba integral sobre el equipo Parrot del usuario.
La disponibilidad de un comando en otra máquina no demuestra que este entorno esté configurado.

## 2. Qué significa reproducible

Versionaremos la receta: scripts legibles, listas de paquetes, decisiones, comprobaciones y requisitos de cada proyecto.
Cada proyecto conservará sus archivos de bloqueo de dependencias y la versión de sus runtimes cuando se elijan y validen.
Las imágenes de contenedores podrán fijarse por versión y, cuando proceda, por digest.

Esto permite reconstruir un entorno funcional equivalente con entradas conocidas.
No promete clonar un sistema operativo idéntico bit a bit: hardware, kernel, repositorios y actualizaciones pueden variar.
Una lista de paquetes sin versiones ni un archivo de bloqueo equivale a una receta de instalación, no a una garantía de resultados idénticos.
Los respaldos de datos y una imagen del disco, si se necesitan, son entregables independientes del repositorio.

## 3. Soporte por distribución

| Entorno | Objetivo inicial | Condición para ampliar soporte |
| --- | --- | --- |
| Parrot OS 7 | Objetivo de la instalación base; comprobar versión y paquetes antes de aplicar. | Validación en el equipo y prueba posterior en una VM limpia. |
| Parrot OS 6 u otra versión | Diagnóstico y plan informativo. | Revisar la migración mayor como una fase propia antes de habilitar la instalación. |
| Otras distribuciones Linux | Diagnóstico y diseño del plan; no aplicar la receta Parrot. | Adaptador específico y prueba documentada para distribución, versión y arquitectura. |
| VM o sesión Live | Identificar el contexto y los recursos disponibles. | Confirmar persistencia, conectividad y propósito antes de instalar. |

La presencia de APT no basta para declarar compatibles dos distribuciones.
La lógica compartida describirá capacidades; los adaptadores resolverán nombres de paquetes, repositorios y servicios.
No se documentará soporte completo de Debian, Ubuntu, Fedora o Arch hasta disponer de ese adaptador y sus resultados.

## 4. Fases y criterios de avance

| Fase | Trabajo | Resultado que permite avanzar |
| --- | --- | --- |
| 0. Diagnóstico | Identificar sistema, arquitectura, recursos, tipo de sesión y herramientas presentes. | Conocer el equipo real y resolver ausencias o restricciones. |
| 1. Respaldo y actualización | Preparar recuperación y revisar la actualización oficial de Parrot. | Respaldo utilizable y estado de paquetes sin errores pendientes. |
| 2. Base | Revisar el plan e instalar las herramientas generales necesarias. | Comandos base disponibles y resultado de instalación comprobado. |
| 3. GitHub | Configurar identidad, autenticación y flujo de cambios pequeños. | Autenticación probada y primer cambio revisado en el repositorio previsto. |
| 4. Runtimes y datos | Preparar web, Python y bases de datos por proyecto. | Aplicación mínima ejecutándose con dependencias declaradas. |
| 5. Contenedores | Elegir motor y modo de privilegios; revisar redes y almacenamiento. | Servicio de prueba accesible solo donde se pretende y datos recuperables. |
| 6. Laboratorios | Preparar virtualización y redes aisladas cuando se necesiten. | VM de prueba y límites de acceso comprobados. |
| 7. Apariencia | Ajustar escritorio, terminal y editor mediante cambios pequeños. | Configuración útil, documentada y reversible. |

Cada fase registra qué se cambió, por qué, cómo se comprobó y cómo recuperarse.
La actualización del sistema se trata separadamente de la instalación de herramientas.
Parrot recomienda `parrot-upgrade` para actualizar la distribución completa; no se ejecuta como efecto secundario del diagnóstico.
Fuente: [gestión oficial de software](https://www.parrotsec.org/docs/configuration/parrot-software-management/).

## 5. Perfiles de trabajo

| Perfil | Alcance previsto | Estado inicial |
| --- | --- | --- |
| `base` | Control de versiones, certificados, utilidades de terminal y preparación de desarrollo. | Primera receta a revisar y validar en Parrot. |
| `web` | Runtime de JavaScript, gestor de dependencias, editor y herramientas del proyecto. | Pendiente de escoger versiones compatibles con los proyectos. |
| `datos` | Python, clientes de bases de datos, migraciones y procedimiento de respaldo. | Pendiente de definir necesidades y conectividad. |
| `ciencia` | Entornos Python para cálculo, cuadernos y bibliotecas científicas. | Opcional; se incorpora cuando exista un trabajo concreto. |
| `lab` | Virtualización y herramientas de seguridad para entornos propios o autorizados. | Opcional; requiere diseño de aislamiento y recursos. |

Los perfiles son un plan modular, no una afirmación de que todas esas herramientas ya estén instaladas.
Ningún perfil debe instalar toda una colección de herramientas solo por estar disponible.
La selección de versiones se hará con documentación vigente y requisitos del proyecto; aquí no se fijan versiones supuestas.

Para Python se crearán entornos virtuales por proyecto; sus paquetes no se instalarán con `sudo pip` sobre el Python del sistema.
La documentación de Python explica que un entorno virtual aísla sus dependencias y debe recrearse, no copiarse entre máquinas ni subirse a Git.
Fuente: [entornos virtuales de Python](https://docs.python.org/3/library/venv.html).

## 6. Repositorios y cambios del sistema

Se conservarán las fuentes oficiales de la instalación y se inspeccionarán antes de introducir proveedores adicionales.
La guía general de Parrot desaconseja añadir o modificar repositorios sin necesidad.
Fuente: [gestión de repositorios](https://parrotsec.org/docs/configuration/parrot-software-management/).

Las notas de Parrot 7.5, publicadas el 5 de diciembre de 2026, anuncian el paso a `parrot.sources` con formato deb822.
La guía general todavía muestra `parrot.list`; el diagnóstico debe reconocer tanto `*.sources` como `*.list`.
Esta diferencia documental no justifica reemplazar archivos automáticamente ni mezclar ramas.
Fuente: [notas oficiales de Parrot 7.5](https://parrotsec.org/blog/2026-12-05-parrot-7.5-release-notes/).

La receta base no administrará particiones, GRUB, reglas de red, claves privadas ni parámetros del kernel.
Los cambios de ese tipo requieren una fase específica con configuración actual, objetivo y recuperación definidos.

## 7. Seguridad del equipo y los servicios

- **Mínimo privilegio:** trabajar con usuario normal y elevar únicamente operaciones concretas de administración.
- **SSH:** conservar la clave privada local, protegerla con contraseña y registrar solo la clave pública en GitHub.
- **AppArmor:** comprobar módulo y perfiles; investigar bloqueos concretos antes de modificar políticas.
- **Cifrado:** verificar el estado actual y planificarlo con respaldo si hace falta una instalación o migración.
- **Bloqueo de sesión:** ajustar el bloqueo automático y el acceso físico según el uso del equipo.
- **Servicios:** habilitar únicamente los necesarios y revisar en qué interfaces escuchan.
- **Contenedores:** decidir privilegios, puertos, volúmenes y redes antes de ejecutar servicios de proyectos.

GitHub documenta la comprobación de claves existentes, su incorporación y la prueba de conexión SSH.
Fuente: [conexión a GitHub mediante SSH](https://docs.github.com/en/authentication/connecting-to-github-with-ssh).

Parrot indica que AppArmor debería estar habilitado y recomienda evitar su desactivación global.
El indicador del módulo no sustituye una revisión de los perfiles que están en modo de aplicación efectiva.
Fuente: [AppArmor en Parrot](https://parrotsec.org/docs/configuration/apparmor/).

El instalador de Parrot ofrece cifrado mediante contraseña; su elección se integra en la planificación del disco.
Para una instalación nueva también se verifica la firma de la lista de hashes y el hash de la ISO.
Fuentes: [instalación](https://docs.parrotsec.org/docs/installation/installation-parrot/) y [verificación de imágenes](https://docs.parrotsec.org/docs/configuration/hash-and-key-verification/).

Las reglas de firewall se revisarán en su conjunto antes y después de añadir contenedores.
Docker modifica reglas para redes bridge y documenta interacciones con gestores de firewall; activar UFW no demuestra por sí solo que los puertos publicados estén protegidos.
La prueba debe comprobar acceso permitido y denegado desde los puntos de red relevantes.
Fuente: [Docker y filtrado de paquetes](https://docs.docker.com/engine/network/packet-filtering-firewalls/).

## 8. Qué se publica y qué se respalda

En GitHub se guardan código, recetas, documentación técnica y ejemplos con valores ficticios.
No se publican datos personales, credenciales, claves privadas, archivos `.env` reales, volcados de bases de datos ni informes de diagnóstico del equipo.
Las exclusiones de Git complementan la revisión del contenido que se prepara para cada commit.
Antes de subir un cambio se comprueban los archivos seleccionados y su diff; una exclusión no elimina contenido ya incorporado al historial.

Si se filtra una credencial, se revoca o rota antes de resolver su presencia en el repositorio.
Fuente: [gestión de datos sensibles publicados en GitHub](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository).

GitHub no sustituye el respaldo de bases de datos, archivos de clientes, claves y configuración privada.
Se prepararán copias independientes con acceso restringido y se comprobará una restauración antes de considerarlas recuperables.
Los volúmenes de contenedores y los archivos que quedan fuera de Git tendrán su propio procedimiento de respaldo.

## 9. Laboratorios y comprobaciones

Parrot dispone de documentación para QEMU/KVM, virt-manager y GNOME Boxes.
La elección se hará después de conocer RAM, almacenamiento, arquitectura y disponibilidad de virtualización.
Fuente: [virtualización QEMU/KVM](https://parrotsec.org/docs/virtualization/qemu-kvm-configuration/).

Una comprobación de sintaxis de Bash solo valida sintaxis; una simulación APT solo anticipa una transacción con el estado disponible.
La validación real requerirá una ejecución controlada en Parrot y comprobaciones del resultado.
Las pruebas de una distribución no se extenderán como garantía a otra sin ejecutarlas allí.

## 10. Siguiente paso

Ejecutar el diagnóstico local indicado en el README de este módulo, con el usuario normal.
Para la instalación actual el usuario confirmó Parrot directamente en su computadora; falta conocer su versión y configuración.
Al reutilizar la receta en otra máquina, identificar si se trata de instalación directa, VM o sesión Live.
Revisar los resultados antes de compartirlos y mantenerlos fuera del repositorio.
Con esa información se ajustan el respaldo, la actualización y el plan de instalación base al equipo real.
