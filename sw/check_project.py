#!/usr/bin/env python3
"""Verifica que la carpeta del proyecto tiene los archivos correctos y actuales.
  python3 sw/check_project.py            compara contra docs/manifest.json (huellas, ignorando CRLF/LF)
  python3 sw/check_project.py --clean    ademas, borra los archivos OBSOLETOS (pide confirmacion)
  python3 sw/check_project.py --update   regenera el manifiesto desde el estado actual
Tambien revisa el proyecto de Gowin (.gprj) si lo encuentra: archivos que faltan o que sobran."""
import hashlib, json, os, re, sys, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(ROOT, "docs", "manifest.json")

# Archivos de versiones anteriores que ya no se usan
OBSOLETE = ["rtl/imem.sv", "rtl/imem_rom.sv", "sw/hex2rom.py", "sw/hex2bram.py", "sw/ref_iss.py", "alu_1.sv", "rtl/alu_1.sv",
            "docs/alt/imem_hw_lanes.sv"]
# Generados por make: no se comparan (su contenido depende de lo ultimo que compilaste)
GENERATED = [r"^sw/.*\.hex$", r"^sw/c/.*\.(hex|elf|o)$", r"^rtl/boot_rom\.sv$", r"/__pycache__/", r"\.pyc$"]
KEEP_HEX = {"sw/riscvtest.hex", "sw/boot_a_data.hex"}        # estos .hex son fuentes, no generados
IGNORE_DIRS = ("gowin/", ".git/", "docs/.gitkeep")
GOWIN_EXCLUDE = {"imem_sync.sv"}                              # solo simulacion

def norm_hash(path):
    return hashlib.sha256(open(path, "rb").read().replace(b"\r\n", b"\n")).hexdigest()

def is_generated(rel):
    return rel not in KEEP_HEX and any(re.search(p, rel) for p in GENERATED)

def tracked_files():
    out = []
    for dp, dn, fn in os.walk(ROOT):
        dn[:] = [d for d in dn if d not in (".git", "__pycache__")]
        for f in fn:
            rel = os.path.relpath(os.path.join(dp, f), ROOT).replace(os.sep, "/")
            if rel.startswith(IGNORE_DIRS) or rel.endswith(".gitkeep") or rel == "docs/manifest.json": continue
            out.append(rel)
    return sorted(out)

def gowin_expected():
    # la lista sale del MANIFIESTO (no de lo que haya en disco, que puede incluir restos obsoletos)
    names = json.load(open(MANIFEST)).keys() if os.path.exists(MANIFEST) else \
            [os.path.relpath(p, ROOT).replace(os.sep, "/") for p in glob.glob(f"{ROOT}/rtl/*.sv")]
    rtl = sorted(os.path.basename(p) for p in names if re.match(r"^rtl/[^/]+\.sv$", p))
    pk = [f for f in rtl if f.endswith("_pkg.sv")]
    rest = [f for f in rtl if f not in pk and f not in GOWIN_EXCLUDE]
    return [f"rtl/{f}" for f in pk + rest] + ["top/top_tn9k.sv", "constr/tn9k.cst", "constr/tn9k.sdc"]

def main():
    if "--update" in sys.argv:
        m = {rel: ("generado" if is_generated(rel) else norm_hash(os.path.join(ROOT, rel))) for rel in tracked_files()}
        os.makedirs(os.path.dirname(MANIFEST), exist_ok=True)
        json.dump(m, open(MANIFEST, "w"), indent=1, sort_keys=True)
        print(f"Manifiesto actualizado: {len(m)} archivos"); return
    if not os.path.exists(MANIFEST): sys.exit("Falta docs/manifest.json (viene en el zip del proyecto).")
    man = json.load(open(MANIFEST))
    have = {rel for rel in tracked_files()}
    missing, stale, ok = [], [], 0
    for rel, h in man.items():
        p = os.path.join(ROOT, rel)
        if h == "generado": ok += 1                       # lo genera make: puede no existir todavia
        elif not os.path.exists(p): missing.append(rel)
        elif norm_hash(p) != h: stale.append(rel)
        else: ok += 1
    obsolete = [o for o in OBSOLETE if os.path.exists(os.path.join(ROOT, o))]
    extra = sorted(r for r in have if r not in man and r not in obsolete and not is_generated(r) and r != "sw/check_project.py")

    print(f"Proyecto: {ROOT}\nArchivos correctos: {ok} de {len(man)}")
    for title, lst, hint in [("FALTAN", missing, "vuelve a copiarlos del zip"),
                             ("DESACTUALIZADOS (distintos a la ultima version)", stale, "sustituyelos por los del zip"),
                             ("OBSOLETOS", obsolete, "ya no se usan: se pueden borrar (--clean)"),
                             ("EXTRAS (no forman parte del proyecto)", extra, "revisalos; si son tuyos, ignora este aviso")]:
        if lst: print(f"\n{title} ({len(lst)}): {hint}\n  " + "\n  ".join(lst))

    # ---- proyecto de Gowin ----
    gprj = glob.glob(f"{ROOT}/gowin/**/*.gprj", recursive=True)
    gowin_bad = False
    if gprj:
        txt = open(gprj[0], encoding="utf-8", errors="ignore").read()
        refs = [os.path.basename(p.replace("\\", "/")) for p in re.findall(r'path="([^"]+)"', txt)]
        exp = [os.path.basename(f) for f in gowin_expected()]
        falta = [f for f in exp if f not in refs]
        sobra = [f for f in refs if f not in exp]
        print(f"\nProyecto Gowin: {os.path.relpath(gprj[0], ROOT)}")
        if falta: gowin_bad = True; print("  Faltan en el proyecto: " + ", ".join(falta))
        if sobra: gowin_bad = True; print("  Sobran en el proyecto (quitalos): " + ", ".join(sobra))
        order = [r for r in refs if r in exp]
        pk = [i for i, r in enumerate(order) if r.endswith("_pkg.sv")]
        if pk and max(pk) >= len(pk): gowin_bad = True; print("  Los paquetes (*_pkg.sv) deben ir ANTES que los demas archivos .sv")
        if not gowin_bad: print("  Correcto: todos los archivos esperados y ninguno de sobra.")
    else:
        print("\n(No encontre un .gprj en gowin/; salto la revision del proyecto de Gowin.)")

    print("\nArchivos que debe tener el proyecto de Gowin, en este orden:\n  " + "\n  ".join(gowin_expected()))
    if "--clean" in sys.argv and obsolete:
        if input(f"\nBorrar {len(obsolete)} archivo(s) obsoleto(s)? [s/N] ").lower().startswith("s"):
            for o in obsolete: os.remove(os.path.join(ROOT, o)); print("  borrado", o)
    bad = missing or stale or gowin_bad
    print("\nRESULTADO: " + ("hay diferencias (ver arriba)" if bad else "TODO CORRECTO" + (" (con archivos obsoletos por borrar)" if obsolete else "")))
    sys.exit(1 if bad else 0)

if __name__ == "__main__":
    main()
