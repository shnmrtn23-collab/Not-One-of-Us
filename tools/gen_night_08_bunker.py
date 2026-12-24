"""Generates scenes/night_08.tscn: NIGHT 8 - THE BUNKER.
Dr. Cross is in the Civil Defense shelter under the courthouse with forty
survivors - and something's in the vents. The square, down the stairs,
the corridor, the bunk room (not everyone in there is still folks), the
generator hall, the vault: hold the hall while the survivors run, seal the
door, and out the emergency exit to the road to Hatcher's airfield."""
import sys
from reel_kit import *
import land

r = Reel("Night08", title="NIGHT 8: THE BUNKER", subtitle="CAPACITY 200",
         end_line="END OF NIGHT 8 - NEXT: THE MOTHERSHIP", next_reel="res://scenes/night_09.tscn", music="m_bunker")
r.ground = dict(color=(0.22, 0.22, 0.21), size=(500, 600), center=(40, 0, -150))
F = -8.0
EY = F + 2.2  # eye height on the shelter floor
P = Curve([(0, Y, 20), (0, Y, -10), (0, Y, -26), (0, -1.0, -36), (0, EY, -50), (0, EY, -70), (0, EY, -98),
           (6, EY, -108), (18, EY, -112), (30, EY, -112), (38, EY, -118), (40, EY, -130), (40, EY, -158),
           (40, EY, -172), (42, EY, -179), (50, EY, -181), (60, EY - 0.3, -181), (80, -1.5, -181), (95, Y, -181), (108, Y, -181)])
r.path = P
D = lambda x, y, z: P.d_of((x, y, z))
NO = dict(radio=False)

# --- The courthouse square. ---------------------------------------------------
r.say(0.5, CROSS, "Gus, I'm in the Civil Defense shelter under the courthouse. Forty people down here - and something's scratching in the vents.", max_wait=20)
r.say(0.5, GUS, "Since when do you call me Augustus? ...Hang on, Doc. We're comin'.", max_wait=20)
d1 = D(0, Y, -6)
r.stop(d1, 1, hold=3)
r.say(d1, GUS, "They're all over the square!", 0.4, max_wait=6)
for (x, z, dl) in [(-6, -20, 0.0), (5, -22, 0.8), (-3, -26, 1.8), (7, -18, 2.6)]:
    r.sp(1, (x, 0, z), dl)
r.sp(1, (2, 0, -24), 1.2, "shield")
for i in range(4):
    r.sp(1, (-8 + i * 5, 4.5, -30), 3.0 + i * 0.4, "crow")
r.say(D(0, Y, -22), GUS, "Fallout shelter... watch your step, friend.", max_wait=14)
r.speed_at(D(0, Y, -24), 3.0)

# --- The corridor. ----------------------------------------------------------------
r.spawn(D(0, EY, -52), 2)
for (z, dl) in [(-70, 0.0), (-92, 0.0)]:
    r.sp(2, (0, F + 4.2, z), dl, "dropper")
for (x, z, dl) in [(-2, -78, 0.5), (2, -84, 1.5), (0, -96, 2.5)]:
    r.sp(2, (x, F, z), dl)

# --- The bunk room. -----------------------------------------------------------------
db = D(18, EY, -112)
r.stop(db, 3, hold=4)
r.say(db, CROSS, "Gus, some of these folks came in last night... I'm not sure they're all still folks.", 0.4, max_wait=8)
r.say(db, GUS, "That's June's coat on that bunk... She was here.", 5.0, max_wait=10)
r.sp(3, (28, F, -110), 1.0, folk=True, chaser="grunt", gap=3.0, side=-1.0)
r.sp(3, (31, F, -115), 3.5, folk=True, side=1.0)
r.sp(3, (30, F, -113), 6.0, impostor=True)
r.sp(3, (32, F, -108), 2.0, "shield")
for (x, z, dl) in [(26, -116, 0.5), (33, -111, 4.5)]:
    r.sp(3, (x, F, z), dl)
r.sp(3, (20, F + 4.2, -112), 0.0, "dropper")

# --- The generator hall. ---------------------------------------------------------
dg = D(40, EY, -128)
r.look(dg, "GenLook")
r.stop(dg, 4, hold=4)
r.say(dg, GUS, "Generator room. Somethin' big's down there.", 0.5, max_wait=5)
r.call(dg, "Diesel", "start_hint")
r.look_reset(dg + 0.5)
r.sp(4, (40, F, -148), 0.8, "caller")
for (x, z, dl) in [(38, -140, 1.5), (43, -144, 3.0)]:
    r.sp(4, (x, F, z), dl, "splitter")
for (x, z, dl) in [(36, -142, 2.0), (44, -146, 3.5)]:
    r.sp(4, (x, F, z), dl)
