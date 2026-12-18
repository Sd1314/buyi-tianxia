"""Authoring format for 布衣天下. Runtime reads only levels.json.

Wave rows are independent placements, NOT sampled layouts:
    gate_x enemy_id:x:y enemy_id:x:y | gate_x ...
Enter the trigger from the left. Defend stages reuse an arena and permit flanks.
Scenery is on the back verge y=202; a single optional keepsake sits in the lane.
The player must get past the final room to the exit. Box notes are not rewards
or required pickups: a missed box never locks a route or a partner.
"""
from pathlib import Path
from copy import deepcopy
import json
import importlib.util
ROOT = Path(__file__).resolve().parent
levels = []

def waves(text):
    gates, rooms = [], []
    for row in text.strip().split("|"):
        gate, *slots = row.split()
        gates.append(int(gate))
        room = []
        for s in slots:
            eid, x, y = s.split(":")
            room.append(dict(id=eid, x=int(x), y=int(y)))
        rooms.append(room)
    # A traceable recovery anchor for every room, not the rightmost spawn.
    checkpoints = [max(75, x-20) for x in gates]
    return dict(waves=rooms, triggers=gates, checkpoints=checkpoints)

def add(uid, place, theme, width, objective, encounters, scenery, box, *, boss="", escort="", guard=None, limit=0, variants=None):
    chapter = 0 if uid.startswith("p") else int(uid[1])
    obj = dict(id=uid, chapter=chapter, side='s' in uid, place=place, theme=theme, width=width,
               objective=objective, exit=width-76, **waves(encounters))
    props = []
    for triple in scenery.split():
        kind, x, label = triple.split(":")
        props.append(dict(kind=kind, x=int(x), y=202, label=label))
    x, y, title, note = box
    props.append(dict(kind='chest', x=x, y=y, label=title, note=note))
    obj["props"] = sorted(props, key=lambda a:a['x'])
    if boss: obj['boss'] = boss
    if escort: obj['escort_name'] = escort
    if guard: obj['guard_x'], obj['guard_name'] = guard
    if limit: obj['limit'] = limit
    if variants: obj['variants'] = variants
    levels.append(obj)

# 野火。成列的小兵靠近后会在同一条刀路上会合；游哨的速度高于喽啰，
# 入场位置应稍靠后。普通难度下第一个敌人能承受四段地连和第一下追空，
# 留第六击收尾。针线匣、瓷碗仍在安全区，第一场单人，不让队友抢招。
# 每行一室：独自拆招 → 倒车前的双人队 → 后山口的三路合击。
add('p1', '柳溪村 · 火巷', 'village', 960, 'escort',
    '0 bandit:385:252 | '
    '438 bandit:588:242 fanatic:621:262 | '
    '706 bandit:840:278 bandit:869:222 scout:912:253',
    'hearth:64:灶屋 rack:356:晒衣杆 cart:518:翻倒的车 stone:835:后山口',
    (182,249,'针线匣','匣底缝着一片褪色的红布。娘说，走散了，认这块红。'), escort='柳氏')
# 大牛登场。第一头狼给玩家试援护。过了瓷碗，双刀拦路，弓手压上沿；
# 最后在岔口拉出两组错速近战，留下并线后用范围招收尾的机会。
add('p2', '村外山道 · 三岔口', 'forest', 1260, 'escort',
    '86 wolf:354:227 | '
    '560 bandit:703:261 bandit:738:277 archer:801:218 | '
    '848 bandit:1012:224 bandit:1045:272 scout:1120:248 scout:1159:280',
    'stone:118:柳溪界 signal:357:岔口布条 rack:604:晾皮架 lantern:810:引路灯 tent:1132:乡亲落脚处',
    (495,280,'豁口瓷碗','碗沿缺一口，里头还有半把盐。逃命的行李里，最沉的是明天。'), escort='乡亲')
# 从三岔口挂红布的方向接出两条实际道路。两者都能抵达前哨，入地窖并非必需。
# 双索寨：先交错两处弓位，教玩家贴近后排，再暗示第二、六轮的绞盘可从另一条
# 线拔。中段的伏弩与地刺分列两边。末波一旦断车，守兵溃走，不必再收人头。
add('p2ridge', '竹岗 · 双索寨', 'forest', 2470, 'destroy',
    '60 scout:244:274 archer:358:218 | '
    '420 bandit:627:225 cart:732:215 | '
    '840 archer:1054:282 scout:1117:239 archer:1201:212 | '
    '1240 trap:1418:278 crossbow:1558:216 | '
    '1640 shield:1791:222 archer:1928:217 scout:1856:283 | '
    '2020 bandit:2212:270 archer:2286:222 cart:2359:282',
    'signal:88:望风布哨 rack:318:竹架 lantern:485:头索灯 cart:740:压索车 '
    'stone:914:回音壁 rack:1214:箭篓 tent:1409:埋伏棚 signal:1648:末岗旗 '
    'crate:1855:石坠箱 lantern:2020:二索灯 rack:2326:悬笼',
    (1120,218,'半枚竹哨','哨子怎么也吹不响。倒出一卷小纸条，画的是两架绞盘和仓底一扇门。'))
