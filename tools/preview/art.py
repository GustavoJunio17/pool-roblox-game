"""Gera as artes para publicar o jogo (pasta arte/), usando os modelos do próprio jogo.
Uso: python tools/preview/art.py            (precisa de numpy e Pillow)"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import render

OUT = os.path.join(HERE, '..', '..', 'arte')
FONT = 'C:/Windows/Fonts/ARLRDBD.TTF'
INK = (30, 28, 60)
TILES = {name: (parts, view) for name, parts, view in render.collect('art')}
CACHE = {}


def sprite(name, size, outline=0, shadow=True):
    """Desenho recortado, com `size` no maior lado; contorno branco tipo adesivo se pedido."""
    if (name, size) not in CACHE:
        parts, view = TILES[name]
        picture = render.render(parts, int(size * 1.12), view, transparent=True)
        picture = picture.crop(picture.getbbox())
        scale = size / max(picture.size)
        CACHE[name, size] = picture.resize((max(1, round(picture.width * scale)), max(1, round(picture.height * scale))), Image.LANCZOS)
    picture = CACHE[name, size]
    pad = outline + 30
    out = Image.new('RGBA', (picture.width + pad * 2, picture.height + pad * 2))
    alpha = Image.new('L', out.size)
    alpha.paste(picture.getchannel('A'), (pad, pad))
    if outline:
        alpha = alpha.filter(ImageFilter.GaussianBlur(outline * 0.6)).point(lambda v: min(255, max(0, (v - 12) * 14)))
    if shadow:
        dark = Image.new('RGBA', out.size, (15, 20, 60, 0))
        dark.putalpha(alpha.point(lambda v: v * 90 // 255).filter(ImageFilter.GaussianBlur(9)))
        out.alpha_composite(dark, (0, 14))
    if outline:
        white = Image.new('RGBA', out.size, (255, 255, 255, 0))
        white.putalpha(alpha)
        out.alpha_composite(white)
    out.alpha_composite(picture, (pad, pad))
    return out


def put(canvas, name, x, y, size, angle=0, outline=0, shadow=True):
    """Coloca o desenho com o centro em (x, y)."""
    picture = sprite(name, size, outline, shadow)
    if angle:
        picture = picture.rotate(angle, Image.BICUBIC, expand=True)
    layer = Image.new('RGBA', canvas.size)
    layer.paste(picture, (round(x - picture.width / 2), round(y - picture.height / 2)))
    canvas.alpha_composite(layer)


def background(width, height, top, bottom, rays=True, center=(0.5, 0.45)):
    column = Image.new('RGB', (1, height))
    for y in range(height):
        t = y / (height - 1)
        column.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    canvas = column.resize((width, height)).convert('RGBA')
    if rays:
        layer = Image.new('RGBA', canvas.size)
        draw = ImageDraw.Draw(layer)
        cx, cy, far = width * center[0], height * center[1], width + height
        for i in range(18):
            a = i * math.tau / 18
            draw.polygon([(cx, cy), (cx + math.cos(a) * far, cy + math.sin(a) * far),
                          (cx + math.cos(a + math.tau / 36) * far, cy + math.sin(a + math.tau / 36) * far)], fill=(255, 255, 255, 38))
        canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(2)))
        glow = Image.new('RGBA', canvas.size)
        r = min(width, height) * 0.42
        ImageDraw.Draw(glow).ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 255, 255, 110))
        canvas.alpha_composite(glow.filter(ImageFilter.GaussianBlur(r * 0.45)))
    return canvas


def text(canvas, words, x, y, size, fill=(255, 255, 255), angle=0, fit=None):
    """Letreiro com contorno escuro grosso e sombra, centrado em (x, y)."""
    font = ImageFont.truetype(FONT, size)
    if fit:
        while size > 10 and font.getlength(words) > fit:
            size -= 4
            font = ImageFont.truetype(FONT, size)
    stroke = max(4, size // 9)
    box = font.getbbox(words, stroke_width=stroke)
    pad = stroke * 3
    layer = Image.new('RGBA', (box[2] - box[0] + pad * 2, box[3] - box[1] + pad * 2))
    draw = ImageDraw.Draw(layer)
    at = (pad - box[0], pad - box[1])
    draw.text((at[0], at[1] + stroke), words, font=font, fill=INK, stroke_width=stroke, stroke_fill=INK)
    draw.text(at, words, font=font, fill=fill, stroke_width=stroke, stroke_fill=INK)
    if angle:
        layer = layer.rotate(angle, Image.BICUBIC, expand=True)
    full = Image.new('RGBA', canvas.size)
    full.paste(layer, (round(x - layer.width / 2), round(y - layer.height / 2)))
    canvas.alpha_composite(full)


def confetti(canvas, count, size, seed, keep_clear=None):
    rng = random.Random(seed)
    for _ in range(count):
        x, y = rng.uniform(0, canvas.width), rng.uniform(0, canvas.height)
        if keep_clear and keep_clear(x, y):
            continue
        put(canvas, 'bola%d' % rng.randint(1, 6), x, y, rng.randint(size // 2, size), shadow=False)


def save(canvas, *path):
    target = os.path.join(OUT, *path)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    canvas.convert('RGB').save(target)
    print('ok', os.path.relpath(target, os.path.join(HERE, '..', '..')))


def pet_name(start):
    return next(n for n in TILES if n.startswith(start) and n != 'DragaoDourado')


DRAGON, SHARK = pet_name('Drag'), pet_name('Tubar')


def icon():
    c = background(1024, 1024, (60, 190, 255), (150, 110, 245), center=(0.5, 0.4))
    put(c, 'heroi', 500, 430, 760)
    put(c, 'Patinho', 830, 640, 330, angle=8, outline=9)
    put(c, DRAGON, 175, 300, 300, angle=-9, outline=9)
    put(c, 'monte', 512, 850, 1180)
    text(c, 'POOL', 512, 860, 300, (255, 225, 50), fit=900)
    save(c.resize((512, 512), Image.LANCZOS), 'icone.png')


def thumb_pool():
    c = background(1920, 1080, (50, 175, 255), (180, 235, 255), center=(0.6, 0.45))
    put(c, 'piscina', 960, 800, 1900)
    put(c, 'heroi', 1020, 650, 750, outline=8)
    put(c, 'Patinho', 360, 660, 300, angle=-8, outline=9)
    put(c, 'Polvo', 1650, 640, 330, angle=7, outline=9)
    put(c, 'moeda', 1560, 250, 190, angle=14)
    put(c, 'moeda', 300, 380, 140, angle=-18)
    text(c, 'LIMPE A PISCINA!', 960, 130, 170, (255, 225, 50), fit=1700)
    text(c, 'sugue, venda e fique rico', 960, 270, 76)
    save(c, 'miniatura-1-piscina.png')


def thumb_pets():
    c = background(1920, 1080, (150, 90, 235), (255, 140, 190))
    for name, x, y, s, a in (('Peixinho', 220, 520, 300, -8), ('Caranguejo', 500, 400, 300, 5), (SHARK, 1420, 400, 330, -5),
                             ('Baleia', 1700, 540, 340, 8), ('Tartaruga', 430, 700, 330, -4), ('Foca', 1500, 700, 330, 4)):
        put(c, name, x, y, s, angle=a, outline=10)
    put(c, 'DragaoDourado', 960, 560, 620, outline=14)
    for name, x in (('OvoPraia', 700), ('OvoRecife', 960), ('OvoAbismo', 1220)):
        put(c, name, x, 915, 250, outline=8)
    text(c, 'COLECIONE PETS!', 960, 135, 175, (255, 225, 50), fit=1700)
    text(c, 'junte 3 iguais e crie um dourado', 960, 275, 70)
    save(c, 'miniatura-2-pets.png')


def thumb_base():
    c = background(1920, 1080, (60, 180, 255), (200, 240, 255), center=(0.5, 0.55))
    put(c, 'base', 960, 640, 1780)
    put(c, 'Patinho', 190, 900, 270, angle=-8, outline=10)
    put(c, DRAGON, 1740, 880, 320, angle=8, outline=10)
    text(c, 'MONTE SUA BASE!', 960, 135, 170, (255, 225, 50), fit=1700)
    save(c, 'miniatura-3-base.png')


def badge(top, bottom, draw, label, folder, name):
    """Ícone de passe/produto. O Roblox recorta em círculo, então tudo fica no miolo."""
    c = background(1024, 1024, top, bottom, center=(0.5, 0.45))
    ring = ImageDraw.Draw(c)
    ring.ellipse((14, 14, 1010, 1010), outline=(255, 255, 255, 255), width=26)
    draw(c)
    text(c, label, 512, 835, 170, (255, 230, 60), fit=640)
    save(c.resize((512, 512), Image.LANCZOS), folder, name + '.png')


def badges():
    badge((255, 140, 90), (230, 60, 90), lambda c: put(c, 'mochila', 512, 440, 580, outline=12), 'x2', 'passes', 'mochilona')
    badge((90, 220, 110), (20, 140, 110), lambda c: (put(c, 'moedas', 512, 450, 600, outline=12),), 'VENDA x2', 'passes', 'venda-em-dobro')
    badge((255, 170, 210), (150, 90, 230), lambda c: (put(c, 'Patinho', 470, 430, 520, outline=12), put(c, 'Foca', 720, 600, 300, outline=10)),
          '+1 PET', 'passes', 'pet-extra')
    badge((80, 210, 255), (40, 90, 220), lambda c: put(c, 'sugador', 512, 450, 700, outline=12), 'TURBO', 'passes', 'turbo-para-sempre')
    badge((150, 110, 250), (60, 40, 140), lambda c: put(c, 'coroa', 512, 430, 600, outline=12), 'VIP', 'passes', 'vip')

    badge((120, 215, 255), (40, 120, 220), lambda c: put(c, 'moedas', 512, 450, 520, outline=12), 'MOEDAS', 'produtos', 'saco-de-moedas')
    badge((255, 190, 90), (220, 90, 40), lambda c: put(c, 'bau', 512, 440, 660, outline=12), 'BAÚ', 'produtos', 'bau-de-moedas')
    badge((110, 230, 180), (20, 120, 140), lambda c: put(c, 'cofre', 512, 430, 640, outline=12), 'COFRE', 'produtos', 'cofre-gigante')

    def party(c):
        confetti(c, 46, 90, 3)
        put(c, 'sugador', 540, 470, 560, outline=12)
        put(c, 'moeda', 270, 300, 220, angle=-15, outline=8)
        put(c, 'mochila', 740, 290, 240, angle=12, outline=8)
    badge((255, 120, 170), (130, 60, 200), party, '30 MIN', 'produtos', 'festa-de-impulsos')
    badge((110, 200, 255), (30, 60, 170), lambda c: put(c, 'Baleia', 512, 440, 620, outline=14), 'BALEIA', 'produtos', 'pet-baleia')
    badge((255, 120, 90), (140, 20, 70), lambda c: put(c, DRAGON, 512, 430, 620, outline=14), 'DRAGÃO', 'produtos', 'pet-dragao')


if __name__ == '__main__':
    icon()
    thumb_pool()
    thumb_pets()
    thumb_base()
    badges()
