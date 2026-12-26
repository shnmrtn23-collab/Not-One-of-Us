"""Builds the Not One of Us ComfyUI workflows from Shaun's own MOSS batch
template (one MOSS text-to-image subgraph + SaveImage per picture).

    python make_workflows.py <template.json> <pixal3d.json> <out_dir>

Prompts live here so they stay in the repo; the art bible explains them.
"""
import copy
import json
import os
import sys

STYLE = ("Full-body 3D game character reference image of a single character, standing in a relaxed A-pose "
         "facing the camera, arms held slightly away from the body, hands open and empty, feet shoulder width "
         "apart, the whole figure centred and in frame from head to toe. Stylized realistic proportions with "
         "clean simple shapes and a strong readable silhouette, matte fabric and skin, muted desaturated 1956 "
         "small-town Georgia colours. Plain flat light grey studio background, soft even front lighting, no "
         "cast shadows. ")
NEG = ("nsfw, worst quality, bad anatomy, extra limbs, extra fingers, deformed hands, multiple characters, "
       "cropped, cut off feet, side view, back view, dynamic pose, action pose, holding objects, background "
       "scenery, room, dramatic lighting, rim light, harsh shadows, black and white, monochrome, text, "
       "watermark, jpeg artifact, blood, gore")
TURN = (" This person has turned into an alien pod creature still wearing the same clothes: the face is split "
        "vertically down the middle like a cracked seed pod, pale fibrous seed pulp inside the split, two small "
        "glowing white eyes, grey waxy skin, slightly hunched posture, the clothes dusted with white seed "
        "fluff. Uncanny, not gory, no blood.")

