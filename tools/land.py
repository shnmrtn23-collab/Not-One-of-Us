"""Plant layouts for scenery/landscape.gd, shared by the night generators.

A zone is a dict (see the comment at the top of landscape.gd). Write
numbers as Python numbers and Godot values (Rect2, arrays) as strings.
"""


def gd(v):
    """A Python value as Godot .tscn text."""
    if isinstance(v, dict):
        return "{" + ", ".join('"%s": %s' % (k, gd(x)) for k, x in v.items()) + "}"
    if isinstance(v, (list, tuple)):
        return "[" + ", ".join(gd(x) for x in v) + "]"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return "%g" % v
    if v[:1] == "[" or v.startswith(("Rect2", "Color", "Vector")):
        return v
    return '"%s"' % v


def props(zones, **kw):
    """Node properties for a Landscape node."""
    p = {k: (gd(v) if isinstance(v, (bool, tuple, list)) else v) for k, v in kw.items()}
    p["zones"] = "Array[Dictionary](%s)" % gd(zones)
    return p


def node_text(zones, script_id, name="Landscape", **kw):
    """The whole [node] block, for generators that write .tscn text by hand."""
    s = '[node name="%s" type="Node3D" parent="."]\nscript = ExtResource("%s")\n' % (name, script_id)
    for k, v in props(zones, **kw).items():
        s += "%s = %s\n" % (k, v)
    return s


def color(r, g, b):
    return "Color(%g, %g, %g, 1)" % (r, g, b)


# --- Building blocks --------------------------------------------------------

def woods(seed, near=34, far=200, density=0.55, d0=0, d1=-1, side=0):
    """Georgia pine woods on both sides of the road, thinning to young pines
    at the edge."""
    return [
        {"piece": "pine_loblolly", "band": "[%g, %g, %g, %g, %d]" % (d0, d1, near + 16, far, side), "density": density, "scale": "[0.8, 1.3]", "seed": seed},
        {"piece": ["pine_young", "pine_loblolly"], "band": "[%g, %g, %g, %g, %d]" % (d0, d1, near, near + 36, side), "density": density * 0.6, "seed": seed + 1},
        {"piece": "stump", "band": "[%g, %g, %g, %g, %d]" % (d0, d1, near - 6, near + 20, side), "density": 0.06, "seed": seed + 2},
    ]


def ground_cover(seed, near=3.0, far=160, verge=(4.5, 12), d0=0, d1=-1, clear=None, rocks=True):
    """Grass everywhere, broomsedge along the verges, rocks and shrubs."""
    z = [
        {"piece": "grass_tuft", "band": "[%g, %g, %g, %g, 0]" % (d0, d1, near, far), "density": 6.0, "scale": "[0.6, 1.0]", "seed": seed},
        {"piece": "tall_grass", "band": "[%g, %g, %g, %g, 0]" % (d0, d1, verge[0], verge[1]), "density": 4.0, "seed": seed + 1},
        {"piece": "tall_grass", "band": "[%g, %g, 30, 60, 0]" % (d0, d1), "density": 1.5, "seed": seed + 2},
        {"piece": ["rock", "rock", "rock_big"], "band": "[%g, %g, %g, 90, 0]" % (d0, d1, max(near, 6)), "density": 0.12, "seed": seed + 3},
        {"piece": "shrub", "band": "[%g, %g, 14, 50, 0]" % (d0, d1), "density": 0.25, "seed": seed + 4},
    ]
    if not rocks:  # in town: no boulders on the courthouse lawn
        z = z[:3]
    if clear is not None:
        for e in z:
            e["clear"] = clear
    return z


def kudzu(seed, d0, d1, side=-1, count=14, near=16, far=40):
    return [{"piece": ["kudzu_mound", "kudzu_figure", "kudzu_figure", "kudzu_giant"],
             "band": "[%g, %g, %g, %g, %d]" % (d0, d1, near, far, side), "count": count, "clear": 14.0, "seed": seed}]


def fence(seed, d0, d1, offset=6.5, side=0, keep=0.8):
    return [{"piece": "fence_rail", "line": "[%g, %g, %g, %d, 4.0]" % (d0, d1, offset, side), "keep": keep, "seed": seed}]


def poles(seed, d0=30, d1=-1, offset=8.5, side=1, step=38.0):
    return [{"piece": "telephone_pole", "line": "[%g, %g, %g, %d, %g]" % (d0, d1, offset, side, step), "seed": seed}]


def scattered(piece, seed, count, band=None, rect=None, clear=14.0):
    z = {"piece": piece, "count": count, "clear": clear, "seed": seed}
    if rect:
        z["rect"] = rect
    else:
        z["band"] = band
    return [z]


# --- Props -------------------------------------------------------------------

def street_props(seed, d0, d1, offset=8.2, step=9.0, keep=0.5):
    """Benches, bins and hydrants along a sidewalk (they may stand in a
    shop's footprint - the sidewalk is part of it)."""
    return [{"piece": ["bench", "trash_can", "hydrant", "bench", "street_lamp"],
             "line": "[%g, %g, %g, 0, %g]" % (d0, d1, offset, step), "keep": keep, "over": True, "seed": seed}]


def mailboxes(seed, d0=0, d1=-1, offset=5.2, step=70.0, keep=0.6, side=0):
    return [{"piece": "mailbox", "line": "[%g, %g, %g, %d, %g]" % (d0, d1, offset, side, step), "keep": keep, "seed": seed}]


def yard(seed, x, z, w=28, d=28, count=10, pieces=("barrel", "crate", "crate", "barrel", "hay_bale"), clear=5.0):
    """Clutter around a farm building or yard centred on (x, z)."""
    return [{"piece": list(pieces), "rect": "Rect2(%g, %g, %g, %g)" % (x - w / 2, z - d / 2, w, d),
             "count": count, "clear": clear, "seed": seed}]
