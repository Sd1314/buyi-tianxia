"""Additional encounters on the same road, chapters 5 and 6.

Rows: (insert after original wave number, length, formation, landmarks).
Fighter and scenery X offsets are local to the new stretch. No new stage,
dialogue, rewards, stat overrides or post-fight stops are introduced.
"""

_ROADS = {
    # 金麦道：守住种车下沿，再从骑兵与旗手之间抢出通路。没有纵火者。
    "c5m1": [
        (1, 428, "spear:169:277 scout:228:218 spear:311:258 archer:375:281",
         "rack:94:打麦架 crate:310:种粮袋"),
        (3, 466, "guard:188:222 rider:318:280 banner:391:224",
         "cart:89:掉轮的种车 signal:320:粮道认旗"),
    ],
    # 石垒：第一垒有重甲，二垒交错勾回，三垒一侧震地另一侧有督阵官。
    "c5m2": [
        (1, 445, "raider:182:215 spear:234:280 raider:328:260 archer:393:220",
         "stone:94:第二垒 boat:318:护堤小舟"),
        (2, 458, "hammer:186:277 scout:265:214 captain:366:227",
         "stone:96:第三垒 crate:315:填缝细沙"),
    ],
    # 八门坛：前五门之后补足开、惊、死三门，最后一座路标是工匠回家的路。
    "c5m3": [
        (2, 448, "trap:168:221 guard:218:271 monk:308:219 trap:388:275",
         "stone:87:开门 bell:302:惊门钟"),
        (2, 420, "duelist:166:217 assassin:282:275 healer:355:222:执阵医",
         "altar:80:死门石案 rack:280:水沟木栅"),
    ],
    # 夹城：原第三波守巷弩手可由支线撤走，后续不再补弩。
    "c5m4": [
        (3, 426, "spear:174:273 rider:285:214 frost:373:278",
         "rack:101:马鞍架 tent:318:磨坊草棚"),
        (3, 460, "elite:170:218 spear:232:280 scout:311:246 banner:403:222",
         "crate:106:半篓干草 signal:331:换阵旗"),
    ],
    # 前殿：集火传令官可拆掉增援的先手；踏进殿门先遇成对回马的剑客。
    "c5m5": [
        (1, 472, "elite:187:281 assassin:248:214 captain:341:279 archer:411:214",
         "rack:98:仪仗架 stone:332:卸甲阶"),
        (2, 420, "duelist:173:224 guard:244:274 duelist:353:262",
         "lantern:94:回廊灯 bell:275:值夜铃"),
    ],
    # 桥洞下先拆开打手与游弓客，再从恶徒的贴身快攻里脱出。
    "c5s1": [
        (1, 455, "brute:180:225:桥头恶霸 bandit:235:278 scout:315:248 archer:385:221",
         "rack:99:破砧板 boat:325:渡人的筏"),
        (2, 408, "bandit:172:275 assassin:250:214 raider:332:244",
         "crate:89:假路引 tent:296:刻牌棚"),
    ],
    # 敛兵场：中路新收铁车与旌旗是沿途拦截，末阵仍可直拆原有的两件器械。
    "c5s2": [
        (1, 463, "spear:188:218 raider:238:275 scout:324:241 cart:404:217:收铁车",
         "cart:94:旧锅车 crate:326:门环筐"),
        (2, 425, "trap:163:280 elite:228:219 hammer:307:271 banner:384:224",
         "rack:93:风箱架 signal:300:催征旗"),
    ],
    # 地宫：第一段空下沿，第二段换上沿；守卫与暗哨不会都挤在机关上。
    "c5s4": [
        (1, 452, "trap:167:213 guard:214:257 assassin:302:288 trap:387:231",
         "lantern:81:壁龛灯 stone:310:鹿纹石门"),
        (2, 438, "duelist:169:278 trap:245:252 scout:320:214 guard:393:280",
         "altar:95:谱牒案 rack:298:朽木书架"),
    ],
    # 灯影巷：纵火者站在倒灶的另一边，第二处由游哨绕侧、双枪封住下沿。
    "c6m2": [
        (1, 464, "guard:173:216 fire:322:220 raider:239:279 assassin:397:263",
         "hearth:105:打翻的炉子 lantern:326:花鱼灯"),
        (3, 416, "spear:171:279 scout:255:214 spear:338:253",
         "rack:87:系布竹竿 tent:296:引路棚"),
    ],
    # 御道：两段换马拦截均在旧追兵之前，原末阵首位仍是传令少年。
    "c6m3": [
        (1, 447, "spear:175:275 rider:287:219 rider:390:261",
         "rack:94:第一换马桩 cart:310:空鞍车"),
        (3, 468, "guard:187:222 raider:255:277 rider:335:248 captain:413:276",
         "signal:95:接应旗 rack:330:第二换马桩"),
    ],
    # 最终战：乡勇在原第二波拦弩。先拆叛军号令，后破两侧近卫，留空场给梁崇。
    "c6m4": [
        (2, 476, "elite:178:274 spear:239:217 assassin:316:254 banner:402:279",
         "signal:85:最后一道令旗 rack:313:倒戈架"),
        (2, 452, "guard:176:220 duelist:257:281 elite:364:247",
         "lantern:93:阶下灯 stone:288:落雨长阶"),
    ],
    # 夜市：中间留出一处没有燃烧区的突围战，再从盾前冲到纵火者所在的棚后。
    "c6s1": [
        (1, 431, "brute:190:279 scout:261:213 assassin:350:255",
         "cart:94:茶水车 lantern:310:走马灯"),
        (2, 450, "guard:182:225 fire:293:216 scout:244:279 fire:394:276",
         "rack:85:烧坏的棚架 hearth:305:熄了的糖炉"),
    ],
    # 苇塘：上下沿交错，诱开前排才能够到后方弓手。
    "c6s2": [
        (1, 436, "scout:168:272 raider:247:211 archer:357:280",
         "boat:89:芦边小艇 rack:302:晒网桩"),
        (2, 466, "raider:176:267 brute:228:219 scout:306:287 archer:401:226",
         "stone:95:望乡坂 cart:321:苇席车"),
    ],
}

