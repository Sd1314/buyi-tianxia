"""野火至安平的连战编排。沿用 build_levels 的绝对坐标，运行时不抽取阵形。

每条为：插入点、延长距离、增援队列、沿路景物。插入点之后原有的敌军、
路标和出入口整体后移，首领不会提前登场。守点在同一场地轮换进攻方向。
"""
from __future__ import annotations

_SHED = 1512  # 外门第二索房与绞盘、地桩、守兵一起移动

_ROADS = {
    # 灶屋到后山口：先教人看快慢差，再给并线和夹角。针线匣前绝不出兵。
    "p1": (706, 1940,
           "706 bandit:869:220 scout:944:282 | "
           "1061 fanatic:1213:257 bandit:1287:273 | "
           "1420 bandit:1586:221 fanatic:1643:268 scout:1740:241 | "
           "1856 trap:2042:218 bandit:2124:269 | "
           "2244 scout:2456:278 archer:2557:272",
           "hearth:757:余炭 lantern:944:歪灯 rack:1198:挂衣绳 "
           "crate:1392:柴箱 signal:1610:黄布结 cart:1784:断辕 "
           "rack:1998:折篱笆 hearth:2182:翻倒的灶 lantern:2391:背街灯 stone:2573:沟口"),
    # 两道弯：前弯群狼带快脚，后一弯先见远处的弓手，再见大牛擅长拆的密阵。
    "p2": (848, 1900,
           "848 wolf:1042:213 scout:1100:264 wolf:1163:281 | "
           "1204 bandit:1368:266 archer:1490:271 | "
           "1570 bandit:1748:221 fanatic:1813:277 scout:1897:246 | "
           "1948 scout:2125:284 archer:2242:219 bandit:2191:238 | "
           "2348 wolf:2511:280 banner:2640:218",
           "stone:1031:头道弯 rack:1257:兽骨架 lantern:1519:树下灯 "
           "stone:1704:二道弯 signal:1988:布结 cart:2217:断车轴 "
           "lantern:2434:破风灯 signal:2650:拨路旗 stone:2834:山坳口"),
    # 哨口：先过巡灯盾弓与守门狼，再遇随路线变化的援兵。给跛脚七留出单挑场。
    "p3": (736, 2314,
           "736 scout:891:273 wolf:932:255 | "
           "1068 archer:1252:236 archer:1332:277 | "
           "1432 fire:1647:248 | "
           "1805 wolf:2021:242 archer:2114:243 | "
           "2270 captain:2447:259 archer:2594:217 | "
           "2660 raider:2827:281 scout:2904:218 bandit:2963:251",
           "rack:838:更鼓架 crate:1080:空鞋篓 lantern:1289:巡更灯 "
           "tent:1540:换班棚 signal:1756:旧哨旗 cart:1991:空板车 "
           "bell:2186:传更鼓 rack:2394:檐下箭筒 stone:2590:归寨记号 "
           "crate:2764:破粮囤 lantern:2941:仓门照壁"),

    # 十八盘原先的三处落石不动。歇脚亭后一轮避石、一轮缓坡，再上双落石。
    "c1m1": (1001, 1570,
             "1402 scout:1574:270 wolf:1650:213 archer:1729:280 | "
             "1780 bandit:1941:226 bandit:2038:281 fire:2109:247 | "
             "2160 brute:2343:271 scout:2414:216 wolf:2492:269 | "
             "2558 shield:2734:220 archer:2873:217 brute:2801:277 scout:2917:260",
             "signal:1421:红布结 stone:1645:回望石 tent:1870:挑夫棚 "
             "rack:2058:山道绳桩 stone:2293:崖下 lantern:2461:入庙灯 crate:2708:弃粮筐"),
    # 竹林岔路仍指向第二波。余程不再安排掷火人，让绕行的结果保留到出口。
    "c1m2": (1500, 1560,
             "1421 wolf:1593:224 wolf:1658:269 scout:1737:219 | "
             "1801 bandit:1975:263 archer:2106:279 scout:2044:216 | "
             "2186 shield:2374:228 brute:2455:277 | "
             "2580 brute:2754:244 archer:2903:236 bandit:2823:286 scout:2942:211",
             "rack:1444:竹担架 signal:1673:断索 stone:1895:背阴坡 "
             "tent:2127:歇肩棚 crate:2346:药草篓 lantern:2590:引路线 signal:2851:庙前布条"),
    # 仍是两辆绞盘车；中间的巡哨没有额外器械。拔桩和直攻都保留。
    "c1m3": (921, _SHED,
             "921 bandit:1075:271 scout:1144:223 archer:1224:276 | "
             "1309 shield:1484:223 scout:1554:281 fire:1624:225 | "
             "1677 brute:1855:274 bandit:1928:218 scout:2001:245 | "
             "2065 shield:2229:262 archer:2368:270 brute:2292:214 scout:2404:237",
             "rack:991:断缆架 signal:1221:外廊旗 crate:1459:绳筐 "
             "lantern:1726:角楼灯 tent:1932:守门棚 stone:2146:旧门墩 rack:2335:绞索架"),
    # 聚义厅两侧的短廊先分而后聚，双力士退场后才是首领与悬盆。
    "c1m4": (985, 1560,
             "985 scout:1176:275 shield:1243:219 archer:1370:216 | "
             "1428 bandit:1594:256 fanatic:1647:219 bandit:1714:278 fire:1781:247 | "
             "1808 brute:1974:230 archer:2119:223 scout:2042:283 | "
             "2202 brute:2374:278 brute:2488:217",
             "tent:1050:席棚 hearth:1271:温酒炉 crate:1510:酒篓 rack:1682:杯架 "
             "lantern:1927:长廊灯 signal:2153:席前旗 bell:2357:宴钟"),
    # 守灶：第二轮由后门快兵抢灶、正门双路合拢。始终给左右换边的时间。
    "c1s1": (None, 0,
             "339 scout:216:218 wolf:126:272 bandit:744:265 | "
             "339 brute:264:273 bandit:190:219 shield:756:224 archer:894:237",
             ""),
    # 织女径：由密林追至晒场，地刺留出下沿。最后一波仍可越过断后兵抢头子。
    "c1s2": (1072, 1180,
             "1072 bandit:1231:270 scout:1308:216 wolf:1409:276 | "
             "1462 trap:1647:222 archer:1776:232 scout:1712:281 | "
             "1867 brute:2039:260 bandit:2114:213",
             "signal:1242:线头 stone:1453:竹栈道 rack:1657:空织架 "
             "lantern:1842:坡下灯 tent:2068:旧染棚"),

    # 东市：卖豆腐的摊旁是散兵；经过两列远近守军后，在城隍巷撞上领队。
    "c2m1": (1320, 1610,
             "1362 bandit:1542:218 scout:1613:274 bandit:1688:259 | "
             "1730 shield:1904:279 archer:2045:273 spear:1972:217 | "
             "2113 brute:2298:222 spear:2368:267 crossbow:2452:216 | "
             "2526 captain:2742:251 bandit:2671:284 shield:2798:212 scout:2876:272",
             "rack:1354:秤架 crate:1551:豆腐箱 lantern:1766:铺前灯 cart:2008:手推车 "
             "hearth:2215:热浆锅 rack:2472:征饷牌 bell:2710:庙门钟"),
    # 先打南仓仍会撤掉第二波唯一的纵火人。水边伏兵与陆路拦车阵不同。
    "c2m2": (1065, 1590,
             "1065 raider:1230:277 scout:1307:222 archer:1392:263 | "
             "1451 spear:1639:235 shield:1713:283 bandit:1773:214 | "
             "1840 brute:2025:274 crossbow:2167:266 spear:2091:213 | "
             "2254 raider:2428:221 bandit:2502:282 scout:2561:255 archer:2604:215",
             "boat:1121:空脚船 rack:1355:晾网桩 crate:1576:旧船牌 "
             "lantern:1803:泊船灯 boat:2028:恤粮船 cart:2247:装车处 signal:2464:放船旗"),
    # 先打港口仍撤掉第一波唯一的弩手。后门有火、侧门截击、最后两面齐压。
    "c2m3": (None, 0,
             "402 scout:273:277 spear:368:215 fire:928:262 | "
             "402 brute:329:258 bandit:229:214 shield:816:275 archer:952:283 | "
             "402 fire:155:220 spear:331:232 captain:879:269 scout:958:218",
             ""),
    # 杏林街：护送苏宛绕过巡队、交叉封街与最后的掷火人。
    "c2m4": (897, 1600,
             "897 spear:1068:231 scout:1142:285 archer:1221:218 | "
             "1274 bandit:1458:263 bandit:1535:214 scout:1616:281 | "
             "1655 shield:1834:279 spear:1907:226 crossbow:1988:268 scout:2025:241 | "
             "2080 captain:2271:221 brute:2398:279",
             "lantern:1083:诊前灯 rack:1277:晾布架 hearth:1505:煨药炉 "
             "crate:1702:捣药钵 tent:1909:候诊棚 cart:2153:药柜车 signal:2418:西关路标"),
    # 夜审：两廊封锁，最后一哨是县尉力士与都伯；两名具名首领保持同场。
    "c2m5": (1113, 1630,
             "1113 brute:1286:277 spear:1351:218 crossbow:1446:268 | "
             "1510 shield:1694:219 scout:1770:275 bandit:1842:250 archer:1891:213 | "
             "1948 spear:2101:278 shield:2177:230 crossbow:2304:219 | "
             "2355 captain:2558:278 brute:2627:214 scout:2698:247",
             "lantern:1245:前堂灯 signal:1462:皂旗 rack:1672:签筒 "
             "crate:1914:抚恤簿 cart:2121:后堂车 lantern:2375:阶下灯 stone:2595:台阶"),
    # 箱盖夹层的信、河上的纸船、矿道里两声半响，各有自己的拦截队。
    "c2s1": (953, 1190,
             "953 bandit:1133:225 scout:1205:284 archer:1269:218 | "
             "1333 shield:1522:271 crossbow:1661:279 spear:1582:216 | "
             "1754 captain:1956:231 bandit:2027:274",
             "rack:1072:雕版架 crate:1279:旧书篓 lantern:1509:巷灯 "
             "cart:1725:木箱车 signal:1941:官道旗"),
    "c2s2": (1060, 1190,
             "1060 wolf:1235:221 wolf:1320:278 raider:1383:236 | "
             "1442 spear:1613:274 scout:1679:214 archer:1754:265 | "
             "1836 brute:2005:221 fire:2153:232 bandit:2075:285",
             "boat:1182:漏水小船 rack:1360:药匣网架 stone:1586:滩心石 "
             "lantern:1816:渔灯 tent:2018:篙手棚"),
    "c2s3": (1052, 1200,
             "1052 scout:1234:280 brute:1304:221 bandit:1386:267 | "
             "1451 spear:1619:222 archer:1761:230 shield:1697:282 | "
             "1840 brute:2027:282 crossbow:2173:271 scout:2098:217",
             "rack:1164:木支架 bell:1387:旧骡铃 lantern:1610:风井灯 "
             "crate:1854:空矿筐 stone:2112:刻名石"),
}


