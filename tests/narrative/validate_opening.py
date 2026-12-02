"""Validate editorial graph and actual resource mapping, no runtime scene implementation."""
import json
import re
from pathlib import Path
from collections import deque

ROOT = Path(__file__).resolve().parents[2]
def read(path):
    return (ROOT / path).read_text(encoding="utf-8")
def load(path):
    return json.loads(read(path))
def require(ok, message):
    if not ok:
        raise AssertionError(message)

prefix = "content/narrative_drafts/opening/"
script = load(prefix + "OPENING_SCRIPT.json")
manifest = load(prefix + "ASSET_CUE_MANIFEST.json")
pixel = load("assets/pixel/manifest.json")
service = read("systems/onboarding/onboarding_service.gd")
bank = read("assets/audio/cue_bank.gd")
def constant(name):
    return json.loads(re.search(r"const " + name + r" := (\[[^\n]+\])", service).group(1))
obs = set(constant("OBSERVATION_IDS"))
require(obs == set(script["observations"]) == {"reflection","ticket","seat","timetable"}, "observation contract")
require(constant("PHASES") == ["identity","route_zero","intake","orientation","complete"], "phase contract")
nodes = {}
choices = set()
exits = set(script["exits"])
entries = {s["entry"] for s in script["scenes"]}
observed = {}
cue_ids = set(re.findall(r'^\s*"([a-z_]+)": \{"seconds":', bank, re.M))
require(cue_ids == {"street_ambience","bus_arrival","bus_anomaly","office_ambience","ui_confirm","opening_theme"}, "six audio IDs")
for scene in script["scenes"]:
    for node in scene["nodes"]:
        ident = node["id"]
        require(ident not in nodes and ident not in exits, "duplicate node " + ident)
        nodes[ident] = node
        require(set(node) <= {"id","kind","copy","next","choices","branches","observe_on_ack","cues"}, "unexpected executable field")
        require(set(node.get("cues", [])) <= cue_ids, "unknown cue at " + ident)
        if "observe_on_ack" in node:
            key = node["observe_on_ack"]
            require(key in obs and ident == "rz." + key and bool(node["copy"]), "observation source")
            require(key not in observed, "duplicate observation source")
            observed[key] = ident
        for choice in node.get("choices", []):
            require(choice["id"] not in choices, "duplicate choice " + choice["id"])
            choices.add(choice["id"])
            require(set(choice) <= {"id","label","target","requires_observation"}, "unexpected choice action")
            require(choice.get("requires_observation", "") in obs | {""}, "invalid observation condition")
            require(bool(choice["label"]), "unlabelled choice")
        for branch in node.get("branches", []):
            require(branch["condition"] in {"employed","unemployed"}, "unknown branch condition")
require(set(observed) == obs, "all four inspectable clues")
require(entries <= set(nodes), "invalid entry")
def edges(node, mask=None, employed=None):
    targets = [node["next"]] if "next" in node else []
    targets += [c["target"] for c in node.get("choices", []) if mask is None or not c.get("requires_observation") or c["requires_observation"] in mask]
    targets += [b["target"] for b in node.get("branches", []) if employed is None or (b["condition"] == "employed") == employed]
    return targets
for ident, node in nodes.items():
    targets = edges(node)
    require(targets and set(targets) <= set(nodes) | exits, "dead end or dangling target at " + ident)
def walk(roots, mask=None, employed=None):
    seen = set()
    pending = list(roots)
    while pending:
        ident = pending.pop()
        if ident in seen:
            continue
        seen.add(ident)
        if ident in nodes:
            pending.extend(edges(nodes[ident], mask, employed))
    return seen
error_entries = {"or.join_error","or.save_error"}
reachable = walk(entries | error_entries)
require(reachable == set(nodes) | exits, "unreachable nodes/exits " + str((set(nodes)|exits)-reachable))
for ident in nodes:
    require(walk([ident]) & exits, "no reachable exit " + ident)
# Traverse the actual route with acknowledgement-derived evidence state.
queue = deque([("rz.street", frozenset())])
seen = set()
outcomes = {}
while queue:
    ident, mask = queue.popleft()
    if (ident, mask) in seen:
        continue
    seen.add((ident, mask))
    if ident in exits:
        outcomes.setdefault(ident, set()).add(mask)
        continue
    node = nodes[ident]
    if "observe_on_ack" in node:
        mask = mask | {node["observe_on_ack"]}
    queue.extend((target, mask) for target in edges(node, mask))
require(len(outcomes["exit.route_proceed"]) == 16 and len(outcomes["exit.route_defer"]) == 16, "all optional evidence subsets allow contact or withdrawal")
require(frozenset() in outcomes["exit.defer"], "early withdrawal without observations")
for mask in outcomes["exit.route_proceed"]:
    available = walk(["in.start"], mask)
    require("exit.intake_complete" in available and "exit.defer" in available, "intake must be optional")
    for key in obs:
        require(("in." + key in available) == (key in mask), "intake evidence visibility " + key)
require("exit.join" in walk(["or.route"], set(), False) and "exit.defer" in walk(["or.route"], set(), False), "voluntary offer")
require("exit.join" not in walk(["or.route"], set(), True) and "exit.orientation_complete" in walk(["or.route"], set(), True), "employed re-entry skips offer")
for name in ["nessa","ivo","tamsin","anik","leda"]:
    require("or." + name in walk(["or.welcome"]), "missing orientation coworker")
require(exits == {"exit.defer","exit.route_proceed","exit.route_defer","exit.office_leave","exit.intake","exit.intake_complete","exit.join","exit.orientation_complete"}, "unexpected state exit")
for method in ["save_identity","complete_step","defer","resume","opt_in","get_status","next_scene_path"]:
    require(re.search(r"func " + method + r"\(", service), "missing service " + method)
require(not re.search(r"ITEM-TEST-|RULE-0[12]|give_item|discover_rule|grant_item", json.dumps(script)), "forbidden reward identifier/action")
assets = {a["id"]:a for a in pixel["assets"]}
require(len(assets) == len(pixel["assets"]) == 31, "asset IDs")
require(set(constant("APPEARANCE_IDS")) == {a for a in assets if a.startswith("PLAYER-")}, "appearance alignment")
mapped = set()
for request in manifest["art"]:
    ids = request["asset_ids"]
    require(set(ids) <= set(assets), "missing mapped asset " + request["id"])
    require(bool(request["equivalent"]) and (ids or request.get("fallback")), "missing equivalent " + request["id"])
    mapped.update(ids)
require(mapped == set(assets), "unmapped delivered asset " + str(set(assets)-mapped))
for a in assets.values():
    require(a["path"].startswith("res://") and (ROOT / a["path"][6:]).is_file(), "missing resource " + a["path"])
require({c["id"] for c in manifest["cues"]} == cue_ids and len(manifest["cues"]) == 6, "cue request coverage")
for cue in manifest["cues"]:
    line = next(l for l in bank.splitlines() if '"' + cue["id"] + '": {' in l)
    caption = json.loads(re.search(r'"caption": ("(?:[^"\\]|\\.)*")', line).group(1))
    require(cue["audio_caption"] == caption and bool(cue["caption"]), "cue caption mapping")
    require(cue["trigger"] == "checkpoint success" or cue["trigger"] in nodes, "cue trigger")
print(f"Opening graph: {len(nodes)} nodes, {len(choices)} unique choices, {len(exits)} reachable exits, all 16 observation subsets; {len(assets)} mapped textures, {len(cue_ids)} cues: PASS")
