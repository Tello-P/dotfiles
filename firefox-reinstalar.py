#!/usr/bin/env python3
"""Reinstala Firefox con un perfil limpio y conserva tus datos. No borra nada: el perfil antiguo queda en ~/firefox-copia-*."""
import configparser, json, os, shutil, sqlite3, subprocess, sys, tempfile, time
from pathlib import Path

H = Path.home()
BASE = H / ".mozilla/firefox"
DATOS = ["places.sqlite", "favicons.sqlite", "cookies.sqlite", "formhistory.sqlite", "permissions.sqlite"]
DATOS = [f + s for f in DATOS for s in ("", "-wal")] + [
    "key4.db", "key4.db-wal", "logins.json", "logins-backup.json", "logins.db", "logins.db-wal",
    "autofill-profiles.json", "sessionstore.jsonlz4"]

def marcadores(p):
    with tempfile.TemporaryDirectory() as t:
        for s in ("", "-wal"):
            f = p / ("places.sqlite" + s)
            if f.exists(): shutil.copy(f, t)
        try:
            db = sqlite3.connect(f"{t}/places.sqlite")
            n = db.execute("select count(*) from moz_bookmarks where type=1").fetchone()[0]
            db.close()
            return n
        except sqlite3.Error:
            return 0

def claves(p):
    try: return len(json.loads((p / "logins.json").read_text())["logins"])
    except (OSError, ValueError, KeyError): return 0

def main():
    if subprocess.run(["pgrep", "-x", "firefox"], stdout=subprocess.DEVNULL).returncode == 0:
        sys.exit("Cierra Firefox y vuelve a ejecutarme.")
    perfiles = [p for p in BASE.iterdir() if (p / "places.sqlite").exists()] if BASE.is_dir() else []
    if not perfiles:
        sys.exit(f"No encuentro perfiles en {BASE}. No he cambiado nada.")
    info = sorted(((marcadores(p), claves(p), (p / "places.sqlite").stat().st_mtime, p) for p in perfiles), reverse=True)
    print("Perfiles encontrados:")
    for i, (m, c, t, p) in enumerate(info, 1):
        print(f"  {i}) {p.name}: {m} marcadores, {c} contrasenas, usado {time.strftime('%d/%m %H:%M', time.localtime(t))}")
    r = input("Cual guardo? [Enter = 1]: ").strip() or "1"
    if not r.isdigit() or not 1 <= int(r) <= len(info):
        sys.exit("Numero no valido. No he cambiado nada.")
    viejo = info[int(r) - 1][3]

    subprocess.run(["sudo", "apt-get", "update"], check=True)
    subprocess.run(["sudo", "apt-get", "install", "--reinstall", "-y", "firefox"], check=True)

    nuevo = Path(tempfile.mkdtemp(prefix="firefox-nuevo-", dir=BASE.parent))
    limpio = nuevo / "limpio"
    limpio.mkdir(mode=0o700)
    for f in DATOS:
        if (viejo / f).is_file(): shutil.copy2(viejo / f, limpio / f)
    if (viejo / "bookmarkbackups").is_dir():
        shutil.copytree(viejo / "bookmarkbackups", limpio / "bookmarkbackups")

    ini = configparser.RawConfigParser(); ini.optionxform = str
    ini.read(BASE / "profiles.ini")
    ins = {s for s in ini.sections() if s.startswith("Install")} | {"Install4F96D1932A9F858E"}  # /usr/lib/firefox
    out = configparser.RawConfigParser(); out.optionxform = str
    out["General"] = {"StartWithLastProfile": "1", "Version": "2"}
    out["Profile0"] = {"Name": "limpio", "IsRelative": "1", "Path": "limpio", "Default": "1"}
    for s in ins: out[s] = {"Default": "limpio", "Locked": "1"}
    with open(nuevo / "profiles.ini", "w") as fh: out.write(fh, space_around_delimiters=False)

    copia = H / time.strftime("firefox-copia-%Y%m%d-%H%M%S")
    BASE.rename(copia)
    nuevo.rename(BASE)
    print(f"\nListo. Perfil antiguo completo en {copia}")
    try:
        ext = [a["defaultLocale"]["name"] for a in json.loads((copia / viejo.name / "extensions.json").read_text())["addons"]
               if a.get("type") == "extension" and a.get("location") == "app-profile"]
        if ext: print("Extensiones que tenias (hay que volver a instalarlas):\n  - " + "\n  - ".join(ext))
    except (OSError, ValueError, KeyError, TypeError): pass
    subprocess.Popen(["/usr/bin/firefox"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

main()