def apply(levels: list) -> None:
    """Splice the authored rooms before localized enemy names are assigned."""
    for area in levels:
        uid = area["id"]
        if uid not in _ROADS:
            continue
        pivot, distance, waves, props = _ROADS[uid]
        gates, rooms = area["triggers"], area["waves"]
        insert = len(gates)
        if pivot is not None:
            for i, gate in enumerate(gates):
                if gate < pivot:
                    continue
                insert = min(i, insert)
                gates[i] += distance
                for enemy in rooms[i]:
                    enemy["x"] += distance
            for prop in area["props"]:
                if prop["x"] >= pivot:
                    prop["x"] += distance
            area["width"] += distance
            area["exit"] += distance
            for token in props.split():
                kind, x, label = token.split(":")
                area["props"].append(dict(kind=kind, x=int(x), y=202, label=label, flow=True))
            area["props"].sort(key=lambda p: p["x"])
        for i, wave in enumerate(waves.split("|")):
            gate, *team = wave.split()
            units = []
            for token in team:
                actor, x, y = token.split(":")
                units.append(dict(id=actor, x=int(x), y=int(y)))
            gates.insert(insert + i, int(gate))
            rooms.insert(insert + i, units)
        if uid=="p3":
            # Keep the old watch tally in the first warehouse, not in the duel.
            tally, = [item for item in area["props"] if item["kind"]=="chest"]
            tally["x"] = 2324
            area["props"].sort(key=lambda item:item["x"])
        area["checkpoints"] = [max(75, gate - 20) for gate in gates]
        if area["objective"] == "chase":
            area["limit"] += 18


def link_fields(levels: list) -> None:
    """Link geometry once the base FIELDS have been attached."""
    for area in levels:
        if area["id"] == "c1m3":
            second = area["field"]["anchors"][1]
            for key in ("gate", "x", "cart"):
                second[key] += _SHED
        elif area["id"] == "c1m1":
            area["field"]["traps"].extend([
                dict(gate=1402, x=1554, y=274, warning=1.10),
                dict(gate=2160, x=2296, y=229, warning=1.14),
                dict(gate=2160, x=2432, y=274, warning=1.08),
                dict(gate=2558, x=2761, y=234, warning=1.08),
            ])
