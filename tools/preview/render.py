"""Gera uma imagem de prévia dos modelos do jogo, sem abrir o Studio.
Uso: python tools/preview/render.py <cena> <saida.png>   (cenas: pets, tiers, base, buildings, props)"""
import os, subprocess, sys, tempfile, re
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', '..', 'src')
LUAU = 'C:/Tools/luau/luau.exe'

def source(path):
    text = open(os.path.join(SRC, path), encoding='utf-8').read()
    text = re.sub(r'^export type', 'type', text, flags=re.M)
    # os requires viram variáveis já definidas no pacote
    return re.sub(r'^local \w+ = (require\(.*\)|game:GetService\(.*\))\s*$', '', text, flags=re.M)

def module(name, path):
    return 'local %s = (function()\n%s\nend)()\n' % (name, source(path))

def bundle(scene):
    parts = [open(os.path.join(HERE, 'stub.luau'), encoding='utf-8').read()]
    parts.append(module('Game', 'shared/Config/Game.luau'))
    parts.append(module('PetRules', 'shared/Logic/PetRules.luau'))
    parts.append('local Rules = { Pets = PetRules.new(Game) }\n')
    parts.append(module('Shapes', 'client/Lib/Shapes.luau'))
    parts.append(module('PetModels', 'client/Lib/PetModels.luau'))
    for name in ('Build', 'BaseModels', 'BaseYard'):
        if os.path.exists(os.path.join(SRC, 'server/Lib/%s.luau' % name)):
            parts.append(module(name, 'server/Lib/%s.luau' % name))
    if scene == 'props':
        # as peças do cenário são funções locais: expõe só para a prévia
        parts.append(module('Slide', 'shared/Logic/Slide.luau'))
        scenery = source('server/Lib/Scenery.luau').replace('return Scenery', '''Scenery._props = { palm = palm, umbrella = umbrella,
            bush = bush, tree = tree, lamp = lamp, bench = bench, planter = planter, fountain = fountain, balloon = balloon }
        return Scenery''')
        parts.append('local Scenery = (function()\n%s\nend)()\n' % scenery)
    parts.append(open(os.path.join(HERE, 'scenes.luau'), encoding='utf-8').read())
    if scene == 'art':
        parts.append(open(os.path.join(HERE, 'art_scenes.luau'), encoding='utf-8').read())
    parts.append('\nSCENES["%s"]()\n' % scene)
    return ''.join(parts)

