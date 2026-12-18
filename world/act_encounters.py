"""Act-level encounter direction: edit existing rooms, never append empty gates.

Room numbers are one-based for authors. Runtime links use the absolute entrance
and the first spawn, not the room index (a saved game stores a suffix of rooms).
Changing lanes or switching off a machine is optional, never a new story flag.
"""
# Changes are keyed by original id as well as position, to fail loudly if the
# narrow attack/defence lane or the source patrol is later rearranged.
#                  stage room slot   old     new      dx from gate   y    title
_EDITS = [
    # A: the platform in the alley has one high watcher, not two more slashes.
    ("p1",   4, 2, "bandit",  "archer",  266, 215, "瓦檐哨手"),
    ("p1",   4, 1, "fanatic", "fanatic", 162, 278, ""),
    ("p1",   6, 1, "trap",    "trap",    186, 218, "篱下尖桩"),
    ("p1",   7, 2, "archer",  "archer",  313, 272, "背街哨手"),
    ("p2",   5, 2, "fanatic", "fire",    302, 276, "山道火手"),
    ("p2",   7, 2, "banner",  "banner",  292, 218, "拦路旗"),
    # At the patrol lantern, a shield protects the high archer. After a
    # single fire-thrower interlude, the player can rush the signal flag
    # or deal with the low pounce. The sentry captain still duels alone.
    ("p3",   4, 1, "archer",  "shield",  158, 225, "巡灯藤牌手"),
    ("p3",   4, 2, "archer",  "archer",  297, 217, "巡灯弓手"),
    ("p3",   6, 1, "wolf",    "wolf",    212, 282, ""),
    ("p3",   6, 2, "archer",  "banner",  289, 218, "黑风哨旗"),
    ("p3",   7, 1, "captain", "captain", 177, 259, "仓门副哨"),
    ("p3",   7, 2, "archer",  "archer",  324, 217, "竹岗回援弓手"),
    ("p3",   8, 1, "raider",  "raider",  167, 281, "渡口援兵"),
    ("p3",   8, 3, "bandit",  "bandit",  303, 251, "守窖喽啰"),
    # B: dock control is an alternate way around the barricade. Helping the
    # warehouse still withdraws the exact original arsonist from room two.
    ("c2m1", 4, 3, "bandit",  "banner",  327, 219, "封市令旗"),
    ("c2m2", 4, 3, "bandit",  "cart",    349, 216, "封港绞盘车"),
    ("c2m3", 3, 3, "fire",    "banner",  447, 266, "催征旗"),
    ("c2m3", 3, 2, "spear",   "spear",   326, 270, ""),
    ("c2m3", 4, 3, "shield",  "wolf",    439, 274, "巡仓恶犬"),
    ("c2m3", 4, 1, "brute",   "bandit", -115, 266, ""),
    ("c2m5", 4, 3, "bandit",  "banner",  329, 276, "堂前皂旗"),
    # C: opening the old dye-house door uses alternating hands; the other two
    # rescue paths have no cart whatsoever and cannot inherit its callout.
    ("c3m2", 2, 3, "archer",  "raider",  481, 218, "登船悍卒"),
    ("c3m2", 3, 3, "raider",  "banner",  461, 214, "渡头催兵旗"),
    ("c3m4", 5, 2, "cart",    "cart",    396, 283, ""),
    ("c3m4", 5, 1, "captain", "captain", 215, 269, ""),
    ("c3m5", 3, 2, "fanatic", "banner",  340, 277, "符水幡"),
    # D: a breach at the sentry camp echoes in the palace wall defence.
    ("c4m1", 3, 3, "scout",   "banner",  521, 273, "催骑旗"),
    ("c4m6", 3, 3, "spear",   "banner",  225, 251, "点兵旗"),
    # E: avoid two successive identical rally-flag fights on the grain road.
    ("c5m1", 5, 3, "banner",  "trap",    275, 220, "截车地刺"),
    ("c5m3", 3, 4, "trap",    "trap",    377, 280, "死门地刺"),
    ("c5m5", 4, 3, "duelist", "banner",  369, 282, "宿卫旗"),
    # F: break the caller on the right, then catch the flanking cavalry.
    ("c6m1", 4, 1, "elite",   "banner",  463, 276, "东城招骑旗"),
    ("c6m3", 5, 2, "raider",  "trap",    292, 278, "御道绊阵"),
]

# Mark each reinforcement at the source. The runtime can suppress it on a
# matching route even when a checkpoint is only a tail of the full formation.
_WITHDRAW = {"p2ridge": (2270,"archer"), "p2ford": (2660,"raider"), "p2store": (2660,"bandit")}

# Levers precede the machinery; reachable even when the camera locks. The gate
# with a trap and a cart still requires dismantling its trap on the other side.
_LEVERS = {
    "p2ridge": ((2,146,283), (6,160,215)),
    "c2m2": ((4, 153, 284),),
    "c2s3": ((2, 151, 213), (6, 164, 286)),
    "c3m4": ((2, 123, 282), (5, 183, 215)),
    "c4m2": ((2, 139, 285), (5, 191, 215)),
    "c4m5": ((1, 175, 215), (5, 155, 285)),
    "c4s2": ((2, 134, 290), (5, 147, 217)),
    "c5s2": ((2, 180, 284), (3, 133, 286), (5, 215, 283)),
}

# Alternate between lanes. Each chalk circle has an unobstructed lateral
# escape; a paired fall is far enough apart for the player to cross between.
_STONES = {
    "c3s2": ((2, 152, 223, 1.2), (4, 167, 276, 1.1)),
    "c4m3": ((2, 136, 276, 1.18), (4, 149, 218, 1.14),
             (5, 127, 218, 1.16), (5, 285, 280, 1.14)),
    "c5m2": ((1, 171, 259, 1.24), (2, 144, 221, 1.12),
             (4, 147, 281, 1.12), (4, 303, 219, 1.16)),
}

