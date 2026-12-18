# 《布衣天下》战斗接口

`preload("res://combat/battle.gd").new()`，由场景持有；纯逻辑，未依赖场景树、输入轮询或渲染器。角色画面锚点为脚底，单位为 640×360 逻辑像素。所有时间均为秒。

- `setup(level,profile)` 初始化一关。`step(dt, input)` 传现场正向时间；暂停时不调用。120Hz 固定步长，单次最多补 0.25 秒；每次调用清空 events，调用后先复制事件再绘制。横向范围 36..width-36，纵深 204..297。对象修改会直接影响模拟，渲染层不要写入。
- `input`：x/y（上负下正），attack 按下立即挥击，连按四段，按住 0.39 秒松开或满 0.79 秒自动重击；开启 auto_attack 则持续连斩。jump、dodge、parry、skill_a、skill_b、swap、assist、combo、heal、heavy 均为按下边沿。闪避按输入方向，静止时朝前。合击需指定随行与后备组合。weapon 为 blade、spear、heavy、bow。
- 街机试玩：满气（energy≥99.9）且武技二冷却就绪可用同系强化，消耗满气。四连尾式或重击命中可挑飞普通敌兵；追跳后两次普攻分别追斩、砸落。角色及敌人的 x/y 为地面脚下坐标，z 是高度，地影仍用 y。
- level：chapter、width、waves（每波为 {id,x,y} 数组）、triggers（按波 x）、exit（可选，最终需走到此处）、start（可选，检查点 x）、objective（clear / boss / chase / defend / timed / destroy / escort）、guard_x、guard_name、guard_hp、escort_name、boss、limit。affix 可选 haste / armor / rage。具体可用 ID 见 catalog.gd。boss 在 waves 已有时不会重复生成。重复 trigger 支持定点连续守卫。关内有效敌人未退去前，屏障阻止玩家提前冲到下一场。
- profile：level、difficulty（0/1/2）、weapons（数组，至多两把）、companion、reserve（中文名、1..12、"1".."12"、拼音 ID 均可）、max_hp、attack、atk_bonus（额外百分比，0.1 为 10%）、defense（0–0.68 为减伤，小于等于 1；如传 10 则算 10/(140+10)）、break_mult、speed_mult、ally_mult、forge（武器→锻造级，单级 +2%）、nodes（武器→已学节点索引列表 0–5，含末段 +10%、技一耗气 −3、技二耗气 −5、重击削韧 +12%、技一与技二分别增伤 12%）、mastery（武器→等级）、talent（随行天赋级）、bond_unlocked、auto_attack、pots。均可选。
- `checkpoint()` 返回最近波界的序列化记录，可 JSON 存盘。`resume(data,profile)` 载入波界，`retry()` 原地用当前 profile 重开本波。也可像主场景那样直接 setup 截取后的 waves + triggers 与原地图 start，均不保留一半落地的命中。失败判断 `lost` + `reason`，成功 `won`。镜头追随 player.x 即可。
- 运行中状态：clock（游戏内战斗秒，受慢动作影响）、scene_time（模拟真实时间）、slow / hitstop / combo_time（剩余慢放 / 顿帧 / 合击演出时长）、wave（从0开始，未触发第一波是 -1）、total_waves、left_bound/right_bound、exit_x、active、ready_exit、objective_label、cue/cue_time、champion、stats、bond_name、reserve_name。
- player、ally、escort 和 enemies 元素均有 id / x / y / pose / face(±1) / t（姿态已过秒）/ hp / max_hp / flash / stun / inv（剩余秒）/ combo / weapon / name / dead。无随行、无保护目标时为 {}。敌人 id 是兵种、uid 是唯一编号。player 有 energy、bond（各 0–100），skill_a/skill_b 名称及 skill_a_cost/skill_b_cost，skill_a_cd/skill_b_cd、assist_name、assist_cd、combo_name、dodges、dodge_cd、charge（0..1）、rolling、parry、ward、surge、haste、slow_time、chain / chain_time、pots。敌人另有 wind / wind_max、red（红色可弹反）、target_x/y（锁定点）、boss、phase、guard/max_guard、broken、exposed、sealed、rally、action / action_name、reach / lane。轨迹参照 catalog.gd 的 MOVES。破防 3 秒，每次破防首次玩家命中自动追加追击伤害。
- shots：{x,y,vx,vy,kind:"arrow"/"frost",friendly,source,face,pierce,heavy}，x/y 为脚底地面方向，绘制时上移约 24px；hazards：{x,y,rx,ry,delay,delay_max,duration,duration_max,friendly,kind}，命中为椭圆，delay>0 是预警，归零为激活，duration 为余时。敌方 kind: fire,seal,coin,quake,wall,storm,shadow；友军 rain,smash,pierce,turret,bond。
- events 每条基底 {type,x,y,text,amount,id}，id 通常是角色、武器或效果类别，text 允许为空。wave / clear / exit / win / lose / swap / guard / parry / dodge / perfect / swing / slash / skill / hit / block / break / execute / kill / hurt / down / phase / wind / enemy / shot / burst / assist / ally / combo / mend / rally / heal / error / flee。swing,skill,slash 另有 action,face；slash 另有 reach,sweep。hit,block 附 source,heavy,lethal,critical,face，伤害数字显示在 hit、block、hurt 上，kill、execute 不要重复显示数字。hurt.target 取 hero / mother / supply。enemy,wind 有 action,face；wind.red=可弹反，wind.duration=蓄力期。burst.id=hazard.kind，含 friendly,reach,lane。assist.id=伙伴名，含 auto,fx,fy。combo.id=后备伙伴名，另有 ally,duration，text 为合击名。
- 效果与触发：严禁以画面替代碰撞。预警判定点和延时都由战斗逻辑给出；完美闪避、强韧断裂、弹反、技能与合击均实际改变战斗结果。英雄倒地后起身免疫，不设永久损失。

