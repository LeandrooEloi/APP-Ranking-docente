"""Gera os PNGs da marca do app (ícone, primeiro plano adaptativo e logo do splash).

A geometria é a mesma do widget LogoMark (lib/widgets/logo_mark.dart): três barras ascendentes + círculo dourado.
Uso (a partir de mobile/): python tool/make_brand_assets.py
Cores: Azul 01 #164194 e Azul 02 #0095DB, do Manual de Identidade Visual da UFRN (página 31).
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "brand"
BLUE1, BLUE2, GOLD, WHITE = (22, 65, 148), (0, 149, 219), (255, 200, 61), (255, 255, 255)
SS = 4  # supersampling para bordas suaves

# Geometria na unidade [0,1]x[0,1] (centro = 0.5, 0.5)
BARS = [(0.20, 0.18), (0.42, 0.32), (0.64, 0.46)]  # (x, altura): crescente
BAR_W, BASELINE, RADIUS = 0.16, 0.78, 0.04
DOT_C, DOT_R = (0.72, 0.215), 0.08  # círculo dourado sobre a barra mais alta


def draw_mark(size, scale=1.0, bars_color=WHITE):
    """Camada transparente com as barras e o círculo, escalada em torno do centro."""
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def px(v):  # unidade -> pixel, com escala em torno de 0.5
        return (0.5 + (v - 0.5) * scale) * s

    for x, h in BARS:
        x0, x1 = px(x), px(x + BAR_W)
        y0, y1 = px(BASELINE - h), px(BASELINE)
        d.rounded_rectangle([x0, y0, x1, y1], radius=RADIUS * scale * s, fill=bars_color + (255,))
    cx, cy, r = px(DOT_C[0]), px(DOT_C[1]), DOT_R * scale * s
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=GOLD + (255,))
    return img.resize((size, size), Image.LANCZOS)


def gradient(size):
    """Diagonal Azul 01 (topo-esquerda) -> Azul 02 (base-direita)."""
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(BLUE1, BLUE2))
    return img


def crop_to_content(img, pad):
    box = img.getbbox()
    c = img.crop(box)
    w, h = c.size
    side = max(w, h) + 2 * pad
    out = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    out.paste(c, ((side - w) // 2, (side - h) // 2), c)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # 1) Ícone completo (sem cantos arredondados: o sistema aplica a máscara)
    icon = gradient(1024).convert("RGBA")
    icon.alpha_composite(draw_mark(1024, scale=1.0))
    icon.convert("RGB").save(OUT / "icon.png")
    # 2) Primeiro plano do ícone adaptativo e do splash do Android 12 (zona segura central)
    draw_mark(1152, scale=0.85).save(OUT / "icon_foreground.png")
    # 3) Logo do splash nativo (Android < 12): só a marca, recortada
    crop_to_content(draw_mark(1024), pad=40).resize((640, 640), Image.LANCZOS).save(OUT / "splash_logo.png")
    for p in sorted(OUT.glob("*.png")):
        print(p.name, Image.open(p).size)


if __name__ == "__main__":
    main()