TOWNSFOLK = [
    ("farmer", 7101, "A weathered Southern farmer in his forties with a sun-browned face, a crisp white work shirt "
     "with sleeves rolled to the elbow, dark blue denim bib overalls, a wide-brimmed straw hat and worn brown leather boots."),
    ("banker", 7201, "A neat small-town banker in his fifties with a thin moustache and slicked grey hair, a charcoal "
     "three-piece wool suit with a pocket square and watch chain, a grey fedora and polished black oxford shoes."),
    ("church_lady", 7301, "An older church lady in her sixties with set silver curls, a cream long wool coat buttoned "
     "to the collar, a small navy pillbox hat, white cotton gloves, a black handbag hooked over one forearm and sensible low heels."),
    ("mill_hand", 7401, "A young cotton mill worker woman in her twenties with her hair tied up in a scarf, faded grey "
     "cotton coveralls, a flat cap, canvas work gloves and boots, tufts of white cotton lint caught on her clothes."),
]
NAMED = [
    ("gus", 8101, False, "A stocky middle-aged Southern farmer in his fifties, broad shoulders and a little belly, a "
     "weathered friendly face with grey stubble, a faded green feed-store cap, a light blue chambray work shirt with "
     "rolled sleeves, brown canvas work trousers held up by suspenders and scuffed leather boots."),
    ("dr_cross", 8201, False, "A tall lean scientist in his forties with a sharp tired face, black horn-rimmed glasses, "
     "neatly combed dark hair greying at the temples, a long white lab coat over a grey suit and thin dark tie, pens in "
     "the breast pocket and polished black shoes."),
    ("mabel", 8301, True, "A friendly small-town diner waitress in her thirties with auburn hair in a neat bun, a pale "
     "mint waitress dress with short sleeves and a white collar, a crisp white apron with an order pad in the pocket, "
     "a small name tag and white canvas shoes."),
    ("pastor", 8401, True, "A small-town Baptist pastor in his sixties with a kind serious face and silver hair, a "
     "plain black suit with a white clerical collar and black shoes."),
    ("stationmaster", 8501, True, "A portly railroad stationmaster in his fifties with a bushy grey moustache, a navy "
     "blue peaked railroad cap, a white shirt under a dark navy vest with brass buttons and a pocket watch chain, and dark trousers."),
    ("deputy", 8601, True, "A young sheriff's deputy in his twenties, clean-shaven, a tan uniform shirt with a star "
     "badge and shoulder patches, dark brown trousers, a brown leather duty belt with a holster and a wide-brim campaign hat."),
]
CREATURES = [
    ("pod_hound", 9101, 1216, 832, "Side-view creature concept of a single lean hound made of dried seed pod husk and "
     "fibrous plant matter, visible ribs like split husk, a jaw split vertically down the middle, small glowing white "
     "eyes, long thin legs, standing in profile facing right, the whole animal in frame. Plain flat light grey studio "
     "background, soft even lighting, no cast shadows, matte stylized realistic 3D game creature."),
    ("robot_sentinel", 9201, 832, 1216, "Front-view concept of a single towering 1950s science-fiction robot, smooth "
     "riveted dark iron plates, a featureless helmet head with one narrow horizontal visor slit glowing faintly, massive "
     "square shoulders, long heavy arms, columnar legs, retro atomic-age design, standing straight and facing the "
     "camera, the whole robot in frame. Plain flat light grey studio background, soft even lighting, no cast shadows."),
]
FRAMES = [
    ("night1_meteor_field", "a cotton field at night under a meteor shower, a split-rail fence and a farmhouse with one lit window, a glowing seed pod cracked open between the cotton rows"),
    ("night3_creek", "a flat-bottomed johnboat on a dark creek under a covered wooden bridge, cypress trees hung with moss, pale figures standing too still on the bank"),
    ("night5_main_street", "a small Georgia town main street at night, brick storefronts with striped awnings, street lamps making pools of light, townspeople walking too calmly, a glowing seed pod in the gutter"),
    ("night6_mill", "the inside of a cotton mill at night, rows of spinning frames, cocoon-like pods hanging from the rafters, moonlight through tall windows"),
    ("night7_fair", "a county fair midway at night with a ferris wheel and string lights, a crowd walking slowly north toward the lights"),
    ("night8_bunker", "a Civil Defense fallout shelter under a courthouse, concrete walls, a yellow-and-black fallout sign, bunk beds, a heavy steel blast door ajar"),
    ("night9_mothership", "inside a flying saucer, a long corridor of glass copy tubes each holding a sleeping townsperson, cold light from the floor"),
]
FRAME_STYLE = ("Black and white film still from a 1956 science fiction thriller: {}. High contrast noir lighting, "
               "deep shadows, fog, 35mm film grain, wide cinematic composition.")
FRAME_NEG = "colour, nsfw, worst quality, text, watermark, jpeg artifact, blood, gore, modern cars, modern clothes"


# --- 06 Re-runs (Dec 24): the takes whose arms came out pinned to the body, the two
# half-turned faces, and a sturdier hound. Same seeds as the take picked, so the person
# stays the same; take B tries a second seed. POSE spells the A-pose out harder than
# STYLE did, and POSE_NEG bans what MOSS did instead.
POSE = (" IMPORTANT POSE: classic 3D-modelling A-pose. Both arms straight and angled down and out about forty-five "
        "degrees from the body, a wide clear gap of grey background visible between each arm and the torso, hands "
        "open with fingers relaxed and well away from the hips, nothing held in the hands.")
POSE_NEG = ", arms at sides, arms touching body, hands on hips, hands in pockets, hands touching legs, holding bag, handbag, purse, crossed arms"
FULL_TURN = (" This person has fully turned into an alien pod creature still wearing the same clothes: the ENTIRE head "
             "is now a smooth grey waxy seed pod head with no human face left, split vertically down the middle, pale "
             "fibrous seed pulp inside the split, two small glowing white eyes, the clothes dusted with white seed fluff. "
             "Uncanny, not gory, no blood.")