# 柳溪河：三段浅滩把长路分成踩点的节拍，分别出现快脚、水匪和两翼扑袭。
# 快脚从干岸来，重兵从水里来；避免在水上再叠远射和地刺。
add('p2ford', '柳溪河 · 芦花浅滩', 'river', 2480, 'escort',
    '78 bandit:246:263 wolf:344:217 | '
    '460 scout:632:219 bandit:741:268 | '
    '832 raider:1040:243 bandit:1134:281 | '
    '1240 raider:1416:216 wolf:1519:284 scout:1586:259 | '
    '1650 brute:1852:272 fanatic:1958:234 | '
    '2050 wolf:2228:223 raider:2296:279 scout:2368:215',
    'boat:122:破渡船 rack:322:拴筏桩 stone:519:一水浅 tent:770:旧网篷 '
    'crate:921:渡钱匣 boat:1174:翻底船 stone:1321:二水急 rack:1578:竹篙 '
    'hearth:1777:烘衣灶 lantern:1951:引舟灯 stone:2122:三水深 signal:2379:归岸旗',
    (981,280,'一双反穿的草鞋','鞋尖朝东，脚印却往西。逃难的人带着孩子走，还腾出一只手给追兵指错路。'),
    escort='渡河乡亲')
# 隐藏地窖不靠清掉巡逻队打开。第一轮让玩家认清中间粮囤，后二轮左右换边；
# 临了两面夹击，迅速切掉火手或召大牛护囤，都比长时间贴墙好用。
add('p2store', '前哨地窖 · 种粮仓', 'fort', 1140, 'defend',
    '375 bandit:191:266 scout:851:222 | '
    '375 scout:804:278 bandit:278:221 fanatic:148:265 | '
    '375 brute:228:239 scout:897:284 | '
    '375 fire:940:219 bandit:237:281 bandit:820:264 scout:129:215',
    'lantern:68:窖口灯 rack:246:量斗架 crate:388:破空箱 signal:563:留种记 '
    'cart:754:运粮车 hearth:921:熄火灶 lantern:1036:石阶灯',
    (708,281,'窖中木牌','正面写着「军粮」，背后密密挤着全村人的手印。最小的手印旁边，刻着「留作来年种」。'),
    guard=(562,'种粮囤'))
# 堵哨门的小队能一起挑飞。力士单独练破势，跛脚七单挑，不能让杂兵
# 挡住第一轮红色冲刺和转阶段横扫的预警。
add('p3', '黑风寨 · 前哨', 'fort', 1196, 'boss',
    '52 bandit:236:241 bandit:272:258 archer:398:214 | '
    '448 brute:677:278 | 736 poqi:934:243',
    'stone:61:鹰嘴石 lantern:374:倒悬灯笼 tent:604:哨棚 signal:909:七字旗 crate:1096:脚夫货担',
    (790,211,'换岗木筹','正面刻着「七」，背面有四行歪字：下山回来，给娘带针。'), boss='poqi')

# 序章之后阵型逐步合流。站位以踏入触发线时的脚点为准，非刷新后挪怪（单位：像素）：
#   错列：前排距门 160–225，快脚滞后 50–90、错开至少 25，留出绕侧空间。
#   掩护：近卫在同路弓手前一百余像素，玩家能选择换线先取弓手或破盾硬进。
#   纵深：力士压一侧，另一侧由快脚切入。守点用建筑为轴，不能压在目标上。
# 前排不改过场、触发线、支线撤兵、绞盘坐标或额外血量；追逐队首仍是目标。
# 乱世微尘。竹林被掳者与寨门绞盘；支线从同一带的生活展开。
# 第一处落石只带一狼一哨。第二处力士掩护火贼，喽啰从下路切入。
# 末处保留上沿弓手、下沿力士各守一处落点；仍可将追兵引到落石圈。
add('c1m1', '黑风山 · 十八盘', 'forest', 1470, 'clear',
    '100 wolf:308:226 scout:408:276 | '
    '512 brute:686:238 bandit:758:284 fire:838:226 | '
    '959 brute:1143:274 bandit:1211:236 scout:1263:289 archer:1318:216',
    'stone:129:第一盘 rack:320:捕兽架 stone:541:第九盘 tent:796:歇脚亭 stone:1010:第十八盘 signal:1320:山寨界',
    (617,211,'脚夫草鞋','左鞋底扎了十八个结。真有个傻子，走一盘，就数一盘。'))
# 护送路上两头紧、中间松。林荫/棚下仍然是一狼或一狼一火手，
# 不在岔路追击期补兵。过了第二道结，藤牌和弓手站同一线，游哨走下沿。
add('c1m2', '竹林 · 缚人坡', 'forest', 1620, 'escort',
    '65 shield:244:246 bandit:332:211 scout:310:287 | '
    '515 fire:802:282 wolf:729:240 | '
    '932 shield:1112:228 bandit:1201:262 scout:1178:287 archer:1256:219',
    'rack:118:断绳桩 tent:343:临时关棚 stone:590:竹坡 hearth:888:冷灶 crate:1215:空米筐 lantern:1500:归路',
    (923,282,'打结的竹篾','每个结记一个被绑来的人。最小的结，是刚学会喊人的小幺。'), escort='获救村民')
# 地桩与绞盘在相反纵深。把守绞盘的重兵留在车前；选捷径的人只需
# 闪过轻兵触桩，最后一车一倒，余兵自行溃散。
add('c1m3', '黑风寨 · 外门', 'fort', 1490, 'destroy',
    '36 shield:246:234 scout:314:279 archer:393:224 | '
    '471 shield:675:268 scout:742:219 cart:862:279 | '
    '921 brute:1138:245 bandit:1197:281 archer:1261:211 cart:1306:231',
    'signal:90:门旗 rack:390:箭架 crate:633:压舱石 signal:804:索房 lantern:1050:门楼灯 rack:1320:绳梯',
    (978,212,'猎户的扳指','扳指背上刻着一株青禾。旧划痕很深，新划痕更深。'))
