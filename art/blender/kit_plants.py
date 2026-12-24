"""Plants and ground pieces for Cotton Hollow (Georgia, 1956).

Same rules as kit_cotton_hollow.py: Godot axes, pivot at the base centre,
named materials (Leaf, Leaf2, Bark, Moss, Grass, Kudzu, Rock, Stalk, Cotton,
Wood) so Godot can repaint them.

Black-and-white rules for plants:
  - A tree is a SILHOUETTE first. Loblolly pines are bare poles with a clump
    on top; oaks are wide and low with pale moss hanging off; magnolias are
    dark eggs. You should know which is which from the outline alone.
  - Leaves are dark, moss and cotton are light, bark sits in between.
  - Faceted, not smooth: flat faces catch the moon in clear planes.
Small pieces (grass, cotton, corn) are drawn thousands of times through a
MultiMesh, so they stay under ~150 triangles.
"""
import math
import random

from kit_lib import blade, blob, box, cone, cyl


def _moss(x, y, z, rnd, n=1):
    """Spanish moss: pale strands hanging from (x, y, z)."""
    for _ in range(n):
        ln = rnd.uniform(0.9, 2.0)
        cone(0.18, 0.01, ln, (x + rnd.uniform(-0.3, 0.3), y, z + rnd.uniform(-0.3, 0.3)), "Moss",
             verts=3, rot=(180, rnd.uniform(0, 360), 0))


def pine_loblolly():
    """The Georgia pine: a tall bare pole, a few dead stubs, a clump on top."""
    rnd = random.Random(1)
    cone(0.32, 0.12, 15.0, (0, 0, 0), "Bark", verts=7)
    for y in (6.0, 7.8, 9.1):
        cone(0.06, 0.01, 1.2, (0, y, 0), "Bark", verts=4, rot=(70, rnd.uniform(0, 360), 0))
    for i, (x, y, z, r) in enumerate([(0, 14.2, 0, 1.9), (1.2, 12.9, 0.4, 1.4), (-1.1, 13.3, -0.5, 1.5),
                                      (0.3, 12.0, -1.0, 1.2), (-0.4, 15.3, 0.3, 1.1)]):
        blob(r, (x, y, z), "Leaf", scale=(1.25, 0.7, 1.25), seed=10 + i)
        cone(0.08, 0.04, abs(x) + abs(z) + 0.4, (0, y - 0.3, 0), "Bark", verts=4,
             rot=(75, math.degrees(math.atan2(x, z)), 0))


def pine_young():
    """A young pine: the Christmas-tree shape, for edges of the woods."""
    cone(0.16, 0.08, 1.6, (0, 0, 0), "Bark", verts=6)
    for i, (y, r, h) in enumerate([(0.9, 1.9, 2.4), (2.2, 1.5, 2.2), (3.4, 1.1, 2.0), (4.5, 0.7, 1.8)]):
        cone(r, 0.05, h, (0, y, 0), "Leaf", verts=7, rot=(0, i * 23, 0))


def oak_moss():
    """A live oak: short thick trunk, limbs reaching out, a wide low crown
    and a beard of Spanish moss."""
    rnd = random.Random(2)
    cone(0.75, 0.5, 4.0, (0, 0, 0), "Bark", verts=9)
    tips = []
    for i in range(5):
        a = i * 72 + rnd.uniform(-15, 15)
        lean = rnd.uniform(52, 68)
        ln = rnd.uniform(4.5, 6.0)
        cone(0.42, 0.16, ln, (0, 3.4, 0), "Bark", verts=6, rot=(lean, a, 0))
        rr = math.radians(a)
        out = math.sin(math.radians(lean)) * ln
        tips.append((math.sin(rr) * out, 3.4 + math.cos(math.radians(lean)) * ln, math.cos(rr) * out))
    for i, (x, y, z) in enumerate(tips):
        blob(2.6, (x, y + 0.6, z), "Leaf", scale=(1.2, 0.55, 1.2), seed=20 + i)
    blob(3.2, (0, 7.2, 0), "Leaf", scale=(1.3, 0.5, 1.3), seed=29)
    for (x, y, z) in tips:
        for k in range(3):
            _moss(x * rnd.uniform(0.5, 1.0), y - 0.6, z * rnd.uniform(0.5, 1.0), rnd)


def magnolia():
    """A southern magnolia: a dark glossy egg that sweeps the ground."""
    cone(0.3, 0.2, 2.0, (0, 0, 0), "Bark", verts=6)
    blob(2.8, (0, 4.6, 0), "Leaf", scale=(1.0, 1.55, 1.0), subdiv=2, jitter=0.12, seed=31)
    for i, (x, y, z) in enumerate([(1.8, 2.0, 0.6), (-1.6, 2.2, -0.8), (0.4, 1.8, -1.9), (-0.6, 2.4, 1.8)]):
        blob(1.4, (x, y, z), "Leaf", scale=(1, 0.8, 1), seed=32 + i)