RERUN = [  # name, description source, seed kept, turned too
    ("banker", 7201, True), ("church_lady", 7301, True), ("farmer", 7101, True),
    ("deputy", 8601, True), ("pastor", 8401, True), ("stationmaster", 8502, True),
    ("dr_cross", 8201, False), ("dr_cross_copy", 8202, False),
]
HOUND2 = ("Side-view creature concept of a single sturdy hound made of dried seed pod husk and fibrous plant matter, "
          "a thick muscular body like a bulldog crossed with a greyhound, THICK solid legs, chunky ribs like split "
          "husk, a few large smooth husk plates instead of thin spikes, a jaw split vertically down the middle, small "
          "glowing white eyes, standing in profile facing right, the whole animal in frame. Plain flat light grey studio "
          "background, soft even lighting, no cast shadows, matte stylized realistic 3D game creature, simple chunky shapes.")


# --- 07 June (Dec 25): Gus's wife, and the copy waiting for him on Night 9. The copy
# shares the real June's seed so it comes out as the same woman; only the prompt's last
# sentence differs. Pick the take (A or B) where the two match best, then run both to 3D.
JUNE = ("A warm, sturdy Southern farm wife in her early fifties with a kind lined face, soft brown hair streaked with "
        "grey pinned up in a neat bun, a faded blue cotton print dress with a small floral pattern and a white collar, "
        "a dark navy knit cardigan over it, plain low-heeled brown shoes, no jewellery but a thin wedding band.")
JUNE_COPY = (" Something is subtly wrong: a fixed slightly-too-wide smile, an unblinking stare, and every hair and fold "
             "of cloth a little too perfect.")

# --- 08 Creatures still made of boxes. Image-to-3D gives the body; the parts that move or
# get shot (sacs, lids, domes, wings) stay as code-driven pieces on top, like the robot's visor.
CREATURE_STYLE = (" Three-quarter front view, the whole creature in frame, plain flat light grey studio background, "
                  "soft even lighting, no cast shadows, matte stylized realistic 3D game creature, simple chunky readable shapes.")
CREATURES2 = [  # name, seed, w, h, description
    ("caller", 9301, 1024, 1024, "A single alien pod plant rooted in the ground, a squat grey waxy husk body the size of a "
     "man, a huge pale translucent throat sac swelling on its front like a bullfrog's, small glowing white eyes, short "
     "fibrous root legs spread over the dirt."),
    ("spore_pod", 9401, 1024, 1024, "A single fat alien seed pod plant gripping a ledge with fibrous roots, a swollen grey "
     "waxy body like a giant gourd, a glowing spore sac bulging out of its top, a puckered mouth vent on the front, no face."),
    ("pod_crow", 9501, 1216, 832, "A single crow made of dried seed pod husk and black fibrous feathers, a split husk beak, "
     "one small glowing white eye, wings half spread, seen from the side."),
    ("pod_hulk", 9601, 832, 1216, "A huge hunched alien pod brute made of several pod people grown together into one "
     "mass, grey waxy skin, scraps of different 1950s clothes stretched over it (a farmer's overalls, a suit sleeve, a "
     "cardigan), three split pod heads with glowing white eyes, long heavy arms, standing facing the camera."),
    ("pod_mother", 9701, 1024, 1024, "A colossal alien pod plant growing out of a round iron vat, a towering grey waxy "
     "husk trunk with a crown of thick curling leaves, three large glowing spore sacs ringing the crown at left, top and "
     "right, roots spilling over the vat's rim, no face."),
    ("scout_saucer", 9801, 1216, 832, "A small 1950s flying saucer about two metres wide, polished silver metal disc with "
     "riveted panel lines, a clear glass dome on top with a faint glow inside, a ring of small lights round the rim, "
     "a glowing emitter under its belly, retro atomic-age design, seen from slightly above."),
    ("overseer", 9901, 1024, 1024, "A giant alien eye hanging from cables and fibrous tendrils, an armoured grey shell "
     "of overlapping plates around it like eyelids, a huge glowing pale iris, retro 1950s science-fiction design."),
]