# Use the existing upper/lower route, including its collision lips and reload
# logic. A new scene's caption must not send players back to the bamboo grove.
_FORKS = {
    "p2": (5, "上竹岗 · 绕过掷火贼", "下河滩 · 乡亲受护四秒"),
    "c3m1": (2, "驿墙背后 · 绕开掷火悍匪", "驿棚借道 · 里民受护四秒"),
    "c6m2": (3, "石桥小路 · 避开纵火者", "布棚遮火 · 街坊受护四秒"),
}

# A visible, transient order points at a *living* threat. Once it is gone, the
# regular escort health, phase count or countdown is the only text left.
_ORDERS = {
    "p1": ((4,"archer","从下路绕过箭线"),(6,"trap","绕下沿，回头拆尖桩"),(7,"archer","这回走上沿，绕过弓手")),
    "p2ford": ((2,"scout","水涨走上岸，别让快脚截人"),(4,"raider","当心钩索，护人过浅滩"),(6,"raider","守住最后一渡")),
    "p2store": ((1,"scout","两头来人，守中间"),(3,"brute","左侧力士靠近粮囤"),(4,"fire","右上有火，拦住烧粮贼")),
    "c2m1": ((4,"banner","破封市旗，截断号令"),),
    "c2m3": ((2,"fire","左翼纵火，回防仓门"),(3,"banner","绕过枪卒，破右侧催征旗"),(5,"captain","拦住右侧都伯")),
    "c2m5": ((4,"banner","下路破旗，截断号令"),),
    "c3m2": ((2,"raider","两翼夹攻，别离渡口太远"),(3,"banner","先拆右侧催兵旗")),
    "c3m5": ((1,"healer","绕过义众，截断治疗"),(3,"banner","下路破幡，截断号令"),(4,"healer","符水使在后，先断治疗")),
    "c4m1": ((3,"banner","躲过骑兵，直取右旗"),),
    "c4m6": ((3,"banner","白马双骑，破旗断令"),),
    "c5m1": ((4,"banner","护住麦车，先破上路旗"),(5,"trap","先拆上路地刺")),
    "c5m3": ((1,"banner","幡在下路，绕开地刺"),(3,"trap","前后双刺，交错换路"),(4,"healer","击退后排符水使")),
    "c5m4": ((5,"banner","先破换阵旗"),),
    "c5m5": ((4,"banner","夺下宿卫旗"),),
    "c6m1": ((4,"banner","避两路快骑，截断右侧号令"),),
    "c6m3": ((3,"banner","后排有令旗，别被拖住"),(5,"trap","下路有地刺，从上路抢过")),
    "c6m4": ((3,"banner","破最后一道令旗"),),
}

def apply(levels):
    by_id = {s["id"]:s for s in levels}
    for stage, n, slot, old, new, dx, y, title in _EDITS:
        s = by_id[stage]
        foe = s["waves"][n - 1][slot - 1]
        assert foe["id"] == old, (stage, n, slot, foe)
        foe.update(id=new, x=s["triggers"][n - 1] + dx, y=y)
        if title: foe["name"] = title
    p3 = by_id["p3"]
    for route, (gate, enemy) in _WITHDRAW.items():
        room = p3["waves"][p3["triggers"].index(gate)]
        reinforcement, = [entry for entry in room if entry["id"]==enemy]
        reinforcement["route_without"] = route
        assert any("route_without" not in other for other in room)
    for stage, levers in _LEVERS.items():
        s = by_id[stage]
        anchors = []
        for n, dx, y in levers:
            gate = s["triggers"][n - 1]
            cart, = [e for e in s["waves"][n - 1] if e["id"] == "cart"]
            assert abs(y - cart["y"]) > 45 and gate < gate + dx < cart["x"]
            assert all(abs(p["x"] - gate - dx)>85 for p in s["props"] if p["kind"]=="chest")
            anchors.append(dict(gate=gate,x=gate+dx,y=y,cart=cart["x"]))
        s["field"] = dict(kind="winch", anchors=anchors)
        if stage == "c3m4":
            for variant in ("rescue_sneak","rescue_ransom"):
                s["variants"][variant]["field"] = {}
    for stage, stones in _STONES.items():
        s = by_id[stage]
        traps = []
        for n, dx, y, warning in stones:
            gate = s["triggers"][n - 1]
            assert max(e["x"] for e in s["waves"][n-1]) > gate + dx
            traps.append(dict(gate=gate,x=gate+dx,y=y,warning=warning))
        s["field"] = dict(kind="rockfall", traps=traps)
    for stage, (n, upper, lower) in _FORKS.items():
        s = by_id[stage]
        assert s["objective"]=="escort" and sum(e["id"]=="fire" for e in s["waves"][n-1])==1
        s["field"] = dict(kind="bamboo", gate=s["triggers"][n-1], split=244, length=104,
                          shade_text=upper, road_text=lower)
    for stage, orders in _ORDERS.items():
        s = by_id[stage]
        assert "field" not in s
        calls = []
        for n, target, text in orders:
            batch = s["waves"][n-1]
            assert any(e["id"]==target for e in batch)
            calls.append(dict(gate=s["triggers"][n-1],first_x=batch[0]["x"],target=target,text=text))
        assert len({(c["gate"],c["first_x"]) for c in calls}) == len(calls)
        s["field"] = dict(kind="orders", calls=calls)
    # Pre-extension saves omit 'field' entirely and use different absolute
    # coordinates. No old snapshot gets a lever belonging to a new location.
    for stage in [*_LEVERS, *_STONES, *_FORKS, *_ORDERS]:
        by_id[stage]["legacy_field"] = {}