# 聚义厅的五人迎客阵先给一波群战；席间火手和力士压缩走位，
# 再把舞台完整留给熊霸与锁定落点的火盆。
add('c1m4', '黑风寨 · 聚义厅', 'fort', 1600, 'boss',
    '99 shield:269:248 scout:339:211 bandit:357:287 bandit:420:225 scout:467:265 | '
    '513 brute:707:251 bandit:779:213 fire:841:280 | 985 xiongba:1286:252',
    'lantern:88:迎客灯 crate:328:酒坛 hearth:584:烤火盆 tent:812:寨主帐 signal:1120:黑熊旗 altar:1407:聚义案',
    (893,232,'劈开的匾','匾上刻着「替天行道」。背面用炭写着每家该交几斗粮。'), boss='xiongba')
# 石家的灶门“得分两回使劲”。第一拨快兵由右压来；第二拨盾护弓在左、
# 力士和游哨从右包抄，不在守护目标脚下凭空刷兵。
add('c1s1', '山脚肉铺 · 后灶', 'village', 1000, 'defend',
    '339 bandit:178:281 bandit:682:229 scout:789:249 | '
    '339 brute:730:271 archer:108:225 shield:245:232 scout:804:217',
    'rack:89:肉铺牌 stone:307:切肉墩 hearth:511:后灶 crate:716:柴堆 lantern:907:堂前灯',
    (623,283,'小围裙','两截旧袖管缝的，一高一低。石大牛说：咱俩总有一个在长。'), guard=(511,'灶房'))
# 织女径。先追两名快脚，再择时过地刺或从下沿拆开盾弓。最后可以舍弃两名断后的
# 小兵直追头子，所以首位必须是 raider 而非最近的阻截兵。
add('c1s2', '竹林后坡 · 织女径', 'forest', 1680, 'chase',
    '70 wolf:307:220 scout:397:272 | '
    '536 trap:760:229 shield:714:266 archer:873:275 | '
    '1072 raider:1331:257 scout:1303:217 bandit:1240:274',
    'rack:65:织架 stone:406:后坡界 signal:738:布条记号 tent:1048:山窝棚 rack:1465:晒布架',
    (973,280,'缺线的梭','最后一缕线从石缝穿进竹林。被掳的人也在给后头人指路。'), limit=58)

# 县邑立足。m2/m3 并列，先攻其一会改变另一关的兵力。
add('c2m1', '安平 · 东市', 'town', 1510, 'clear',
    '66 brute:242:271 bandit:310:211 | 511 spear:681:265 scout:768:211 | 941 shield:1123:241 crossbow:1271:232 bandit:1194:288',
    'lantern:96:东市口 cart:298:杂货车 crate:535:封摊木箱 hearth:773:煮茶炉 rack:998:告示牌 stone:1320:城隍巷',
    (891,283,'半截秤杆','一头称官饷，一头称私钱。顾怀安掂了掂：难怪总缺斤少两。'))
add('c2m2', '安平码头 · 解缆处', 'docks', 1760, 'escort',
    '44 shield:252:224 spear:333:278 | 483 archer:818:283 scout:698:229 fire:906:220 | 1065 captain:1270:245 spear:1387:279 crossbow:1496:212',
    'boat:115:脚船 crate:348:船税箱 rack:588:缆桩 boat:919:卸粮船 crate:1210:仓包 signal:1509:义军旗',
    (926,217,'咸水泡过的契书','水吃掉了利钱，没吃掉本钱。船家说，这已经是条好河了。'), escort='运粮车')
add('c2m3', '县粮仓 · 南廒', 'town', 1150, 'defend',
    '402 spear:287:274 shield:778:231 crossbow:919:220 | 402 fire:166:268 captain:793:222 bandit:277:229 scout:872:284',
    'crate:95:麦袋 cart:330:粮车 signal:586:仓门印 crate:832:旧谷筐 lantern:1049:守夜灯',
    (725,287,'虫蛀的谷样','簿上说是今秋的新粮，袋里却爬出三代米虫。'), guard=(586,'南仓门'))
add('c2m4', '城西 · 杏林药铺', 'town', 1660, 'escort',
    '62 brute:241:275 scout:305:221 | 415 shield:613:261 crossbow:758:273 | 897 shield:1107:219 brute:1227:268 fire:1350:233',
    'rack:73:晾药架 hearth:311:药炉 lantern:543:杏林灯 crate:862:草药箱 tent:1162:临时诊棚 stone:1438:西关',
    (716,210,'棉布小包','包上绣着一个「苏」字。拆开是几枚铜钱和一张写着「穷人免」的旧方。'), escort='苏宛')
add('c2m5', '安平县衙 · 夜审', 'town', 1810, 'boss',
    '87 shield:262:226 spear:339:280 crossbow:414:234 | 623 captain:819:260 scout:899:214 | 1113 tugang:1348:270 qian:1496:222',
    'lantern:96:照壁灯 rack:418:衙门棍架 stone:679:戒石 crate:1040:公文箱 bell:1276:鸣冤钟 altar:1599:县案',
    (922,284,'两份公文','一份「本县大旱」，一份「今岁大熟」。只看是往上递，还是往下发。'), boss='qian')
add('c2s1', '安平 · 半卷书肆', 'town', 1570, 'chase',
    '38 shield:264:265 scout:335:215 | 553 brute:719:272 spear:812:216 | 953 raider:1209:223 archer:1282:275',
    'rack:87:书肆石印 crate:348:旧日书箱 lantern:550:风灯 cart:903:小推车 stone:1236:后巷',
    (665,286,'一方空白印','顾怀安翻来覆去地看：刻上名字容易，要配得上，得用一辈子。'), limit=98)
add('c2s2', '汀洲 · 芦苇荡', 'river', 1730, 'chase',
    '80 raider:270:277 wolf:348:220 | 487 fire:809:219 scout:678:282 | 1060 raider:1284:250 wolf:1316:215 archer:1248:279',
    'boat:113:浅滩木船 stone:370:水痕 rack:729:渔架 tent:939:药农棚 boat:1336:芦丛孤舟 signal:1565:渡口',
    (918,215,'纱布裹着的药签','签上没有姓名，只有「渡口第三家」。穷人家搬一次，郎中得记一路。'), limit=106)