## 序章与黑风山

- 在暂停和应用失焦时调用 `cancel_input()` 丢弃缓存输入与未释放蓄力；已挥出的招式保留原命中帧。暂停菜单切换连点普攻时用 `set_auto_attack(enabled)`，作用于本场及原地重试。
- 关卡可选 `field`。机关按绝对触发坐标配对，续战时不依赖裁切前的波次序号。`terrain` 事件的 id 为 rockfall / rock_hit / shade / road / winch / brazier / fire_hit；命中、伤害和破防仍走既有战斗事件。仅绘制 `field` 和 `hazards`，不在表现层重复判定。
- p3 的奔袭与二阶段横扫有更长的起手，可提前破防打断。二阶段首次横扫时还会割绳落粮：锁定起手时的脚下位置，贴近后跳起或让开，可令跛脚七自己中招，触发正常破防与追击。半血时若已破防，这招不再发动；期间击破或击倒他也可阻止落袋。事件为 terrain(watch_rope / watch_hit / watch_cut)，地面效果走 quake，来源 watch_grain。c1m1 的落石伤及敌我。c1m2 岔口按脚下位置选路，上路少一名掷火贼，下路护村民四秒；选定后把 `stage.bamboo_route` 随检查点保存。c1m3 靠近金桩时按 `interact` 拔栓，也能直接击破绞盘车。c1m4 二阶段火盆落点在预警时锁定，可引敌踏入破防；同一片火不会对同一敌人重复削韧。

## 无窗口验证

从 Godot 项目根运行（Godot 4.7.2）：

```sh
godot --headless --path . -s combat/test_routes.gd -- all 1 60 blade mixed
godot --headless --path . -s combat/test_routes.gd -- c6m4 1 60 blade mixed trace
godot --headless --path . -s combat/test_mechanics.gd
godot --headless --path . -s tests/stronghold.gd
```

模拟以方向和普通玩家按键推进，不改关卡内数据。理想反应的脚本时长不能代替新玩家盲测，也不含对话、营地、收集与重试。本模块不处理商店、伙伴招募、存档扣费、场景音画和触控，以上由主场景调用。