def mesh(kind, s):
    hx, hy, hz = s / 2
    tris = []
    def quad(a, b, c, d):
        tris.append((a, b, c)); tris.append((a, c, d))
    normals = None
    if kind in ('ellipsoid', 'ball'):
        if kind == 'ball':
            hx = hy = hz = min(hx, hy, hz)
        n, m = 14, 20
        lat = np.linspace(-np.pi / 2, np.pi / 2, n); lon = np.linspace(0, 2 * np.pi, m)
        def p(i, j):
            return np.array([hx * np.cos(lat[i]) * np.cos(lon[j]), hy * np.sin(lat[i]), hz * np.cos(lat[i]) * np.sin(lon[j])])
        for i in range(n - 1):
            for j in range(m - 1):
                quad(p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1))
        normals = np.array([[hx, hy, hz]])
    elif kind == 'cylinder':
        r = min(hy, hz); m = 22
        a = np.linspace(0, 2 * np.pi, m)
        for j in range(m - 1):
            p0 = np.array([-hx, r * np.cos(a[j]), r * np.sin(a[j])]); p1 = np.array([-hx, r * np.cos(a[j + 1]), r * np.sin(a[j + 1])])
            q0 = p0 + [2 * hx, 0, 0]; q1 = p1 + [2 * hx, 0, 0]
            quad(p0, p1, q1, q0)
            tris.append((np.array([-hx, 0, 0.]), p1, p0)); tris.append((np.array([hx, 0, 0.]), q0, q1))
    elif kind == 'wedge':
        v = [np.array(x, float) for x in ((-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz))]
        quad(v[0], v[1], v[2], v[3]); quad(v[3], v[2], v[4], v[5]); quad(v[1], v[0], v[5], v[4])
        tris.append((v[1], v[4], v[2])); tris.append((v[0], v[3], v[5]))
    else:
        c = [np.array((x * hx, y * hy, z * hz)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            quad(*[c[i] for i in f])
    return np.array(tris), normals is not None

def render(parts, size, view, transparent=False):
    """transparent=True devolve só o desenho, com fundo vazado (usado nas artes)."""
    W = H = size * 2
    img = np.zeros((H, W, 3)); img[:] = np.linspace(0, 1, H)[:, None, None] * (np.array([0.86, 0.9, 0.96]) - [0.55, 0.72, 0.95]) + [0.55, 0.72, 0.95]
    z = np.full((H, W), np.inf)
    cover = np.zeros((H, W), bool)
    if not parts:
        return Image.fromarray((img * 255).astype(np.uint8)).resize((size, size))
    prepared = []
    allv = []
    for kind, s, pos, rot, col, tr, neon in parts:
        t, smooth = mesh(kind, s)
        world = t @ rot.T + pos
        prepared.append((world, smooth, s, pos, rot, col, tr, neon))
        allv.append(world.reshape(-1, 3))
    allv = np.vstack(allv)
    center = (allv.min(0) + allv.max(0)) / 2
    d = np.array(view, float); d /= np.linalg.norm(d)  # da cena até a câmera
    right = np.cross([0, 1, 0], d); right /= np.linalg.norm(right)
    up = np.cross(d, right)
    basis = np.array([right, up, d])
    cam = (allv - center) @ basis.T
    scale = 0.92 * W / max(np.ptp(cam[:, 0]), np.ptp(cam[:, 1]))
    mid = (cam.min(0) + cam.max(0)) / 2
    light = np.array([-0.4, 0.85, 0.35]) * 1.0
    light = right * -0.45 + up * 0.75 + d * 0.55; light /= np.linalg.norm(light)
    prepared.sort(key=lambda p: p[6] > 0.01)
    for world, smooth, s, pos, rot, col, tr, neon in prepared:
        for tri in world:
            c = (tri - center) @ basis.T - [mid[0], mid[1], 0]
            sx = c[:, 0] * scale + W / 2; sy = H / 2 - c[:, 1] * scale; depth = -c[:, 2]
            x0, x1 = max(int(sx.min()), 0), min(int(sx.max()) + 2, W); y0, y1 = max(int(sy.min()), 0), min(int(sy.max()) + 2, H)
            if x0 >= x1 or y0 >= y1:
                continue
            den = (sy[1] - sy[2]) * (sx[0] - sx[2]) + (sx[2] - sx[1]) * (sy[0] - sy[2])
            if abs(den) < 1e-9:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
            a = ((sy[1] - sy[2]) * (gx - sx[2]) + (sx[2] - sx[1]) * (gy - sy[2])) / den
            b = ((sy[2] - sy[0]) * (gx - sx[2]) + (sx[0] - sx[2]) * (gy - sy[2])) / den
            g = 1 - a - b
            inside = (a >= -1e-4) & (b >= -1e-4) & (g >= -1e-4)
            dz = a * depth[0] + b * depth[1] + g * depth[2]
            hit = inside & (dz < z[y0:y1, x0:x1])
            if not hit.any():
                continue
            if smooth:
                # normal suave do elipsoide no centro do triângulo
                local = (tri.mean(0) - pos) @ rot
                n = rot @ (local / ((s / 2) ** 2))
            else:
                n = np.cross(tri[1] - tri[0], tri[2] - tri[0])
            n = n / (np.linalg.norm(n) + 1e-12)
            if np.dot(n, d) < 0:
                n = -n
            if neon:
                shade = np.minimum(col * 1.15 + 0.08, 1)
            else:
                diffuse = max(np.dot(n, light), 0)
                shade = np.minimum(col * (0.5 + 0.55 * diffuse + 0.08 * n[1]) + 0.12 * max(np.dot(n, light), 0) ** 24, 1)
            region = img[y0:y1, x0:x1]
            region[hit] = region[hit] * tr + shade * (1 - tr)
            cover[y0:y1, x0:x1][hit] = True
            if tr < 0.01:
                z[y0:y1, x0:x1][hit] = dz[hit]
    picture = Image.fromarray((img * 255).astype(np.uint8))
    if transparent:
        picture.putalpha(Image.fromarray((cover * 255).astype(np.uint8)))
    return picture.resize((size, size), Image.LANCZOS)

def collect(scene):
    """Monta a cena no Luau e devolve os quadros: (nome, peças, direção da câmera)."""
    path = os.path.join(tempfile.gettempdir(), 'preview_bundle.luau')
    open(path, 'w', encoding='utf-8').write(bundle(scene))
    run = subprocess.run([LUAU, path], capture_output=True, text=True, encoding='utf-8')
    if run.returncode or 'error' in run.stderr.lower():
        print(run.stderr or run.stdout[-2000:]); sys.exit(1)
    tiles, views = [], {}
    for line in run.stdout.splitlines():
        if line.startswith('TILE '):
            name, *view = line[5:].split('|')
            tiles.append((name, [], tuple(map(float, view[0].split(','))) if view else (-0.55, 0.4, -1)))
        else:
            f = line.split()
            v = list(map(float, f[1:]))
            tiles[-1][1].append((f[0], np.array(v[0:3]), np.array(v[3:6]), np.array(v[6:15]).reshape(3, 3), np.array(v[15:18]), v[18], v[19] > 0))
    return tiles

def main():
    scene, out = sys.argv[1], sys.argv[2]
    tiles = collect(scene)
    cols = min(len(tiles), 3 if len(tiles) != 4 else 2)
    cell = 420 if len(tiles) > 2 else 900
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cell, rows * cell), 'white')
    for i, (name, parts, view) in enumerate(tiles):
        tile = render(parts, cell, view)
        ImageDraw.Draw(tile).text((10, 8), '%s (%d)' % (name, len(parts)), fill=(0, 0, 0))
        sheet.paste(tile, (i % cols * cell, i // cols * cell))
    sheet.save(out)
    print('ok', out)

if __name__ == '__main__':
    main()