add('c2s3', '西山私矿 · 绞盘洞口', 'fort', 1620, 'destroy',
    '108 trap:353:265 shield:434:214 | 527 cart:863:273 spear:783:224 brute:971:214 | 1052 cart:1409:228 captain:1267:277',
    'lantern:137:矿灯 rack:349:木撑架 crate:631:石筐 lantern:905:长明灯 rack:1218:绞盘索 stone:1480:矿工刻痕',
    (1012,282,'铁叔的工牌','一面是工号，一面刻着几个歪歪扭扭的字：回家不误饭。'))

# 郡城风云。第三关后的选择在旧染坊直接改变玩法，而不只改结算对白。
add('c3m1', '临河郡 · 驿道', 'field', 1830, 'escort',
    '69 shield:276:229 archer:421:216 | 509 raider:690:231 fire:863:225 wolf:761:287 | 1088 spear:1372:252 bandit:1339:285 raider:1264:215',
    'stone:94:临河驿 cart:344:驿车 rack:581:路引告示 signal:797:郡守旗 hearth:1092:茶炉 tent:1416:驿亭 stone:1688:河界',
    (962,283,'十里邮','驿卒在邮袋里塞了张纸：官文急，娘要是问起，就说我也急。'), escort='驿道里民')
add('c3m2', '黄河 · 老渡口', 'river', 1230, 'defend',
    '461 raider:300:272 shield:932:219 archer:1052:226 | 461 crossbow:213:231 raider:975:278 spear:386:278 scout:1011:215',
    'boat:90:横江渡船 rack:314:桩绳 signal:657:旧渡旗 boat:902:小舢板 crate:1123:塌木箱',
    (751,215,'渡船名册','同一个名字划掉三回，又添回三回。船家不信一个人能死三回。'), guard=(654,'渡船'))
add('c3m3', '临河郡城 · 戏楼后街', 'town', 1870, 'chase',
    '82 spear:347:218 shield:268:278 | 540 assassin:779:244 crossbow:951:277 | 1090 captain:1344:218 scout:1377:288 spear:1292:243',
    'lantern:80:门头彩灯 rack:314:行头架 hearth:531:茶炉 bell:869:开场钟 lantern:1083:更灯 crate:1357:旧妆箱 cart:1612:夜车',
    (993,282,'褪色的一截红','是娘袖口上那一针。她从来不让线头露出来，除非盼你看见。'), limit=112)
add('c3m4', '临河 · 旧染坊', 'town', 1600, 'destroy',
    '80 spear:281:226 crossbow:438:275 | 489 shield:700:265 cart:887:215 | 923 captain:1147:276 cart:1319:219 scout:1256:250',
    'rack:51:晒布架 stone:356:染缸 crate:614:蓝草筐 rack:903:旧布幡 lantern:1187:后门灯 cart:1415:绸布车',
    (832,283,'染坊的旧号签','底下有道指甲刻的弯月。小时候迷了路，娘也在树上刻这个记号。'),
    variants={
        'rescue_sneak':dict(objective='timed',limit=90,solo=True,
            route_label='暗巷潜入 · 独行限时救人',
            **waves('110 scout:365:214 | 526 trap:772:245 | 996 assassin:1269:273')),
        'rescue_storm':dict(route_label='正面强攻 · 破两座绞盘车'),
        'rescue_ransom':dict(objective='escort',escort_name='柳氏',
            route_label='交粮换人 · 护母穿过染坊',
            **waves('149 scout:437:280 | 571 spear:834:219 bandit:971:272 | 1003 guard:1238:268')),
    })
add('c3m5', '黄帻营 · 符水法坛', 'shrine', 1960, 'boss',
    '57 fanatic:338:221 healer:497:276 | 560 monk:738:243 fanatic:836:280 healer:971:215 | 1130 hanbao:1449:247',
    'stone:92:祈雨石 altar:356:施水案 tent:573:病帐 signal:824:黄帻幡 bell:1081:警钟 altar:1308:法坛 hearth:1688:供火',
    (1021,281,'碗底的名','倒过来的空碗，碗底写着村名。若能回去，人也就不必在这里了。'), boss='hanbao')
add('c3s1', '芦苇滩 · 失马湾', 'river', 1790, 'escort',
    '90 wolf:304:218 wolf:411:275 | 462 raider:713:266 archer:878:228 | 1012 scout:1262:279 raider:1190:244 wolf:1320:210',
    'stone:95:旧蹄印 tent:248:草棚 rack:532:缰绳桩 boat:777:摆渡筏 signal:993:镖旗 cart:1273:残辕 rack:1560:归栏',
    (836,283,'裂成两半的铜铃','马六没说话。铃铛歪着响了一声，芦苇深处也响了一声。'), escort='马群')
add('c3s2', '野岭 · 破庙贼巢', 'shrine', 1480, 'destroy',
    '79 raider:273:215 scout:345:269 | 469 banner:826:241 brute:647:222 archer:792:214 | 914 trap:1165:264 banner:1302:214 scout:1221:243',
    'stone:73:无字碑 altar:392:断案 hearth:606:门前灶 tent:873:旧毡帐 bell:1031:裂钟 signal:1309:断旗',
    (812,286,'小木勺','勺柄上排着几道齿印。阿蛮说他那时饿极了，连「蛮」字也肯吃。'))
add('c3s3', '临河旧城 · 断墙', 'fort', 1280, 'defend',
    '450 crossbow:1015:226 spear:864:237 fanatic:254:289 | 450 captain:284:268 raider:831:222 monk:988:275 healer:152:279',
    'stone:89:旧军碑 rack:251:戍牌 signal:635:破旧纛旗 tent:854:残帐 hearth:1080:未熄的火',
    (770,284,'磨光的军牌','摸不出字了。周伯仍能一口气背出名字、籍贯，还有他爱唱的那支曲。'), guard=(635,'旧城缺口'))