def pecan():
    """An orchard pecan: tall straight trunk, forked, a high open crown."""
    rnd = random.Random(4)
    cone(0.45, 0.3, 5.0, (0, 0, 0), "Bark", verts=8)
    for i in range(3):
        a = i * 120 + 30
        cone(0.28, 0.1, 5.5, (0, 4.6, 0), "Bark", verts=6, rot=(35, a, 0))
        rr = math.radians(a)
        x, z = math.sin(rr) * 3.1, math.cos(rr) * 3.1
        blob(2.6, (x, 9.4, z), "Leaf2", scale=(1.1, 0.6, 1.1), seed=40 + i)
    blob(2.4, (0, 10.6, 0), "Leaf2", scale=(1.1, 0.55, 1.1), seed=44)


def dead_tree():
    """A lightning-struck snag: bare crooked limbs. Pure silhouette."""
    rnd = random.Random(5)
    cone(0.45, 0.12, 9.0, (0, 0, 0), "Bark", verts=6, rot=(4, 20, 0))
    for y, a, lean, ln in [(4.0, 30, 55, 3.5), (5.2, 200, 60, 3.0), (6.4, 110, 45, 2.6), (7.6, 290, 40, 2.0), (3.0, 150, 70, 2.2)]:
        cone(0.16, 0.03, ln, (0, y, 0), "Bark", verts=4, rot=(lean, a, 0))
        rr = math.radians(a)
        out = math.sin(math.radians(lean)) * ln
        cone(0.06, 0.01, ln * 0.6, (math.sin(rr) * out * 0.7, y + math.cos(math.radians(lean)) * ln * 0.7, math.cos(rr) * out * 0.7),
             "Bark", verts=3, rot=(rnd.uniform(20, 50), a + rnd.uniform(-60, 60), 0))


def shrub():
    for i, (x, y, z, r) in enumerate([(0, 0.6, 0, 0.8), (0.6, 0.45, 0.3, 0.6), (-0.5, 0.5, -0.2, 0.65)]):
        blob(r, (x, y, z), "Leaf2", scale=(1, 0.8, 1), seed=50 + i, flat_bottom=True)


def hedge():
    """A clipped boxwood hedge, 3 m long - lines yards and the courthouse lawn."""
    box((3.0, 1.2, 1.0), (0, 0.6, 0), "Leaf", bevel=0.2)


def grass_tuft():
    rnd = random.Random(6)
    for i in range(7):
        a = i * 51 + rnd.uniform(-10, 10)
        blade(0.12, rnd.uniform(0.35, 0.7), (rnd.uniform(-0.12, 0.12), 0, rnd.uniform(-0.12, 0.12)), "Grass",
              lean=(rnd.uniform(10, 30), a, 0))


def tall_grass():
    """Broomsedge: knee-to-waist-high pale grass at field edges and ditches."""
    rnd = random.Random(7)
    for i in range(10):
        a = i * 36 + rnd.uniform(-12, 12)
        blade(0.14, rnd.uniform(0.9, 1.5), (rnd.uniform(-0.25, 0.25), 0, rnd.uniform(-0.25, 0.25)), "Stalk",
              lean=(rnd.uniform(5, 22), a, 0))


def cattail():
    rnd = random.Random(8)
    for i in range(5):
        x, z = rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3)
        h = rnd.uniform(1.3, 1.8)
        cyl(0.015, h, (x, h / 2, z), "Grass", verts=4)
        cyl(0.05, 0.3, (x, h - 0.15, z), "Bark", verts=6)
    for i in range(6):
        blade(0.1, rnd.uniform(0.9, 1.5), (rnd.uniform(-0.3, 0.3), 0, rnd.uniform(-0.3, 0.3)), "Grass",
              lean=(rnd.uniform(5, 25), i * 60, 0))


def stump():
    rnd = random.Random(9)
    cone(0.5, 0.42, 0.55, (0, 0, 0), "Bark", verts=8)
    cyl(0.4, 0.02, (0, 0.56, 0), "Wood", verts=8)
    for i in range(4):
        cone(0.16, 0.02, 0.8, (0, 0.15, 0), "Bark", verts=4, rot=(78, i * 90 + rnd.uniform(-20, 20), 0))


def rock():
    blob(0.6, (0, 0.2, 0), "Rock", scale=(1.2, 0.65, 0.9), seed=60, flat_bottom=True)


def rock_big():
    blob(1.5, (0, 0.5, 0), "Rock", scale=(1.3, 0.7, 1.0), seed=61, flat_bottom=True)
    blob(0.8, (1.4, 0.25, 0.6), "Rock", scale=(1.0, 0.6, 0.9), seed=62, flat_bottom=True)