r.sp(4, (40, F + 4.2, -140), 0.0, "dropper")
r.call(dg + 2, ".", "drop_speed_loader")

# --- The vault: hold the hall while they run. ------------------------------------
dv = D(40, EY, -171)
r.look(dv, "VaultLook")
r.stop(dv, 5, hold=10)
r.call(dv, "Vault", "open", delay=1.0)
r.say(dv, CROSS, "Gus! Thank the Lord! Everybody out - go, go, go!", 2.5, **NO, max_wait=6)
r.ev(dv, "LOOK_AT", delay="9.0", look_target='NodePath("../../LookTargets/HallLook")')
r.say(dv, GUS, "They're comin' down the hall behind us!", 9.5, max_wait=4)
r.ev(dv, "LOOK_AT", delay="21.0", look_target='NodePath("../../LookTargets/VaultLook")')
r.ev(dv, "LOOK_AT", delay="25.0", look_target='NodePath("../../LookTargets/HallLook")')
for i, (x, dl) in enumerate([(38, 3.0), (42, 4.5), (40, 6.0), (39, 16.0), (41, 17.5), (40, 19.0)]):
    r.sp(5, (x, F, -186), dl, folk=True, side=-1.0 if i % 2 == 0 else 1.0)
r.sp(5, (40, F, -186), 7.5, impostor=True)
r.sp(5, (41, F, -186), 18.5, impostor=True)
for (x, z, dl) in [(38, -150, 6.0), (42, -152, 7.0), (40, -148, 8.0), (37, -146, 10.0), (43, -150, 11.0)]:
    r.sp(5, (x, F, z), dl)
r.sp(5, (40, F, -146), 9.0, "splitter")
for (x, z, dl) in [(36, -150, 19.0), (44, -152, 20.0), (40, -146, 21.5), (38, -144, 23.0)]:
    r.sp(5, (x, F, z), dl, "hound")
r.sp(5, (40, F, -144), 24.0, "shield")
r.call(dv + 0.3, "Vault", "seal")
r.look_reset(dv + 0.5)
r.speed_at(dv + 0.5, 4.0)
r.say(D(55, EY, -181), CROSS, "This way - the emergency exit comes up by the airfield road.", **NO, max_wait=5)
r.call(P.total - 1.0, "Bunker", "finale")
r.ev(999, "END")

# --- Set dressing. -------------------------------------------------------------
r.node("Bunker", "res://scenery/bunker.gd", (0, 0, 0))
r.node("Vault", "res://scenery/blast_door.gd", (41, F, -189.6))
r.node("Diesel", "res://scenery/gas_pump.gd", (44, F, -137), ry=-90, props={"label_text": '"DIESEL"', "blast_radius": "7.0"})
r.node("Courthouse", "res://scenery/storefront.gd", (0, 0, -66), props={"sign_text": '"COUNTY COURTHOUSE"', "size": "Vector3(30, 11, 16)", "tone": "0.7", "awning": "false"})
for i, (x, z) in enumerate([(-18, -10), (18, -14), (-20, 10), (20, 6)]):
    r.node("Shop%d" % i, "res://scenery/storefront.gd", (x, 0, z), ry=90 if x < 0 else -90, props={"sign_text": '["HARDWARE", "BARBER", "FEED & SEED", "BANK"][i]'.replace('["HARDWARE", "BARBER", "FEED & SEED", "BANK"][i]', ['"HARDWARE"', '"BARBER"', '"FEED & SEED"', '"BANK"'][i])})
for i, x in enumerate([-8, 8]):
    r.node("Lamp%d" % i, "res://scenery/street_lamp.gd", (x, 0, -2), ry=90 if x < 0 else -90)
r.look_target("GenLook", (40, F + 1.5, -142))
r.look_target("VaultLook", (41, F + 1.8, -188))
r.look_target("HallLook", (40, F + 1.5, -140))

print("NIGHT 8 length %.1f  square %.1f bunks %.1f generator %.1f vault %.1f" % (P.total, d1, db, dg, dv))
# --- Town square and the woods past it (scenery/landscape.gd). -----------------
LAND = (land.woods(800, near=60, far=200, density=0.45)
        + land.scattered("magnolia", 810, 4, rect="Rect2(-30, -60, 60, 30)", clear=10.0)
        + land.scattered("oak_moss", 811, 5, rect="Rect2(-60, -120, 120, 60)", clear=16.0)
        + [{"piece": "hedge", "rect": "Rect2(-34, -40, 68, 20)", "count": 10, "clear": 6.0, "seed": 812}]
        + land.ground_cover(820, near=6, far=160, rocks=False)
        + land.street_props(840, 4, 130, offset=7.0))
r.landscape(LAND, life="town", seed_value=8, road=False, grass_color=land.color(*r.ground["color"]))
r.ambience = "amb_town"  # night bed (tools/make_ambience.py)
r.write(sys.argv[1])