add('c3s4', '黄河曲 · 水上戏船', 'docks', 1670, 'escort',
    '94 assassin:329:273 scout:441:220 | 493 shield:687:226 crossbow:845:214 | 944 assassin:1195:217 raider:1308:282 archer:1404:230',
    'boat:129:戏班住船 lantern:391:水中灯 rack:565:晾晒行头 bell:804:下场钟 crate:1025:小鼓箱 boat:1327:接应船',
    (749,283,'半面戏妆','匣中两支笔，一支描眉，一支记人名。沈青只把描眉的收回了袖子。'), escort='戏班众人')

# 州域争锋。步骑间保持大纵深；裴元用白马亲卫精英而非再增一位剧情 Boss。
add('c4m1', '朔州 · 砾雪前哨', 'snow', 1330, 'defend',
    '471 rider:1015:238 spear:319:271 frost:1140:281 | 471 rider:238:220 lancer:1014:265 frost:1122:212 scout:398:279',
    'stone:108:雪界 signal:345:北哨角旗 tent:667:前哨营帐 hearth:899:守军火盆 rack:1140:晒甲架',
    (787,218,'一片羊毛毡','剪成了一对鞋垫的样子。一只朝北，一只却朝南。'), guard=(667,'雪哨'))
add('c4m2', '冰河 · 水车营', 'snow', 1900, 'destroy',
    '94 spear:327:219 trap:410:273 frost:526:251 | 575 cart:956:219 rider:861:274 trap:764:236 | 1108 cart:1501:279 lancer:1347:230 frost:1602:214',
    'rack:96:水车轴 crate:351:松脂箱 stone:600:冰裂石 signal:838:工营旗 rack:1110:索盘 tent:1396:工匠帐 hearth:1647:炭火',
    (1049,284,'没装弦的木鸟','腹中藏着一张画：云、风和几个孩子，一个兵也没有。'))
add('c4m3', '断魂峡 · 南隘', 'snow', 2080, 'clear',
    '44 rider:378:269 frost:493:221 | 560 spear:748:270 trap:857:220 rider:947:251 | 1010 shield:1178:224 frost:1312:236 | 1382 lancer:1681:246 rider:1841:285',
    'stone:93:断魂碑 signal:320:山隘旌旗 stone:650:坠石 tent:876:伏兵残帐 rack:1155:折辕 hearth:1393:炭火 signal:1733:白马旗',
    (1241,213,'一条褪色的旧护腕','内面绣了个「裴」字。外面的泥点早洗净，里面的针脚却洗不掉。'))
add('c4m4', '朔州 · 南市药街', 'town', 1900, 'escort',
    '48 spear:319:269 frost:476:215 | 577 rider:874:273 crossbow:984:216 scout:782:229 | 1159 lancer:1413:240 rider:1524:282 frost:1638:219',
    'stone:84:南市界 hearth:377:煎药炉 rack:588:冻干药篓 cart:846:旧药车 lantern:1062:回春灯 tent:1360:义诊棚 stone:1669:城隘',
    (1051,283,'药铺掌柜的账','二十年前的欠条全没撕。末尾添了行字：若来还钱，一律说账丢了。'), escort='药车',
    variants={
        'save_clinic':dict(route_label='先保杏林 · 护送药车穿过骑阵'),
        'seize_pass':dict(route_label='先夺城隘 · 骑兵援路已断',
            **waves('48 spear:319:269 frost:476:215 | 577 crossbow:984:216 scout:782:229 | 1159 lancer:1413:240 frost:1638:219')),
    })
add('c4m5', '朔州北门 · 内瓮城', 'fort', 1970, 'destroy',
    '91 shield:313:242 cart:556:280 frost:471:217 | 624 rider:925:215 banner:1068:264 spear:844:280 | 1214 lancer:1482:269 cart:1646:225 trap:1575:282',
    'lantern:89:北门灯 rack:355:瓮城吊索 crate:633:石弹筐 signal:911:令旗 hearth:1184:火盆 rack:1446:车轴架 stone:1756:内城界',
    (1120,217,'瓮城暗记','墨羽指着两个刻痕说，这是城里匠人故意留的，一道关门，一道放人。'))
add('c4m6', '朔州牧府 · 白马台', 'snow', 1870, 'boss',
    '74 rider:397:272 frost:511:218 | 577 lancer:891:240 spear:822:279 frost:1023:219 | 1160 lvxiao:1518:247',
    'stone:64:上马石 rack:358:缰桩 hearth:575:铜炉 signal:829:白马大纛 tent:1062:亲卫帐 bell:1344:点兵钟 altar:1657:州牧台',
    (1115,280,'白缨','雪落满了掌心。直到进屋，才知道有一小绺白，是马的鬃毛。'), boss='lvxiao')
add('c4s1', '北地 · 踏雪归道', 'snow', 1740, 'escort',
    '77 wolf:328:221 scout:415:274 | 549 rider:887:286 frost:982:230 | 1080 rider:1407:217 lancer:1366:264 scout:1495:281',
    'stone:89:北地石碑 hearth:435:暖脚炭 tent:746:避风帐 signal:1014:白布旗 rack:1276:行李架 stone:1564:归乡路牌',
    (971,282,'小号的兵鞋','鞋是大人的样子，底却只有半个巴掌大。裴元把鞋翻过来，抖干净了雪。'), escort='战俘家眷')