# Defenders hold the original spot; coordinates are absolute in that arena.
# Insert after each specified original wave. Keep the original finale last.
_POSTS = {
    # 粮船：四次交锋对应战后第四声铃。左岸先响号令，下一拨从右侧抢船。
    "c5s3": [
        (1, "spear:365:279 scout:938:217 captain:184:225"),
        (1, "raider:962:274 archer:172:215 scout:300:279 hammer:1149:217"),
    ],
    # 瓮城：先截传令队，再防变线的残骑；守门人不必跑去寻找下一座关隘。
    "c6m1": [
        (1, "spear:388:283 captain:1063:223 assassin:249:217"),
        (2, "elite:1032:274 rider:232:227 spear:378:278 rider:1215:217"),
    ],
    # 柳溪：家门口还是山道上那批打法，不把宫门军阵搬回故乡。
    "c6s3": [
        (1, "bandit:248:219:劫粮乱兵 wolf:862:279 archer:990:226:山道游弓"),
        (1, "raider:270:278 brute:848:217 scout:151:228"),
    ],
}


def _wave(row: str, origin: int = 0) -> list:
    result = []
    for item in row.split():
        enemy, x, y, *name = item.split(":")
        actor = dict(id=enemy, x=origin + int(x), y=int(y))
        if name:
            actor["name"] = name[0]
        result.append(actor)
    return result


def _stretch(stage: dict, after: int, length: int, formation: str, landmarks: str) -> None:
    """Push the next encounter and everything beyond it right, as a unit."""
    gate = stage["triggers"][after]
    for room in stage["waves"][after:]:
        for enemy in room:
            enemy["x"] += length
    for i in range(after, len(stage["triggers"])):
        stage["triggers"][i] += length
    for prop in stage["props"]:
        if prop["x"] >= gate:
            prop["x"] += length
    for item in landmarks.split():
        kind, x, label = item.split(":")
        stage["props"].append(dict(kind=kind, x=gate + int(x), y=202, label=label, flow=True))
    stage["waves"].insert(after, _wave(formation, gate))
    stage["triggers"].insert(after, gate)
    stage["width"] += length
    stage["exit"] += length


def apply(levels: list) -> None:
    """Extend raw placements once, before applying regional enemy names."""
    for stage in levels:
        uid = stage["id"]
        if uid in _ROADS:
            for stretch in reversed(_ROADS[uid]):
                _stretch(stage, *stretch)
            # Keep personal memories at the approach to each duel. The altar
            # still follows the grain of rice; the map stays before 休门 so it
            # can be picked up before the three newly marked gates.
            if uid in {"c5m2", "c5m5", "c6m4"}:
                gate = stage["triggers"][-1]
                for prop in stage["props"]:
                    if prop["kind"] == "chest":
                        prop["x"] = gate - 65
                    elif uid == "c6m4" and prop["kind"] == "altar":
                        prop["x"] = gate + 26
            stage["props"].sort(key=lambda p: p["x"])
        elif uid in _POSTS:
            for after, formation in reversed(_POSTS[uid]):
                stage["waves"].insert(after, _wave(formation))
                stage["triggers"].insert(after, stage["triggers"][after])
        else:
            continue
        stage["checkpoints"] = [max(75, x - 20) for x in stage["triggers"]]
