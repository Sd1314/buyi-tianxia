"""Two more playable encounters per stage in 郡城风云 and 州域争锋.

Apply once, before build_levels.py resolves local enemy names. Keep the old
approach and its triggers intact. Insert the new stretch at the *last* gate
and slide the original finale, scenery and exit together. This preserves
the last-wave rout rules, chase leader, named duel and alternate layouts.
"""
_SPAN = 470

# Each entry: two local landmarks, then id:distance_from_entry:ground_y.
# No random draws: reloading a checkpoint reproduces the same formations.
_ROAD = {
    # 槐荫驿：抢路的劫匪先扑下沿，驿门的盾兵和弓手守上沿。
    "c3m1": (
        ("cart:空轿辕", "crate:官邮袋", "bandit:179:275 bandit:241:221 scout:305:267"),
        ("signal:铜印关牌", "rack:驿门马架", "shield:205:226 archer:357:217 spear:273:278 raider:419:255"),
    ),
    # 燕子楼：追车穿过沈青说的灶房，再过钉帘处；领头的都伯留在终场。
    "c3m3": (
        ("hearth:西家灶", "lantern:后巷红灯", "scout:233:217 spear:188:274 crossbow:371:283"),
        ("rack:门帘钉架", "cart:卸下的车辕", "shield:185:212 assassin:355:268 guard:299:239"),
    ),
    # 强攻：两车之间的押役与督队。不能添第三座绞盘，另一条路也不能偷进来。
    "c3m4": (
        ("crate:青靛瓮", "rack:晾布绳", "bandit:185:263 spear:263:216 bandit:365:271"),
        ("hearth:煮染锅", "lantern:西厢窗灯", "shield:183:278 crossbow:325:281 guard:239:223 scout:395:249"),
    ),
    # 法坛：封路、扶伤分两阵，韩宝仍旧独自压轴。
    "c3m5": (
        ("crate:分饼筐", "altar:空碗案", "fanatic:167:220 fanatic:233:274 monk:395:251"),
        ("tent:饮符水处", "signal:黄巾路标", "monk:191:271 healer:384:214 fanatic:256:223 fanatic:342:286"),
    ),
    # 失马湾：芦滩左右两组钩马人，赶到马栏前还有原本的拦截。
    "c3s1": (
        ("boat:渡马筏", "rack:断缰绳", "raider:189:280 raider:303:215 scout:377:259"),
        ("tent:旧镖棚", "crate:铜盆", "wolf:297:217 bandit:211:262 archer:397:281"),
    ),
    "c3s2": (
        ("altar:泥佛香案", "hearth:卖饼炉", "brute:171:269 scout:255:220 bandit:374:282"),
        ("stone:后殿石础", "rack:收债牌", "raider:201:214 fire:376:227 scout:291:282"),
    ),
    "c3s4": (
        ("boat:压舷小舟", "rack:空篙架", "raider:188:275 assassin:336:218 bandit:265:241"),
        ("lantern:水巷灯", "crate:琴匣", "shield:184:274 archer:330:280 scout:262:217 raider:416:240"),
    ),
    # 冰渡：先抢运囚车的索道，再从地刺和盾阵间借道。
    "c4m2": (
        ("rack:断桥木撑", "cart:弃囚车", "spear:164:275 rider:317:217 scout:400:248"),
        ("stone:墨叉冰缝", "lantern:冰眼灯", "trap:227:212 shield:184:273 frost:346:279 spear:392:242"),
    ),
    # 断魂峡只在原终场用 lancer；它在本关特指裴元，不得生成分身。
    "c4m3": (
        ("rack:旧索栈", "stone:背风石", "spear:179:216 assassin:331:277 rider:412:245"),
        ("tent:送信帐", "signal:前营旌", "shield:192:267 crossbow:356:277 spear:235:214 rider:417:229"),
    ),
    # 先保杏林：两名援骑依次切入，夺隘分线则完全撤掉两名援骑。
    "c4m4": (
        ("lantern:药铺幌", "rack:药炉木架", "spear:187:279 scout:267:224 rider:366:260"),
        ("crate:伤药笼", "hearth:热汤灶", "shield:176:220 frost:332:212 assassin:257:277 rider:424:251"),
    ),
    "c4m5": (
        ("hearth:军厨饭锅", "crate:杂粮筐", "shield:164:273 crossbow:322:280 spear:287:216"),
        ("cart:空粮车", "rack:营门横杆", "captain:271:247 spear:183:222 scout:366:289 fire:415:219"),
    ),
    "c4m6": (
        ("rack:拴马栏", "hearth:马夫铜盆", "rider:286:216 rider:411:280 spear:165:248"),
        ("tent:白马亲营", "signal:亲卫缨旗", "lancer:198:267 frost:355:278 lancer:314:219"),
    ),
    "c4s1": (
        ("cart:空骡车", "rack:缰绳架", "scout:243:280 spear:165:223 rider:396:249"),
        ("lantern:屯门灯", "tent:家眷棚", "shield:196:222 crossbow:360:212 captain:291:279"),
    ),
    "c4s2": (
        ("stone:废磨盘", "rack:木闸柄", "trap:238:279 spear:176:218 crossbow:346:212"),
        ("crate:压槽石", "signal:泄水白旗", "shield:179:265 frost:307:273 scout:250:213 rider:417:230"),
    ),
    "c4s4": (
        ("cart:换马车", "rack:驿道木栏", "scout:242:212 spear:162:276 rider:387:266"),
        ("hearth:焚令灶", "lantern:废令驿灯", "assassin:261:271 shield:171:216 frost:342:222"),
    ),
}