add('c4s2', '冰川 · 横索桥', 'snow', 1800, 'destroy',
    '57 trap:320:251 trap:404:215 crossbow:468:283 | 528 cart:941:240 trap:779:277 frost:1021:210 | 1063 trap:1280:215 cart:1471:285 spear:1383:237',
    'rack:62:桥索 stone:274:冰缝 crate:521:木楔 rack:820:断索架 signal:1110:墨线标记 lantern:1439:风灯 stone:1638:北桥头',
    (997,284,'削去棱角的木楔','墨羽用拇指推了推：师父留的手。用手就能卸，不必再动刀。'))
add('c4s3', '朔州 · 梨杏堂', 'town', 1240, 'defend',
    '422 shield:794:270 scout:226:220 fire:934:282 | 422 lancer:823:233 assassin:217:281 frost:968:221',
    'lantern:104:青灯 tent:382:病榻 hearth:613:药炉 rack:881:晒药架 cart:1116:药车',
    (754,284,'医者的旧笔','笔杆上刻着一个「待」。掌柜说，郎中年轻时总嫌病家来得迟。'), guard=(613,'医馆'))
add('c4s4', '朔风驿 · 二十里亭', 'field', 2110, 'timed',
    '84 scout:328:220 wolf:410:272 | 542 rider:898:219 frost:990:283 | 1038 trap:1281:251 rider:1435:272 | 1496 duelist:1745:236 scout:1889:277',
    'stone:94:雪线 signal:372:第一亭 tent:772:第二亭 stone:1021:十里碑 rack:1296:拴马桩 signal:1590:第三亭 lantern:1869:驿灯',
    (1143,214,'一枚小竹管','密信早被取走。管底藏着一粒糖，纸上写着：爹，这回跑慢些。'), limit=98)

# 逐鹿中原。三场有名有姓的交锋分别强调破甲、阵地与反击。
add('c5m1', '中原 · 金麦道', 'field', 2080, 'escort',
    '55 scout:328:271 raider:391:219 | 454 rider:832:275 crossbow:883:222 | 949 elite:1165:251 spear:1300:279 banner:1371:211 | 1430 duelist:1705:218 raider:1817:272',
    'stone:85:麦田界 rack:387:谷架 cart:628:牛车 tent:899:歇脚亭 hearth:1164:田边灶 crate:1430:军粮 signal:1734:中军旗',
    (1015,284,'一把麦穗','风一吹，芒尖都朝一个方向倒。风停以后，哪一株也不肯矮下去。'), escort='麦田车队')
add('c5m2', '黄河大堤 · 石垒', 'river', 2020, 'boss',
    '87 hammer:332:252 crossbow:496:217 | 584 raider:825:279 banner:1018:221 spear:936:246 | 1220 xiangmeng:1551:247',
    'boat:95:堤下渡船 stone:319:石垒 crate:585:沙袋 signal:857:梁军旗 rack:1098:堤工木架 stone:1338:水位碑 tent:1684:先锋帐',
    (1129,280,'裂口的量斗','上面刻着守堤的人名。堤守住了，量斗倒是先给大水冲破了。'), boss='xiangmeng')
add('c5m3', '梁都郊外 · 八门坛', 'shrine', 2020, 'boss',
    '69 trap:312:276 monk:423:219 banner:531:263 | 603 elite:854:248 trap:941:214 crossbow:1063:278 | 1210 cuixuan:1551:242',
    'stone:78:生门 altar:310:景门阵案 signal:555:伤门幡 bell:854:杜门钟 stone:1127:休门 signal:1393:阵眼坛幡 altar:1731:军师案',
    (1085,214,'八门图的背面','正面画生死八门，背面是梁都各处坊市的水井。原来军师也怕打完了没水喝。'), boss='cuixuan')
add('c5m4', '梁都 · 夹城马道', 'capital', 2090, 'clear',
    '45 rider:431:215 elite:308:269 | 531 lancer:814:283 frost:973:217 scout:765:227 | 1020 hammer:1302:232 crossbow:1465:272 | 1531 lancer:1768:251 rider:1883:214 rider:1947:284',
    'stone:84:瓮城门 rack:339:马索 lantern:631:望楼灯 signal:956:残存白马旗 tent:1226:骑卒帐 hearth:1525:马夫火盆 bell:1808:内城钟',
    (1229,282,'旧主的鞍扣','两面不同的花押，用的是同一块铁。兴亡不过换了个面儿。'))
add('c5m5', '梁都 · 前殿', 'capital', 2130, 'boss',
    '95 elite:385:271 spear:497:223 | 560 guard:746:228 crossbow:889:216 scout:828:285 | 1201 liang:1583:252',
    'lantern:111:殿前长灯 stone:319:下马碑 signal:608:梁旗 bell:821:铜钟 crate:1090:典册箱 hearth:1377:鼎火 altar:1804:王案',
    (1112,281,'旧草绳','玉匣里没有金印，只有一截打过死结的草绳。梁崇也穿过草鞋。'), boss='liang')
add('c5s1', '柳河 · 桥洞下', 'river', 1670, 'clear',
    '70 raider:260:230 scout:327:282 | 520 bandit:798:215 archer:872:282 raider:709:273 | 996 duelist:1233:273 assassin:1362:219',
    'stone:66:桥墩 boat:298:断桨船 tent:578:桥下住棚 hearth:887:残灶 lantern:1204:灯笼架 rack:1405:破草席',
    (1061,212,'无籍名帖','没有官印，只有一个红指头印。老人说，手指长在自己身上，总不至于丢。'))
add('c5s2', '梁都 · 敛兵场', 'fort', 1830, 'destroy',
    '117 elite:372:255 crossbow:569:214 | 626 hammer:824:277 cart:968:222 trap:780:218 | 1080 guard:1359:246 banner:1503:278 cart:1584:214',
    'rack:101:堆甲架 signal:366:收缴旗 crate:540:旧兵箱 cart:811:木车 hearth:1143:熔炉 rack:1386:坏弦架 bell:1651:封场钟',
    (1026,279,'折弯的腰牌','牌上刻着「临时征调」。弯口的铁锈有七八年了。'))
