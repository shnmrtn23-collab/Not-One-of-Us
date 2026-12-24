"""Build and export the Cotton Hollow kit (buildings and props from
kit_cotton_hollow.py, plants and rocks from kit_plants.py).

From Blender's Python console or the blender-lab MCP:
    import sys; sys.path.insert(0, r"<repo>/art/blender")
    import build_kit; build_kit.run()                 # everything
    build_kit.run(only=["wall_storefront"])           # one piece
From a shell with the bpy module (pip install bpy):
    python art/blender/build_kit.py [piece ...]
Exports go to <repo>/models/kit/<piece>.glb. run() starts each piece from
an empty scene - don't run it in a .blend you care about without saving.
"""
import importlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "models", "kit"))


def run(only=None):
    import kit_lib
    import kit_cotton_hollow
    import kit_plants
    import kit_vehicles
    import kit_farm
    import kit_landmarks
    import kit_fair
    import kit_props
    importlib.reload(kit_lib)
    importlib.reload(kit_cotton_hollow)
    importlib.reload(kit_plants)
    importlib.reload(kit_vehicles)
    importlib.reload(kit_farm)
    importlib.reload(kit_landmarks)
    importlib.reload(kit_fair)
    importlib.reload(kit_props)
    report = []
    for fn in kit_cotton_hollow.PIECES + kit_plants.PIECES + kit_vehicles.PIECES + kit_farm.PIECES + kit_landmarks.PIECES + kit_fair.PIECES + kit_props.PIECES:
        name = fn.__name__
        if only and name not in only:
            continue
        kit_lib.reset()
        fn()
        ob = kit_lib.bake(name)
        tris = kit_lib.tri_count(ob)
        kit_lib.export(ob, os.path.join(OUT, name + ".glb"))
        report.append((name, tris))
        print("kit: %-20s %6d tris" % (name, tris))
    return report


if __name__ == "__main__":
    run(sys.argv[1:] or None)