# Use the branch's own entry X, not the default storm route's. Solo remains
# the lightest encounter; the ransom path is an escort, not a second siege.
_VARIANTS = {
    "rescue_sneak": ("scout:288:274", "bandit:191:223 scout:334:280"),
    "rescue_ransom": ("bandit:193:218 scout:286:271", "spear:183:271 bandit:308:218 archer:389:282"),
    "seize_pass": ("spear:187:279 scout:267:224", "shield:176:220 frost:332:212 assassin:257:277"),
}

# Defence uses one arena. Distances here are offsets from the protected
# object, not the hero. Alternate the side of the fast or ranged threat.
_HOLD = {
    "c3m2": (
        "raider:-416:216 scout:215:275 archer:355:226",
        "shield:-352:265 crossbow:-489:271 raider:326:211",
    ),
    "c3s3": (
        "fanatic:-425:216 fanatic:283:275 monk:405:222",
        "raider:-374:268 scout:-461:220 spear:237:215 archer:389:224",
    ),
    "c4m1": (
        "shield:-352:221 frost:-498:215 spear:243:274",
        "rider:-448:279 rider:398:217 scout:307:266",
    ),
    "c4s3": (
        "spear:-359:278 scout:-426:220 shield:248:264",
        "assassin:361:218 shield:-339:269 crossbow:-473:278",
    ),
}


def _room(formation, anchor):
    result = []
    for slot in formation.split():
        enemy, dx, y = slot.split(":")
        result.append(dict(id=enemy, x=anchor + int(dx), y=int(y)))
    return result


def _insert(route, formations, guard_x=None):
    step = 0 if guard_x is not None else _SPAN
    gate = route["triggers"][-1]
    for enemy in route["waves"][-1]:
        enemy["x"] += len(formations) * step
    for n, formation in enumerate(formations):
        entry = gate + n * step
        route["waves"].insert(-1, _room(formation, guard_x if guard_x is not None else entry))
        route["triggers"].append(entry + step)
        route["checkpoints"].append(entry + step - 20)


def apply(levels: list) -> None:
    for level in levels:
        key = level["id"]
        if key in _HOLD:
            _insert(level, _HOLD[key], level["guard_x"])
        if key not in _ROAD:
            continue
        stretch = _ROAD[key]
        start = level["triggers"][-1]
        distance = len(stretch) * _SPAN
        level["width"] += distance
        level["exit"] += distance
        for prop in level["props"]:
            if prop["x"] >= start:
                prop["x"] += distance
        for n, (first, second, _) in enumerate(stretch):
            for landmark, dx in ((first, 148), (second, 345)):
                kind, label = landmark.split(":")
                level["props"].append(dict(kind=kind, x=start + n * _SPAN + dx, y=202, label=label, flow=True))
        level["props"].sort(key=lambda p: p["x"])
        _insert(level, [row[2] for row in stretch])
        for flag, variant in level.get("variants", {}).items():
            if "waves" in variant:
                _insert(variant, _VARIANTS[flag])
