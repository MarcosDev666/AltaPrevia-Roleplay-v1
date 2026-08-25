#!/bin/bash
# Compila el gamemode con el compilador PAWN local (validacion de sintaxis).
# Los guards #if/#endinput se eliminan solo en la copia de verificacion
# (el compilador oficial de SA-MP los maneja correctamente en el build real).
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PAWNC="${PAWNC:-/home/user/pawnc}"
BUILD="$ROOT/tools/build"
rm -rf "$BUILD"
mkdir -p "$BUILD/modules" "$BUILD/gamemodes" "$BUILD/include"

python3 - "$ROOT" "$BUILD" <<'EOF'
import os, re, sys, shutil
root, build = sys.argv[1], sys.argv[2]
pat = re.compile(r'^#if defined \w+\n\s*#endinput\n#endif\n', re.M)
count = 0

# BUG del fork del compilador: bloque /* */ multilinea antes de
# declaraciones de archivo dispara una assertion. Convertimos los
# bloques /* */ en comentarios // (solo en el build de verificacion).
def flatten_block_comments(s):
    out, i, n = [], 0, len(s)
    while i < n:
        if s.startswith('/*', i):
            j = s.find('*/', i + 2)
            if j == -1:
                out.append(s[i:])
                break
            block = s[i + 2:j]
            for ln in block.splitlines():
                ln = ln.strip()
                if ln:
                    out.append('// ' + ln + '\n')
                else:
                    out.append('\n')
            i = j + 2
        else:
            out.append(s[i])
            i += 1
    return ''.join(out)
for src_root, dst_root in ((os.path.join(root, 'modules'), os.path.join(build, 'modules')),
                           (os.path.join(root, 'gamemodes'), os.path.join(build, 'gamemodes'))):
    for dirpath, dirnames, filenames in os.walk(src_root):
        for fn in filenames:
            if not fn.endswith('.pwn'):
                continue
            sp = os.path.join(dirpath, fn)
            dp = os.path.join(dst_root, os.path.relpath(sp, src_root))
            os.makedirs(os.path.dirname(dp), exist_ok=True)
            s = open(sp).read()
            s2, n = pat.subn('', s, count=1)
            if n:
                count += 1
            s2 = flatten_block_comments(s2)
            open(dp, 'w').write(s2)
for fn in os.listdir(os.path.join(root, 'include')):
    if fn.endswith('.inc'):
        s = open(os.path.join(root, 'include', fn)).read()
        s2, n = pat.subn('', s, count=1)
        if fn == 'discord-cmd.inc':
            # el main ya incluye discord-connector; en el compilador real
            # el guard lo evita. Aqui lo eliminamos para el build de prueba.
            s2 = s2.replace('#tryinclude <discord-connector>', '')
        open(os.path.join(build, 'include', fn), 'w').write(s2)
        if n:
            count += 1
for fn in ('core.inc', 'string.inc', 'float.inc', 'time.inc'):
    shutil.copy(os.path.join(root, 'tools', fn), os.path.join(build, 'include', fn))
print(f"guards removed: {count}")
EOF

# base de validacion (sin guard)
python3 - "$ROOT" "$BUILD" <<'EOF'
import os, sys, re
root, build = sys.argv[1], sys.argv[2]
s = open(os.path.join(root, 'tools', 'a_samp_base.inc')).read()
s = re.sub(r'^#if defined \w+\n\s*#endinput\n#endif\n', '', s, count=1)
open(os.path.join(build, 'include', 'a_samp_base.inc'), 'w').write(s)
EOF

cat > "$BUILD/test.pwn" <<'EOF'
#include "include/a_samp_base.inc"
#include "gamemodes/Altaprevia.pwn"
EOF

cd "$BUILD"
# -w203: este fork tiene un bug (assertion) al reportar "unused symbol"
# junto con otros errores; el warning se revisa aparte a mano.
# -w208: "tag result used before definition" (reparse, informativo).
# -w235: public sin forward (los eventos los llama el servidor por nombre).
"$PAWNC" -iinclude -ogamemodes/Altaprevia -w203 -w208 -w235 test.pwn