add('c5s3', '梁都南津 · 运粮渡头', 'docks', 1380, 'defend',
    '487 raider:243:227 guard:895:230 crossbow:1038:218 | 487 elite:986:218 raider:343:273 fire:219:224 spear:1100:285',
    'boat:107:渡船 cart:367:粮辎 signal:688:粟字旗 crate:893:粮篓 rack:1168:索桩',
    (771,282,'绳结上的小铃','每卸完一车就响一次。渡头的孩子说，从前听铃吃饭，如今听铃才敢睡。'), guard=(688,'粮船'))
add('c5s4', '旧王陵 · 地宫', 'shrine', 1940, 'escort',
    '96 trap:339:272 assassin:462:217 | 612 duelist:883:271 trap:942:219 guard:1109:238 | 1156 assassin:1444:226 guard:1556:274 trap:1621:213',
    'stone:110:王陵碑 lantern:378:长明灯 bell:593:磬钟 altar:841:石案 lantern:1143:殉灯 stone:1375:空白碑 hearth:1658:烧纸盆',
    (1058,282,'抹去姓氏的族谱','一页薄纸抵得上几座城。鹿鸣却只问：山里引火，够不够一顿饭？'), escort='鹿鸣')

# 天下归一。都城东门、暗巷、御道、宫门，再回到第一口灶。
add('c6m1', '王都东门 · 瓮城', 'capital', 1430, 'defend',
    '524 elite:1055:274 spear:336:218 crossbow:1196:219 | 524 hammer:971:266 rider:265:217 assassin:1052:215 | 524 guard:1088:276 elite:330:221 crossbow:193:285 duelist:1213:213',
    'lantern:97:城楼灯 signal:348:王旗 bell:725:告警钟 cart:957:残车 hearth:1218:守夜火盆',
    (860,284,'百姓的门栓','一户人家拆了门栓，送到城门。背面还刻着孩子每年春天的身高。'), guard=(725,'东城门'))
add('c6m2', '王都内城 · 灯影巷', 'capital', 1990, 'escort',
    '74 assassin:316:219 scout:420:281 | 539 fire:978:219 duelist:822:270 | 1042 elite:1281:218 crossbow:1460:276 | 1530 guard:1726:275 assassin:1791:218',
    'lantern:80:巷灯 hearth:344:倒灶 rack:614:临街晒架 stone:827:石桥 cart:1121:空屋车 tent:1473:避难棚 lantern:1747:平安灯',
    (1027,283,'搪烟的布巾','人群从你身边挤过，每个孩子都系着一角红布。可娘明明只有两只手。'), escort='街坊')
add('c6m3', '王都 · 御道长街', 'capital', 2200, 'chase',
    '61 rider:431:228 guard:348:278 | 508 elite:797:215 banner:988:271 crossbow:928:225 | 1035 assassin:1336:278 trap:1431:217 | 1516 duelist:1783:244 elite:1811:282 guard:1701:215',
    'stone:90:长街界 signal:404:断旗 bell:646:警钟 lantern:920:灯柱 rack:1150:内城木栅 hearth:1406:烽盆 cart:1677:御车 stone:1954:宫门外',
    (1231,280,'空竹筒','城头等着的那道王命，压根就没有写。有人把空筒一路传了过来。'), limit=128)
add('c6m4', '王都宫门 · 天将明', 'capital', 2200, 'boss',
    '89 guard:394:271 elite:452:219 | 656 duelist:936:220 hammer:1046:277 crossbow:1145:223 | 1338 final:1701:248',
    'stone:111:问名石 signal:407:王纛 lantern:691:将熄的灯 bell:933:寅时钟 altar:1222:无人祭案 hearth:1514:余烬 stone:1940:宫门',
    (1168,283,'柳溪的一粒米','指头捻开衣襟里的布袋，竟还有一粒。长路走到这里，也没舍得吃。'), boss='final')
add('c6s1', '王都 · 夜市', 'capital', 1880, 'clear',
    '45 fire:409:276 assassin:316:214 | 569 scout:799:275 fire:963:223 fire:1034:279 | 1099 duelist:1374:216 fire:1544:278 elite:1466:244',
    'lantern:84:灯市口 rack:386:花灯架 hearth:639:汤饼摊 cart:924:糖人车 crate:1164:空摊箱 tent:1493:市棚 lantern:1731:尾灯',
    (1040,212,'一串糖人','小贩捏了个戴高冠的人，糖化了，高冠先塌。旁边的孩子笑得直打跌。'))
add('c6s2', '南郊 · 归雁苇塘', 'river', 1920, 'escort',
    '65 raider:309:272 archer:537:221 | 587 spear:868:216 rider:1014:275 | 1080 assassin:1325:271 raider:1480:218 crossbow:1580:277',
    'stone:112:南郊界 boat:340:苇塘舟 tent:655:歇脚棚 rack:866:渔架 hearth:1149:饭灶 cart:1412:返乡车 stone:1688:柳溪方向',
    (938,281,'饭票的背面','有人画了张歪歪扭扭的家乡图，没画山河，只画了门口那口井。'), escort='返乡百姓')
add('c6s3', '柳溪村 · 老槐树', 'home', 1160, 'defend',
    '401 raider:760:214 scout:190:271 wolf:831:275 | 401 brute:799:269 fire:941:281 duelist:213:214',
    'stone:84:柳溪旧碑 rack:348:晾衣杆 hearth:575:旧屋灶 cart:799:收粮车 lantern:1048:新灯',
    (680,281,'补好的针线匣','红布少了一块。匣子里多了十二种颜色的线，团成一团，怎么也分不开。'), guard=(575,'柳溪老屋'))