# Picked Dec 25 (take, model name): June pair A (closest match), and the creatures.
PICKS_3D = [
    ("june_a", "june"), ("june_copy_a", "june_copy"),
    ("pod_hulk_a", "pod_hulk"), ("caller_a", "caller"), ("spore_pod_b", "spore_pod"),
    ("pod_crow_a", "pod_crow"), ("scout_saucer_a", "scout_saucer"),
    ("pod_mother_b", "pod_mother"), ("overseer_a", "overseer"),
]


def build(template, title, items, note):
    """items: list of (prefix, prompt, negative, width, height, seed)."""
    w = copy.deepcopy(template)
    keep = [n for n in w["nodes"] if n["type"] == "MarkdownNote"]
    sub = next(n for n in w["nodes"] if n["type"] not in ("MarkdownNote", "SaveImage"))
    save = next(n for n in w["nodes"] if n["type"] == "SaveImage")
    nodes = []
    for i, n in enumerate(keep):
        n["pos"] = [-1400, 100 + i * 500]
        nodes.append(n)
    nid, lid = 1000, 2000
    links = []
    nodes.append({"id": nid, "type": "MarkdownNote", "pos": [-900, 100], "size": [700, 600], "flags": {},
                  "order": 0, "mode": 0, "inputs": [], "outputs": [], "title": "Not One of Us",
                  "properties": {}, "widgets_values": [note]})
    nid += 1
    cols = 4
    for k, (prefix, prompt, neg, wd, ht, seed) in enumerate(items):
        x = 100 + (k % cols) * 620
        y = 100 + (k // cols) * 1500
        s = copy.deepcopy(sub)
        s["id"] = nid
        s["pos"] = [x, y]
        s["title"] = prefix
        s["order"] = 10 + k * 2
        wv = s["widgets_values"]
        wv[0], wv[3], wv[4], wv[5], wv[6] = prompt, neg, wd, ht, seed
        named = s.get("widgets_values_named", {})
        named.update({"value": prompt, "text": neg, "width": wd, "height": ht, "seed": seed})
        s["outputs"][0]["links"] = [lid]
        sv = copy.deepcopy(save)
        sv["id"] = nid + 1
        sv["pos"] = [x, y + 720]
        sv["order"] = 11 + k * 2
        sv["inputs"][0]["link"] = lid
        sv["widgets_values"] = ["notoneofus/" + prefix]
        sv.setdefault("widgets_values_named", {})["filename_prefix"] = "notoneofus/" + prefix
        links.append([lid, nid, 0, nid + 1, 0, "IMAGE"])
        nodes += [s, sv]
        nid += 2
        lid += 1
    w["nodes"] = nodes
    w["links"] = links
    w["groups"] = []
    w["last_node_id"] = nid
    w["last_link_id"] = lid
    w["id"] = "not-one-of-us-" + title.lower().replace(" ", "-")
    return w


def main(tpl_path, p3d_path, out):
    tpl = json.load(open(tpl_path, encoding="utf-8"))
    os.makedirs(out, exist_ok=True)
    head = ("Not One of Us - {}\n\nPress **Run**. Pictures save to `output/notoneofus/`.\n\n"
            "- Same seed = same person. Change a seed only on the one you want to reroll.\n"
            "- Prompts follow the art bible; the style text is shared so the cast matches.\n"
            "- MOSS can't take reference images, so consistency comes from that shared text and fixed seeds.\n")
    # 01 Townsfolk: two normal takes + one turned (same seed as take 1) each.
    items = []
    for name, seed, desc in TOWNSFOLK:
        items.append((name + "_normal_a", STYLE + desc, NEG, 832, 1216, seed))
        items.append((name + "_normal_b", STYLE + desc, NEG, 832, 1216, seed + 1))
        items.append((name + "_turned", STYLE + desc + TURN, NEG, 832, 1216, seed))
    json.dump(build(tpl, "Townsfolk", items, head.format("01 Townsfolk bases (normal + turned)") +
                    "\nFour bases for crowds. The turned one shares take A's seed, so it comes out close to it."),
              open(os.path.join(out, "01 Townsfolk (normal + turned).json"), "w", encoding="utf-8"), indent=1)
    items = []
    for name, seed, turned, desc in NAMED:
        items.append((name + "_a", STYLE + desc, NEG, 832, 1216, seed))
        items.append((name + "_b", STYLE + desc, NEG, 832, 1216, seed + 1))
        if turned:
            items.append((name + "_turned", STYLE + desc + TURN, NEG, 832, 1216, seed))
    json.dump(build(tpl, "Named cast", items, head.format("02 Named cast") +
                    "\nGus and Dr. Cross never turn. Mabel, the pastor, the stationmaster and the deputy each get a pod version."),
              open(os.path.join(out, "02 Named cast.json"), "w", encoding="utf-8"), indent=1)
    items = []
    for name, seed, wd, ht, desc in CREATURES:
        items.append((name + "_a", desc, NEG.replace("side view, ", ""), wd, ht, seed))
        items.append((name + "_b", desc, NEG.replace("side view, ", ""), wd, ht, seed + 1))
    json.dump(build(tpl, "Creatures", items, head.format("03 Pod hound and robot concepts") +
                    "\nThe hound can go through image-to-3D. The robot is a concept for modelling by hand in Blender."),
              open(os.path.join(out, "03 Pod hound and robot.json"), "w", encoding="utf-8"), indent=1)
    items = [(name, FRAME_STYLE.format(desc), FRAME_NEG, 1536, 864, 9900 + i) for i, (name, desc) in enumerate(FRAMES)]
    json.dump(build(tpl, "Style frames", items, head.format("04 Night style frames") +
                    "\nMood paintings for each night (16:9). Use them to judge the look, for the title screen, or as story-scene art."),
              open(os.path.join(out, "04 Night style frames.json"), "w", encoding="utf-8"), indent=1)
    desc = {n: d for n, _, d in TOWNSFOLK}
    desc.update({n: d for n, _, _, d in NAMED})
    desc["church_lady"] = desc["church_lady"].replace(", a black handbag hooked over one forearm", "")
    desc["dr_cross_copy"] = desc["dr_cross"] + " Something is subtly wrong: a fixed slightly-too-wide smile and an unblinking stare."
    items = []
    for name, seed, turned in RERUN:
        items.append((name + "_pose_a", STYLE + desc[name] + POSE, NEG + POSE_NEG, 832, 1216, seed))
        items.append((name + "_pose_b", STYLE + desc[name] + POSE, NEG + POSE_NEG, 832, 1216, seed + 20))
        if turned:
            items.append((name + "_turned_pose", STYLE + desc[name] + FULL_TURN + POSE, NEG + POSE_NEG, 832, 1216, seed))
    items.append(("pod_hound_sturdy_a", HOUND2, NEG.replace("side view, ", "") + ", thin legs, spindly, spikes, fur", 1216, 832, 9102))
    items.append(("pod_hound_sturdy_b", HOUND2, NEG.replace("side view, ", "") + ", thin legs, spindly, spikes, fur", 1216, 832, 9122))
    json.dump(build(tpl, "Re-runs", items, head.format("06 Re-runs for 3D") +
                    "\nRe-takes in a proper A-pose (arms away from the body, hands empty) so image-to-3D doesn't fuse the arms "
                    "to the torso. Turned takes have the full pod head. Pick A or B for each; the hound is thicker-legged.\n\n"
                    "Already keepers, no need to re-run: gus_a, mabel_a, mabel_turned, mill_hand_normal_b, mill_hand_turned, robot_sentinel_a."),
              open(os.path.join(out, "06 Re-runs for 3D.json"), "w", encoding="utf-8"), indent=1)
    # 07 June: real and copy, same seed each, so they come out as the same woman.
    items = []
    for tag, seed in (("a", 8701), ("b", 8721)):
        items.append(("june_" + tag, STYLE + JUNE + POSE, NEG + POSE_NEG, 832, 1216, seed))
        items.append(("june_copy_" + tag, STYLE + JUNE + JUNE_COPY + POSE, NEG + POSE_NEG, 832, 1216, seed))
    json.dump(build(tpl, "June", items, head.format("07 June (real and copy)") +
                    "\nGus's wife. The copy shares the real June's seed so they look like the same woman - only the smile and "
                    "the stare should be off. Pick the take (A or B) where the pair match best, then run both through image-to-3D."),
              open(os.path.join(out, "07 June (real and copy).json"), "w", encoding="utf-8"), indent=1)
    # 08 Creatures still made of boxes.
    items = []
    for name, seed, wd, ht, desc in CREATURES2:
        items.append((name + "_a", desc + CREATURE_STYLE, NEG.replace("side view, ", ""), wd, ht, seed))
        items.append((name + "_b", desc + CREATURE_STYLE, NEG.replace("side view, ", ""), wd, ht, seed + 20))
    json.dump(build(tpl, "Creatures 2", items, head.format("08 Creatures still made of boxes") +
                    "\nOptional, after June. Two takes each. Image-to-3D gives the body; the parts that move or get shot "
                    "(sacs, lids, the saucer dome) stay as game pieces on top. Most worth doing: pod hulk, caller, spore pod."),
              open(os.path.join(out, "08 Creatures 2.json"), "w", encoding="utf-8"), indent=1)
    # 05 Image to 3D: Shaun's Pixal3D workflow pointed at the farmer, saving into 3d/notoneofus.
    p3d = json.load(open(p3d_path, encoding="utf-8"))
    for n in p3d["nodes"]:
        if n["type"] == "LoadImage":
            n["widgets_values"][0] = "notoneofus/farmer_normal_a_00001_.png [output]"
        if n["type"] == "Save3DAdvanced":
            n["widgets_values"][0] = "3d/notoneofus/farmer"
    p3d["nodes"].append({"id": 900, "type": "MarkdownNote", "pos": [-1600, -400], "size": [600, 420], "flags": {},
                         "order": 0, "mode": 0, "inputs": [], "outputs": [], "title": "Not One of Us",
                         "properties": {}, "widgets_values": [
                             "Not One of Us - 05 Image to 3D\n\n1. Run **01 Townsfolk** first.\n2. In **Load Image**, pick the take you like "
                             "(it starts on `farmer_normal_a`).\n3. Run. The mesh saves to `output/3d/notoneofus/`.\n4. Do the turned take "
                             "next with the same settings, then follow the checklist in the art bible (Blender cleanup, rig, export).\n\n"
                             "Pixal3D is on by default; flip the switch to try TRELLIS.2 if a back comes out mushy."]})
    p3d["last_node_id"] = max(p3d.get("last_node_id", 0), 900)
    json.dump(p3d, open(os.path.join(out, "05 Image to 3D (character).json"), "w", encoding="utf-8"), indent=1)
    # 09 To 3D: one ready-to-run copy of 05 per picked take (Dec 25 picks from 07 and 08).
    sub = os.path.join(out, "09 To 3D")
    os.makedirs(sub, exist_ok=True)
    for i, (take, name) in enumerate(PICKS_3D, 1):
        w = json.loads(json.dumps(p3d))
        for n in w["nodes"]:
            if n["type"] == "LoadImage":
                n["widgets_values"][0] = "notoneofus/%s_00001_.png [output]" % take
            if n["type"] == "Save3DAdvanced":
                n["widgets_values"][0] = "3d/notoneofus/" + name
            if n.get("id") == 900:
                n["widgets_values"][0] = ("Not One of Us - 09 To 3D: **%s**\n\nAlready pointed at `%s`. Just press Run.\n"
                                          "Then open the next numbered file in this folder." % (name, take))
        json.dump(w, open(os.path.join(sub, "%02d %s.json" % (i, name)), "w", encoding="utf-8"), indent=1)
    print("ok", sorted(os.listdir(out)))


if __name__ == "__main__":
    main(*sys.argv[1:4])