def cotton_plant():
    """A cotton plant at picking time: knee-high, dark leaves, white bolls.
    Rows of these turn a field into dotted white lines in the moonlight."""
    rnd = random.Random(10)
    cyl(0.03, 0.8, (0, 0.4, 0), "Stalk", verts=4)
    for i, (x, y, z) in enumerate([(0.15, 0.55, 0.05), (-0.12, 0.7, -0.1), (0.02, 0.85, 0.12)]):
        blob(0.24, (x, y, z), "Leaf2", scale=(1, 0.7, 1), subdiv=0, jitter=0.1, seed=70 + i)
    for i in range(7):
        a = rnd.uniform(0, math.tau)
        rr = rnd.uniform(0.15, 0.3)
        blob(0.085, (math.cos(a) * rr, rnd.uniform(0.45, 0.98), math.sin(a) * rr), "Cotton", subdiv=0, jitter=0.15, seed=80 + i)


def cotton_plant_lo():
    """The cheap cotton plant for whole fields (Night 2): ~150 triangles.
    Mostly white bolls on a thin stalk, so a field reads as cotton, not rocks."""
    rnd = random.Random(12)
    cyl(0.025, 0.75, (0, 0.375, 0), "Stalk", verts=3)
    blob(0.22, (0, 0.5, 0), "Leaf2", scale=(1.2, 0.6, 1.2), subdiv=0, jitter=0.12, seed=75)
    for i in range(6):
        a = i * 1.05 + rnd.uniform(-0.25, 0.25)
        rr = rnd.uniform(0.12, 0.26)
        blob(0.115, (math.cos(a) * rr, rnd.uniform(0.62, 1.0), math.sin(a) * rr), "Cotton", subdiv=0, jitter=0.15, seed=85 + i)


def corn_stalk():
    rnd = random.Random(11)
    cyl(0.035, 2.3, (0, 1.15, 0), "Stalk", verts=5)
    for i in range(7):
        y = 0.4 + i * 0.27
        blade(0.14, rnd.uniform(0.8, 1.1), (0, y, 0), "Leaf2", lean=(rnd.uniform(45, 70), i * 137, 0))
    for i in range(4):
        blade(0.04, 0.45, (0, 2.25, 0), "Stalk", lean=(25, i * 90 + 20, 0))
    cone(0.06, 0.03, 0.35, (0.05, 1.1, 0), "Stalk", verts=5, rot=(25, 90, 0))


def kudzu_mound():
    """Kudzu over a hidden shed or a car: a big soft lump."""
    blob(2.2, (0, 1.0, 0), "Kudzu", scale=(1.5, 0.75, 1.2), subdiv=2, jitter=0.12, seed=90, flat_bottom=True)
    for i, (x, y, z, r) in enumerate([(1.8, 0.5, 0.8, 1.2), (-2.0, 0.6, -0.5, 1.3), (0.4, 0.4, 2.0, 1.0)]):
        blob(r, (x, y, z), "Kudzu", scale=(1, 0.7, 1), seed=91 + i, flat_bottom=True)


def kudzu_figure():
    """Kudzu over a fence post or a dead sapling - about a man's height, with
    a head and shoulders if you look too long. In a game about people who
    are not people, these stand at the edge of the light and make you check."""
    blob(0.55, (0, 0.6, 0), "Kudzu", scale=(1.3, 1.1, 1.1), seed=100, flat_bottom=True)
    blob(0.42, (0, 1.45, 0), "Kudzu", scale=(1.1, 1.6, 0.9), seed=101)
    blob(0.3, (-0.38, 2.1, 0), "Kudzu", scale=(1.0, 0.8, 0.9), seed=102)
    blob(0.3, (0.38, 2.05, 0.05), "Kudzu", scale=(1.0, 0.8, 0.9), seed=103)
    blob(0.26, (0.05, 2.5, 0), "Kudzu", scale=(0.9, 1.1, 0.9), seed=104)
    blob(0.2, (0.62, 1.7, 0.1), "Kudzu", scale=(0.7, 1.4, 0.7), seed=105)


def kudzu_giant():
    """Kudzu that has eaten a whole dead tree: a hunched green giant."""
    blob(1.8, (0, 1.4, 0), "Kudzu", scale=(1.2, 0.9, 1.1), subdiv=2, jitter=0.12, seed=110, flat_bottom=True)
    blob(1.2, (0.2, 3.8, 0), "Kudzu", scale=(1.0, 1.6, 0.9), seed=111)
    blob(1.0, (0.4, 6.0, 0.2), "Kudzu", scale=(1.1, 1.0, 1.0), seed=112)
    blob(0.8, (-1.4, 5.0, 0), "Kudzu", scale=(0.8, 1.6, 0.8), seed=113)
    blob(0.7, (1.9, 4.6, 0.3), "Kudzu", scale=(0.7, 1.9, 0.7), seed=114)
    blob(0.6, (2.2, 2.8, 0.4), "Kudzu", scale=(0.6, 1.4, 0.6), seed=115)


PIECES = [
    pine_loblolly, pine_young, oak_moss, magnolia, pecan, dead_tree,
    shrub, hedge, grass_tuft, tall_grass, cattail, stump, rock, rock_big,
    cotton_plant, cotton_plant_lo, corn_stalk, kudzu_mound, kudzu_figure, kudzu_giant,
]