# Localised variant names attach to the combat archetype, retaining its stats
# and bestiary identity while placing it in the correct faction/scene.
VARIANT_NAMES = {
    1: {'shield':'黑风藤牌手','raider':'押送头子'},
    2: {'spear':'缉饷差役','bandit':'收饷打手','brute':'县尉力士','fire':'纵火打手','archer':'衙前弓手','raider':'负箱逃卒'},
    3: {'shield':'郡兵刀盾手','guard':'郡守私卫','bandit':'拦路劫匪','archer':'河滩弓手','fire':'掷火悍匪'},
    4: {'spear':'朔州步卒','shield':'朔州盾卒','fire':'纵火军士','assassin':'北军暗哨'},
    5: {'spear':'梁营枪卒','rider':'白马残骑','lancer':'白马旧部','frost':'北关旧部','bandit':'敲诈恶徒','archer':'游弓客','monk':'执阵使'},
    6: {'rider':'梁氏残骑','spear':'梁氏枪卒','fire':'夜市纵火者','brute':'乱军力士','archer':'江上弓手','guard':'叛军铁卫'},
}
LEVEL_NAMES = {
    'p2ridge':{'shield':'竹岗藤牌手','archer':'望风弓手','cart':'吊寨绞盘车','crossbow':'索寨弩手','trap':'封道地刺'},
    'p2ford':{'brute':'扛船力士','raider':'截渡悍匪','scout':'滩头游哨'},
    'p2store':{'fire':'烧粮贼','bandit':'守窖喽啰','brute':'搬粮力士'},
    'c1m3':{'cart':'寨门绞盘车'}, 'c2s3':{'cart':'私矿绞盘车'},
    'c3m4':{'cart':'闭门绞盘车','bandit':'染坊打手','assassin':'染坊暗卫'},
    'c3s2':{'banner':'贼寨令旗'}, 'c4m2':{'cart':'冰河机车'}, 'c4m3':{'lancer':'裴元'},
    'c4s2':{'cart':'桥索机关'}, 'c5s4':{'guard':'王陵守卫'},
    'c6m2':{'fire':'内街纵火者'},'c6s3':{'fire':'纵火乱兵'},
}
# Apply in-place layout deltas before enemy aliases are attached, then attach
# new field anchors after the original definitions. Authors own disjoint chapters.
FLOW = []
for name in ("flow_early","flow_mid","flow_late","act_encounters"):
    src = ROOT/(name+".py")
    if not src.exists(): continue
    spec = importlib.util.spec_from_file_location(name,src)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    module.apply(levels)
    FLOW.append(module)
for level in levels:
    if level["id"] == "p1":
        level["waves"][0][0].update(name="黑风前锋", hp=90)
    names = {**VARIANT_NAMES.get(level["chapter"],{}), **LEVEL_NAMES.get(level["id"],{})}
    for scenario in [level, *level.get("variants",{}).values()]:
        for entries in scenario.get("waves", []):
            for entry in entries:
                if entry['id'] in names:
                    entry['name'] = names[entry['id']]
                if entry.get('name') == '裴元': entry['hp'] = 144

# Black Wind: absolute trigger coordinates keep these links unambiguous even
# when a checkpoint stores only the tail of the waves/triggers arrays.
FIELDS = {
    'p3': dict(kind='watch', rush=1.22, sweep=1.32),
    'c1m1': dict(kind='rockfall', traps=[
        dict(gate=100,x=226,y=235,warning=1.10),
        dict(gate=512,x=643,y=253,warning=1.06),
        dict(gate=959,x=1087,y=276,warning=1.08),
        dict(gate=959,x=1223,y=220,warning=1.04),
    ]),
    'c1m2': dict(kind='bamboo', gate=515, split=244, length=104),
    'c1m3': dict(kind='winch', anchors=[
        dict(gate=471,x=636,y=216,cart=862),
        dict(gate=921,x=1146,y=282,cart=1306),
    ]),
    'c1m4': dict(kind='brazier', warning=1.23, burn=1.88, interval=4.9, count=3),
}
for level in levels:
    if level['id'] in FIELDS:
        level['field'] = FIELDS[level['id']]

legacy_fields = {level["id"]:deepcopy(level["field"]) for level in levels if "field" in level}
for module in FLOW:
    if hasattr(module,"link_fields"):
        module.link_fields(levels)
for level in levels:
    prior = legacy_fields.get(level["id"])
    if prior is not None and prior != level.get("field"):
        level["legacy_field"] = prior

# Weather is chosen as part of the route and is never randomised on retries.
WEATHER = {
    'ashes': 'p1 c1m4 c2s3 c3m5 c4m5 c5s2 c6m1 c6m2 c6s1',
    'wind': 'p2 p2ridge c1m1 c1m3 c2m2 c2m3 c3m1 c3s1 c4s4 c5m1 c5m2 c5m4 c5s3 c6m3',
    'rain': 'p2ford c2m5 c2s2 c3m2 c3m3 c3m4 c3s3 c5m5 c5s1 c6m4',
    'fireflies': 'p3 p2store c1m2 c1s2 c3s2 c3s4 c5m3 c5s4 c6s2',
    'petals': 'c1s1 c2m1 c2m4 c2s1 c6s3',
    'snow': 'c4m1 c4m2 c4m3 c4m4 c4m6 c4s1 c4s2 c4s3',
}
for i in levels:
    options = [key for key, ids in WEATHER.items() if i['id'] in ids.split()]
    assert len(options) == 1, (i['id'], options)
    i['weather'] = options[0]

def write():
    dest = ROOT/'levels.json'
    dest.write_text(json.dumps(levels, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')

if __name__ == '__main__': write()
