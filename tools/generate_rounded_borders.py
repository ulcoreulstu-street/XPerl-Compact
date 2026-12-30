#!/usr/bin/env python3
"""Generate original tintable, rounded WoW BLP2 unit-frame borders.

The edge atlas is eight squares: left/right/top/bottom (the last two
are rotated by the client), then TL/TR/BL/BR.  RGB is white throughout,
including transparent pixels.  Alpha is the antialiased stroke coverage,
not a bevel or a glow.  Use the same paletted BLP2 variant as the addon's
existing ComboTick and RoleHealer_old textures; retain all mip levels.
"""
from pathlib import Path
import struct

TILE = 64
SAMPLES = 4
ASSETS = Path(__file__).resolve().parents[1] / "XPerlCompact" / "Images"


def atlas(edge_size, inset, stroke, radius):
    """Alpha coverage, top-left coordinate system, edge_size in UI units."""
    outer = inset - stroke
    center = outer + radius
    alpha = bytearray(TILE * TILE * 8)

    def inside_corner(x, y):
        if x < outer or y < outer:
            return False
        dx, dy = max(0, center-x), max(0, center-y)
        if dx*dx + dy*dy > radius*radius:
            return False
        inner_radius = radius - stroke
        # Inner and outer are concentric; a single band, no double contour.
        return not (x >= inset and y >= inset and
                    dx*dx + dy*dy < inner_radius*inner_radius)

    for y in range(TILE):
        for x in range(TILE):
            edge_count = corner_count = 0
            for sy in range(SAMPLES):
                yy = (y + (sy+.5)/SAMPLES) * edge_size / TILE
                for sx in range(SAMPLES):
                    xx = (x + (sx+.5)/SAMPLES) * edge_size / TILE
                    edge_count += outer <= xx < inset
                    corner_count += inside_corner(xx, yy)
            a = round(255 * edge_count / SAMPLES**2)
            c = round(255 * corner_count / SAMPLES**2)
            row = y * TILE * 8
            # Both horizontal-edge textures are represented vertically,
            # exactly like the existing WoW edge atlases.
            for tile in (0, 2):
                alpha[row + tile*TILE + x] = a
            for tile in (1, 3):
                alpha[row + tile*TILE + TILE-1-x] = a
            alpha[row + 4*TILE + x] = c
            alpha[row + 5*TILE + TILE-1-x] = c
            bottom_row = (TILE-1-y)*TILE*8
            alpha[bottom_row + 6*TILE + x] = c
            alpha[bottom_row + 7*TILE + TILE-1-x] = c
    return bytes(alpha)


def mipmaps(alpha, width, height):
    while True:
        # Paletted BLP2: one 8-bit index and one 8-bit alpha per pixel.
        # Mirror coverage in the palette as well, so older decoders
        # reading palette alpha instead of the dedicated plane agree.
        yield alpha + alpha
        if width == height == 1:
            return
        nw, nh = max(1, width//2), max(1, height//2)
        alpha = bytes(
            round(sum(alpha[yy*width+xx]
                      for yy in range(y*min(2,height), (y+1)*min(2,height))
                      for xx in range(x*min(2,width), (x+1)*min(2,width)))
                  / (min(2,width)*min(2,height)))
            for y in range(nh) for x in range(nw)
        )
        width,height = nw,nh


def blp(alpha):
    w,h = TILE*8,TILE
    data = list(mipmaps(alpha,w,h))
    offset = 148 + 1024
    offsets, sizes = [], []
    for level in data:
        offsets.append(offset)
        sizes.append(len(level))
        offset += len(level)
    offsets += [0]*(16-len(offsets))
    sizes += [0]*(16-len(sizes))
    header = struct.pack("<4sI4BII16I16I", b"BLP2",1,1,8,8,1,w,h,*offsets,*sizes)
    palette = b"".join(bytes((255,255,255,a)) for a in range(256))
    return header + palette + b"".join(data)


def main():
    for name, edge_size, inset, stroke, radius in (
        ("XPerl_CrispEdge",16,4,1.75,3.75),
        ("XPerl_CrispEdgeSmall",10,2,1.25,2.5),
    ):
        path=ASSETS/(name+".blp")
        path.write_bytes(blp(atlas(edge_size,inset,stroke,radius)))
        print(f"{path.name}: {path.stat().st_size} bytes, {TILE*8}x{TILE}")


if __name__ == "__main__":
    main()
