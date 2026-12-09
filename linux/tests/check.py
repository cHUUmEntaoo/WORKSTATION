#!/usr/bin/env python3
"""Comprueba modos seguros y barreras sin ejecutar una instalacion real."""
from pathlib import Path
import os
import shutil
import subprocess
import tempfile

module = Path(__file__).resolve().parents[1]
bash = shutil.which("bash")
if not bash:
    raise SystemExit("Se necesita Bash para comprobar los scripts.")


def run(args, *, env=None, expected=0):
    result = subprocess.run(
        args, cwd=module.parent, env=env, stdin=subprocess.DEVNULL,
        capture_output=True, text=True, timeout=70, check=False,
    )
    if result.returncode != expected:
        raise AssertionError(
            f"Codigo {result.returncode}, esperado {expected}: {args}\n"
            f"{result.stdout}\n{result.stderr}"
        )
    return result


for script in sorted((module / "scripts").glob("*.sh")):
    run([bash, "-n", str(script)])
print("OK: sintaxis Bash")

with tempfile.TemporaryDirectory(prefix="enterprise-os-check-") as temporary:
    work = Path(temporary)
    blockers = work / "bin"
    blockers.mkdir()
    marker = work / "unexpected-commands.txt"
    for name in ("sudo", "apt", "apt-get", "curl", "wget", "npm"):
        blocker = blockers / name
        blocker.write_text(
            '#!/usr/bin/env bash\n'
            'printf "%s\\n" "${0##*/}" >> "$WORKSTATION_TEST_LOG"\n'
            'exit 99\n', encoding="utf-8",
        )
        blocker.chmod(0o700)
    environment = dict(os.environ)
    environment["PATH"] = str(blockers) + os.pathsep + os.environ.get("PATH", "")
    environment["WORKSTATION_TEST_LOG"] = str(marker)

    installer = str(module / "scripts" / "install-base.sh")
    doctor = str(module / "scripts" / "doctor.sh")
    run([bash, installer], env=environment)
    run([bash, installer, "--plan"], env=environment)
    print("OK: modo predeterminado y --plan")

    for script in (installer, doctor):
        run([bash, script, "--help"], env=environment)
        run([bash, script, "--opcion-inexistente"], env=environment, expected=2)
        run([bash, script, "--help", "extra"], env=environment, expected=2)
    print("OK: ayuda y rechazo de argumentos no validos")

    # stdin no es TTY: nunca debe alcanzarse APT, incluso al probar desde Parrot.
    run([bash, installer, "--apply"], env=environment, expected=1)
    print("OK: --apply rechaza el contexto no interactivo antes de elevar")

    run([bash, doctor], env=environment)
    print("OK: diagnostico sin sudo, APT, descargas ni ejecucion de npm")

    # Un manifiesto manipulado no debe poder introducir opciones de APT.
    fixture = work / "fixture"
    (fixture / "scripts").mkdir(parents=True)
    (fixture / "packages").mkdir()
    shutil.copyfile(installer, fixture / "scripts" / "install-base.sh")
    (fixture / "packages" / "base.apt.txt").write_text(
        "git\n--allow-unauthenticated\n", encoding="utf-8"
    )
    run([bash, str(fixture / "scripts" / "install-base.sh"), "--plan"],
        env=environment, expected=1)
    print("OK: manifiesto rechaza opciones como nombres de paquetes")

    if marker.exists():
        raise AssertionError("Se invoco un comando prohibido: " + marker.read_text())
    print("OK: ningun comando bloqueado se invoco")

print("Comprobaciones completadas. Falta validar la instalacion en Parrot real.")
