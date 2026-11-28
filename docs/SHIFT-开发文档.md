# SHIFT · 开发文档 v0.2

> 一款以「店铺经营 + 语言理解」为核心的 3D 叙事经营游戏。
> 目标赛事：GitHub Game Off（主题 **SHIFT**）· 引擎：Godot 4.6 · 单人开发
>
> **本版三个决定**：① 先做**原型**，只验证「手感 + 排队」；② 游戏**英文版**（UI 与文案全部英文，见附录 D）；③ **客人用 2D 立绘**，贴在 3D 店里（规格见 §9.1）。
>
> 文档语言：中文说明 + 英文游戏文案。标 ⚠️ 的是待你拍板的。

---

## 目录

- [0. 一页速览](#0-一页速览) · [0.1 这一版改了什么](#01-这一版改了什么) · [0.2 第一优先级](#02-第一优先级原型本周)
- [1. 原型冲刺：手感 + 排队](#1-原型冲刺手感--排队)
- [2. 主题：SHIFT 的四层读法](#2-主题shift-的四层读法)
- [3. 叙事（英文旁白）](#3-叙事英文旁白)
- [4. 核心循环](#4-核心循环)
- [5. 系统设计](#5-系统设计)
- [6. 内容脚本：4 天 10 位客人](#6-内容脚本4-天-10-位客人)
- [7. UI / UX](#7-ui--ux)
- [8. 技术设计](#8-技术设计)
- [9. 美术（2D 客人规格 + 现有资产）](#9-美术2d-客人规格--现有资产)
- [10. 音频](#10-音频)
- [11. 排期](#11-排期)
- [12. 风险与预案](#12-风险与预案)
- [13. 验收标准与 QA](#13-验收标准与-qa)
- [14. 发布清单](#14-发布清单)
- [附录 A](#附录-a--词根全表24-格) · [B](#附录-b--配方全表) · [C](#附录-c--数据json) · [D](#附录-d--英文文案全表) · [E](#附录-e--美术交付清单可整段发给画师) · [F](#附录-f--待定)

---

## 0. 一页速览

| 项目 | 内容 |
|---|---|
| **一句话** | You run a bar in a seam between worlds. Every night the shop *shifts* deeper, and every night the guests' glyph-language gets more crooked — turn it straight, read it, brew it. |
| **核心动词** | Turn straight（转正）· Read（解读）· Brew（炼制）· Serve（出餐） |
| **一句话玩法** | 客人说图形语（歪的）→ 你在符文盘上把它转回正确档位 → 查书拼句 → 拿料 → 控温炼制 → 端上祭坛 |
| **语言** | 游戏内**全英文**（字形语言无文字，天然跨语言） |
| **客人表现** | **2D 立绘**（`Sprite3D` 公告板）贴在 3D 体素店里，3 表情 |
| **一周目** | 20–30 分钟（4 天 / 10 位客人） |
| **操作** | 鼠标点选 + `A/D` 旋转 + `Space` 稳住/加热 + `E` 交互 |
| **平台** | Windows + Web（itch.io）→ **必须 Compatibility 渲染器**，见 §8.8 |
| **当前阶段** | **原型周**：只做手感与排队，见 §1 |

**设计三原则**

1. **Readable**：玩家做错时必须能在屏幕上找到原因，不能是"我不知道为什么错了"。
2. **No memorizing**：翻译书是查阅工具，不是背诵测试；难度来自**组合**与**时间**，不来自记忆量。
3. **No twitch death**：QTE 只决定「信息有多清楚」，不决定生死。失败 = 变更难，不是变死。

---

## 0.1 这一版改了什么

| 改动 | 原因 | 影响面 |
|---|---|---|
| **原型优先** | 这类游戏死在"QTE 不好玩"和"排队很烦"两件事上，必须先验证再堆内容 | 新增 §1，排期重排（§11） |
| **英文版** | Game Off 是英文社区；图形语本身无语言，UI 翻英文成本极低 | 全部文案改英文 + 本地化管线（§8.7） |
| **2D 客人** | 你提供 2D 美术；省掉建模/绑骨，出图即接入，表情切换便宜 | §5.2、§8.4、§9.1 |

> **范围纪律**：原型周只允许改 §1 列的东西。任何新点子写进 `IDEAS.md`，不进代码。

---

## 0.2 第一优先级：原型（本周）

原型不是"demo"，是**一个问题机器**：用 5 个人、每人 10 分钟，回答"转正爽不爽、排队烦不烦"。原型通过标准写在 §1.6，不通过就按 §1.6 的方案改，而不是继续加内容。

---

## 1. 原型冲刺：手感 + 排队

### 1.1 原型必须回答的 4 个问题

| # | 问题 | 怎么量 |
|---|---|---|
| Q1 | **转正那一下爽吗？** | 5 人试玩后主观评分（1–5）≥ 4；观察是否有"再转一次"的自发行为 |
| Q2 | **排队是紧张还是烦？** | 抱怨次数 ≤1 次/人；能否说出"谁最急"；忙碌感的评分 3–4（不要 5） |
| Q3 | **60 秒内能懂「朝向=含义」吗？** | 首次见到 `□0→□90` 对照题，≥80% 的人答对 |
| Q4 | **2D 立绘放 3D 店里成立吗？** | 是否有人问"为什么他们是纸片"（若不是剧情需要，就是失败） |

### 1.2 手感：QTE 参数与目标

所有数值走**一个 `Tuning` 资源**（`res://data/tuning.tres`），运行时可调，F1 打开调试面板直接拖；试玩当天只改这里，不改代码。

| 参数 | 原型值 | 可调范围 | 作用 |
|---|---|---|---|
| `qte_slot` | 90° | 固定 | 语言结构（0/90/180/270 四档） |
| `qte_tolerance` | 12° | 6–20 | 完美判定窗口，越小越"硬" |
| `qte_hold` | 0.35 s | 0.2–0.6 | 稳住时长，决定紧张度 |
| `qte_snap` | 90% | 60–100 | 吸附强度，决定"咔哒"感 |
| `qte_snap_radius` | 30° | 20–45 | 离卡槽多近开始吸 |
| `qte_drift` | 0 | 0–4 °/s | 后期难度（原型关掉） |
| `qte_per_word` | 5 s | 3–8 | 每个词的时限 |
| `patience_front` | 1.0× | 0.6–1.4 | 前台客人耐心消耗速度 |
| `patience_wait` | 0.6× | 0–1.0 | 排队客人耐心消耗速度 |
| `queue_max` | 3 | 2–4 | 同时在场的客人数 |
| `brew_green` | 25 | 10–40 | 坩埚绿区宽度 |
| `brew_hold` | 3.0 s | 2–5 | 需要稳在绿区的累计时间 |

**手感目标（可测）**

- 新手 3 次尝试内能锁住第 1 个词：≥90%
- 熟练后单词判定 ≤2.5 s
- "咔哒"满足感主观评分 ≥4/5
- 60 秒内 80% 的人能说出"朝向改变含义"

**三个必须做到位的反馈（四件套：音效 / 缩放 / 粒子 / UI）**

1. 吸附瞬间：图形缩短 2px + 一圈白色方框闪一下 + "click"
2. 稳住成功：金色描边 + 轻微升调 + 词条飞入左页
3. 整句读完：几个图形连起来发光 → 英文短句浮现（"Tomato · Vinegar · Hot"）

### 1.3 排队：规则、参数、目标

**槽位**（3 个，全部在柜台一侧，玩家视角可一眼看全）

```
[门]        [Wait2]   [Wait1]   [Front]  ← 柜台
              ↑          ↑         ↑
           剪影+？    立绘+耐心环  立绘+耐心环+说的话
```

- 入队：客人从门口 `Tween` 走到队尾（0.4 s，`ease-out`）。
- 前移：前台离开后，队列整体前移一格（0.35 s），每人依次触发一次「小跳」。
- 耐心：前台 `1.0×`，排队 `0.6×`；**打开翻译书 / QTE 时全部冻结**。
- 溢出：第 4 位只能在门口等（剪影 + `?` 气泡，耐心 `0.45×`）。
- 说的话：**只有前台客人显示图形**；排队客人显示 `?`。玩家要"看人脸色"来判断该先处理谁。
  - ⚠️ 可选的"预告开关"：让排队客人也显示淡淡的图形，降低难度、提高规划感。原型里做开关，试玩对比（这是 Q3 之外的第五个问题，见 §1.6）。

**排队目标**

- Day 2 内至少出现 2 次"两人同时在场"（有压力才有经营感）
- 玩家能一眼指出谁最急（耐心环 + 表情）→ 观察手指是否指向最急的人
- 「忙不过来」的抱怨 ≤1 次/人（超过 → 降 `patience_front` 到 0.85×）
- 失败率（客人流失）在原型里 10–25%（太高是难，太低是无聊）

**2D 立绘在 3D 场景里的三条硬规则**（详见 §8.4）

1. 立绘**永远面向相机**（`Sprite3D.billboard = Enabled`），不随客人转向。
2. 立绘高度一致（约 1.1 m），脚底线与柜台桌面平齐；不同客人只用 x/z 区分前后。
3. 立绘 `texture_filter = Nearest`、`alpha_cut = Discard`，避免半透明排序闪烁。

### 1.4 五天冲刺（原型周）

| Day | 交付 | 验收（当天必须能演示） |
|---|---|---|
| **D1** | Input Map、`scenes/shop.tscn` 迁移、射线点选、HUD 灰盒、`Tuning` 资源 + F1 面板 | 能点坩埚/书/祭坛，弹出灰盒面板 |
| **D2** | QTE 白模：旋转、吸附、稳住、三档判定、反馈四件套（占位音） | 单机能转 5 个词，手感可调 |
| **D3** | 2D 客人 + 队列：3 槽位、入队/前移/离开、耐心双速率、表情切换 | 3 个占位客排队，走得顺、看得清 |
| **D4** | 坩埚控温 + 出餐判定 + 单日循环（3 客 → 日结） | **能完整玩完"一天"** |
| **D5** | 试玩版构建 + 5 人测试 + 调参 + 决策 | 记录表填满，§1.6 判定通过/不通过 |

> 每天结束必须能跑、能录屏。**允许丑，不允许断**。

### 1.5 试玩协议（D5 执行）

- 5 人（不认识项目的人），每人 10 分钟，**不解释玩法**，只说一句 "You run this bar. Serve them."
- 观察（不打断）：手在哪停、先看哪、什么时候皱眉、什么时候笑
- 记录：
  | 指标 | 采集方式 |
  |---|---|
  | 每个图形的耗时 / 档位 | 自动写 `user://playtest.csv`（§8.6） |
  | 首次锁定用时 | 同上 |
  | 流失客人次数 | 同上 |
  | 主观 3 问（1–5） | 试玩后口头问 |
  | 3 句原话 | 手记 |
- 三个主观问题（英文提问，方便测英文版）：
  1. *How did it feel to snap the glyph into place?*
  2. *Was the queue stressful in a good way, or just annoying?*
  3. *What do you think the rotated shapes mean?*

### 1.6 通过 / 不通过

| 判定 | 条件 | 动作 |
|---|---|---|
| **通过** | Q1≥4 且 Q2 抱怨≤1 且 Q3≥80% | 进入内容周（§11） |
| **手感弱** | Q1≤3 | 只改 `qte_hold`↓、`qte_snap`↑、加强四件套，**别加新机制**，重测 3 人 |
| **排队烦** | Q2 抱怨≥2 或流失>35% | `patience_front`↓、`queue_max`→2、开"预告开关"、把排队客人的 `?` 换成淡图形 |
| **看不懂** | Q3≤60% | 加"同屏对照"教学：`□0` 番茄 → 转 90° 变蘑菇，同时出现，强制点一次 |
| **纸片出戏** | Q4 有人问"为什么是纸片" | 换风格（描边加重、给立绘加投影、换成"影子戏"框）或把立绘只在对话 UI 里用 |

### 1.7 原型里明确**不做**的东西

叙事、4 天、10 位客人、升级、存档、音乐、结局、真美术、粒子打磨、手柄支持、多语言。
原型只有：**1 天、3 位客人、6 个词根、2 个配方、1 个坩埚、1 个出餐台、灰盒 UI**。

---

## 2. 主题：SHIFT 的四层读法

赛事很看主题贴合，所以主题必须长在**玩法动词**里。

| 层次 | 含义 | 在游戏里 |
|---|---|---|
| **轮班** | 上工、交接 | 4 个营业日；每天开店 → 营业 → 打烊 |
| **位移** | 挪动位置 | 每天日落整间店往缝里"移位"一次，场景逐日变化 |
| **错位** | 偏、斜 | **核心玩法**：客人发出的图形是歪的，玩家把它 shift 回正确档位 |
| **转变** | 变成别的 | 结局由玩家自己"翻译"出来：留下还是离开 |

> 关键设计：**同一形状，朝向不同含义不同**（§5.3）。所以"把它转正"= 把语言 shift 回该在的位置。**玩法即主题**。

---

## 3. 叙事（英文旁白）

**设定**：两个世界之间有一道缝。缝里长出一家店，只在天黑后出现，做异乡客的生意。店每天日落 **shift** 一次，往缝的深处挪一段——所以客人一天比一天怪，语言一天比一天歪。

**玩家**：新店主。上一任店主只留下三样东西：一本翻译书、一锅永远温着的汤、一张纸条 —— *"If you can hear it, you can stay."*

| 天 | 英文旁白（开场各 2 句，无配音） | 中文参考 | 店面变化 |
|---|---|---|---|
| 1 | "The shop is in the seam. On the first night, the sign lit itself." | 店在缝里。第一夜，招牌自己亮了。 | 正常暖灯 |
| 2 | "After sundown the street moved back half a meter. I counted three times." | 日落之后，街往后退了半米。我数了三遍。 | 窗外变虚无 |
| 3 | "Tonight's guests have a second bend in their glyphs." | 今晚的客人，图形上多了第二道弯。 | 房间变窄、灯变冷 |
| 4 | "The seam is closing. Tonight they'll come early." | 缝在合。今晚他们会早到。 | 墙皮剥落、屋外是星 |

**结局（英文）**

- 选 `◎0` 留下：*"Somebody has to be in here before it closes."* → 招牌换成玩家名字：`[YOUR NAME] · OPEN`
- 选 `◎180` 离开：灯灭、书合上、镜头退出门缝 → 最后一行是纸条上的手写字：*"If you can hear it, you can stay."*（暗示上一任店主也这样走了）

> 叙事原则：**不解释设定**。所有句子都是店主的碎碎念，最多 3 行，不打断操作。

---

## 4. 核心循环

```
┌─ 30 秒：一位客人 ───────────────────────────────────────┐
│ Guest speaks (crooked glyphs) → open the book            │
│   → QTE: turn each glyph back to its slot                │
│   → read the 4 slots → your order (ingredients + heat)   │
│   → grab ingredients → cauldron → hold the heat → serve  │
│   → guest reacts (glyphs) → coins                        │
└──────────────────────────────────────────────────────────┘
        ↓ 1 / 2 / 3 / 4 次
┌─ 3 分钟：一天 ───────────────────────────────────────────┐
│ intro line → open → queue pressure → last call → results │
└──────────────────────────────────────────────────────────┘
        ↓ 4 次
┌─ 25 分钟：一周目 ────────────────────────────────────────┐
│ D1 teach → D2 orientation → D3 negation & queue →        │
│ D4 pressure + reveal → your own answer                   │
└──────────────────────────────────────────────────────────┘
```

**"最爽的一刻"**：图形在手里**咔哒**吸附 → 书页翻 → 三四个图形连成一句你能读懂的话：*"Tomato. Vinegar. Hot."* 这一下必须做到位（§1.2 四件套）。

---

## 5. 系统设计

### 5.1 营业日状态机

```
INTRO(1 line, 3s) → OPEN(营业计时)
   ├─ ENTER(客人走到队尾 → 排队)
   ├─ TALKING(前台客人说话，播放图形)
   ├─ TRANSLATING(书 + QTE；耐心冻结)
   ├─ BREWING(拿料/炼制；耐心恢复消耗)
   ├─ SERVING(放上祭坛 → 判定)
   └─ LEAVE(满意 / 不满 / 耐心耗尽)
→ LAST_CALL(最后一个客人走后 8s) → RESULTS(日结) → 下一天 / 结局
```

- 每天固定 **3 分钟**（Day 1 给 2 分钟）；超时打烊，没服务完的算流失。
- **耐心规则**：仅在不处于 `TRANSLATING` 时流逝（QTE 冻结是硬规则，见 §1.2）。

### 5.2 顾客与排队（2D 立绘）

| 参数 | Day 1 | Day 2 | Day 3 | Day 4 |
|---|---|---|---|---|
| 客人数量 | 1 | 2 | 3 | 4 |
| 第一位到场 | 开场 2s | 5s | 5s | 3s |
| 间隔 | — | 25s | 20s | 15s |
| 耐心（秒） | 180 | 150 | 130 | 110 |
| 同时在场上限 | 1 | 2 | 3 | 3 |

**槽位与视觉**

- `CounterSpotF`（前台）、`CounterSpot1`、`CounterSpot2`（排队）；门外 `DoorSpot`。
- 立绘：`Sprite3D` 公告板，3 表情（neutral / pleased / annoyed），见 §8.4。
- 耐心：**2D 圆环**贴在立绘头顶（用 `camera.unproject_position` 跟随 3D 位置），比 3D 环清晰。
- 排队客人的气泡只显示 `?`（可选预告开关，见 §1.3 ⚠️）。
- 前台空了 → 队列前移 → 新客人"清嗓"音效 + 立绘小跳。

**反应三态**

| 状态 | 触发 | 表现 | 英文台词（浮字） |
|---|---|---|---|
| pleased | 配方正确 + 品质合格以上 | 金色符文 + 立绘切换 + 小跳 | *"Yes. That one."* |
| neutral | 配方正确但品质一般 | 灰白符文 + 点头 | *"Hm. It'll do."* |
| annoyed | 配方错 / 耐心归零 | 红色符文 + 摇头 + 立绘切换 | *"No. Not this."* / *"..."* |

> 所有"台词"都是**浮字 + 图形**，不做对话树，省文本量与本地化成本。

**队列实现要点**（代码见 §8.6）

- 队列是 `Array[Customer]`，槽位是 `Marker3D`；移位用 `Tween` 而不是物理。
- 前移只改槽位索引，客人的 `Sprite3D` 位置跟随槽位，避免手写坐标。
- 耐心用**单一累加器**：`patience -= delta * rate(slot)`；`rate()` 查 `Tuning`。

### 5.3 缝隙语：词根表

**6 个形状 × 4 个朝向 = 24 个词义**。形状 = 类别，朝向 = 具体含义。

| Shape | 0° | 90° | 180° | 270° |
|---|---|---|---|---|
| **○ Circle**（liquid） | Vinegar（酸） | Moon Dew（清） | *not liquid* | — |
| **□ Square**（fruit / fungus） | Tomato | Mushroom | *not solid* | — |
| **⌣ Arc**（bitter / strange） | Vine | Eyeball Candy | *not bitter* | — |
| **△ Triangle**（heat） | Hot | Extra Hot | Cold | — |
| **· Dot**（amount） | One | Two | Three | — |
| **◎ Eye**（person / tone） | I | You | Not | Please |

- **句子顺序**：`[liquid] [solid] [bitter] [heat] [amount]`，缺省即不要；最多 5 个图形，实际用 2–4 个。
- **否定**：原料上的 180° = 不要这个（`□180` = 不要番茄/蘑菇）。
- **第 2 天起**：客人把图形**拧 ±25°~75°** 发出来，必须靠 QTE 转回 0/90/180/270 才能确定含义。**这就是 SHIFT 的玩法内核。**
- 书中以 `6×4` 网格呈现，**逐天解锁**（§6 末尾表）。

### 5.4 翻译 QTE

**流程**

1. 对前台客人按 `E` → 打开书（全屏 UI），左页出现他说的话：N 个**歪的**图形。
2. 逐个处理：中央符文盘，图形 + 每 90° 一个卡槽刻度。
3. `A/D` 或鼠标拖动旋转 → 进入 `qte_snap_radius` 内**吸附**（click）→ 按住 `Space` 稳住 `qte_hold` 秒才锁定（松手会小幅回弹）。
4. 全部锁定 → 右页词根表可点，玩家自己**拼出短句**（拖 2–3 个词义到解读栏）→ 确认 → 得到订单卡：`TOMATO · VINEGAR · HOT`。
5. 订单卡贴在 HUD 右侧，做菜全程可看。

> 为什么让玩家自己拼：系统直接翻译的话，玩家只是"看动画"。拼句保留解读乐趣与"猜"的空间。

**判定三档**

| Tier | 条件 | 表现 | 后果 |
|---|---|---|---|
| **Perfect** | 偏差 ≤ `qte_tolerance` 且稳满 `qte_hold` | 锐利 + 金边 | 含义完全正确 |
| **Fuzzy** | 偏差 ≤ 3× tolerance（吸对但没稳住 / 略超时） | 缺一笔 | 该词给出**两个候选档位**，玩家二选一 |
| **Lost** | 超时 / 吸到错误档位 / 乱转 | 墨团 + `?` | 该词变未知，只能靠上下文；可 `R` 重听一次 |

**重听**：每位客人 1 次，`R` 重发该词，代价 **−10 秒耐心**（手残保险丝）。

**难度曲线**

| 天 | 词数 | 初始歪角 | 漂移 | tolerance | 时限/词 |
|---|---|---|---|---|---|
| 1 | 2–3 | ±25° | 无 | 15° | 6.0 s |
| 2 | 3 | ±40° | 无 | 12° | 5.0 s |
| 3 | 3–4 | ±55° | 1.5°/s | 10° | 4.5 s |
| 4 | 4 | ±75° | 3°/s | 8° | 4.0 s |

**辅助**：设置里 `Wide tolerance`（窗口 ×1.6、时限 ×1.3）；`No Timer`（耐心不减，仅影响评分）。

### 5.5 原料与配方

**原料（6 种）**

| ID | 名称 | 图形 | 现有素材 |
|---|---|---|---|
| `vinegar` | Apple Vinegar | ○0 | `assetes/model/苹果醋.gltf` |
| `dew` | Moon Dew | ○90 | 待做（或先用发光小球占位） |
| `tomato` | Tomato | □0 | `assetes/model/植物/fanqie.tscn` |
| `mushroom` | Mushroom | □90 | 待做（体素蘑菇，30 min） |
| `vine` | Vine | ⌣0 | `assetes/model/植物/fubu.tscn` |
| `candy` | Eyeball Candy | ⌣90 | `assetes/model/小物件/eyeball.tscn`（改色） |

**温度**：Hot（△0，加热达标）/ Cold（△180，加热后降温到 ≤30）。**份量** ·0/90/180 = 1/2/3 杯。

**配方**（无序匹配；Day 3 起投料顺序影响品质：先液后固 +1）

| ID | 英文名 | 原料 | 温度 | 客人 |
|---|---|---|---|---|
| `r01` | Tomato Sour | Tomato + Vinegar | Hot | Rumi |
| `r02` | Double Shroom | Mushroom + Vinegar | Hot | Grum |
| `r03` | Iced Eye | Tomato + Eyeball Candy | Cold | Nia |
| `r04` | Bitter Dew | Vine + Moon Dew | Hot | Vess |
| `r05` | Red Earth | Tomato + Mushroom | Hot | Karr |
| `r06` | Plain Sour | Vinegar | Cold | Mute |
| `r07` | Triple Tomato Sour | Tomato + Vinegar | Hot | Rumi（返场） |
| `r08` | Bitter Return | Vine + Vinegar | Hot | Grum（返场） |
| `r09` | Four-Way Stew | Tomato + Mushroom + Moon Dew + Vine | Hot | The Twins |
| — | — | 无 | — | The Previous Owner |

> UI 上**永不显示配方名**，只显示原料。配方表只是校验用。

### 5.6 坩埚炼制

- 温度 0–100，初始 20。按住 `Space` +28/s，松开 −10/s。
- 绿区：Day1 `55–80`，Day4 `62–70`；`brew_green` 由 `Tuning` 控制。
- 绿区内**累计** `brew_hold`=3 s 完成；溢出 100 "噗"一声（品质 −1，不失败）。
- 品质：`in_green / brew_hold` ≥1.0 完美，≥0.65 合格，否则 "burnt"（客人拒收，可重做）。
- 冷饮：炼完后需降到 ≤30 才能出餐（`COOLING` 状态）。

**反馈（用现有节点）**

- `Ganguo/OmniLight3D`：`light_energy = lerp(0.6, 2.2, temp/100)`，颜色随温度从橙到黄，越高闪得越快。
- 气泡 `GPUParticles3D`（temp > 50 才开）；`Pan` 音高随温度。
- 液面：一个平面 + UV 卷动着色器（低成本）。

### 5.7 交付与评分

- 成品杯是 `bottle.tscn`（单份）/ `bottle_2.tscn`（双份）实例，带 `{recipe_id, hot, quality, count}`。
- 拖到 `jitai`（祭坛 = 出餐台）→ 判定 + 客人反应。
- **评分（100）**：配方正确 50 · 翻译精准 20（每个 fuzzy −4、lost −8）· 品质 20 · 速度 10（剩余耐心 ≥50% 得 10，≥25% 得 5）。
- **金币** = `score / 5 + 5`（单客 15–25），一周目总分 1000。

### 5.8 经营与升级（日结）

日结：当天分数 / 金币 / 连击 / 一句英文评语（*"They'll come back."*），然后买升级。

| 升级 | 价格 | 效果 | 英文名 |
|---|---|---|---|
| 书页扩展 | 60 | tolerance +2°，高亮 3 个可能词根 | **Dog-eared Pages** |
| 紫铜搅拌棒 | 55 | 绿区宽度 +40% | **Copper Stirrer** |
| 柜台铜铃 | 45 | 客人耐心 +20% | **Counter Bell** |
| 暖石靠垫 | 40 | 排队客人的耐心衰减 ×0.5 | **Warm Stone** |

> 总金币 200–240，只够买 2–3 项 → 逼取舍（这才是"经营"）。

### 5.9 难度与失败

- **没有 Game Over**：做错 → 少钱少分，流程继续。
- **教学即 Day 1**：1 位客人、3 个词、全 Perfect 档、绿区超宽、**无文字教程**（高亮 + 手指动画）。
- **连击**：连续 3 单 ≥80 分 → 小费 +10。

### 5.10 结局

| 条件 | 结局 | 画面 |
|---|---|---|
| 玩家在最后 QTE 选 `◎0` | **Stay** | 招牌换成玩家名字；星变暖 |
| 玩家选 `◎180` | **Leave** | 灯灭、书合上、镜头退出门缝 |
| 没选（超时） | 默认 Stay | 与上面一致 |

> 最后那个 QTE 不显示对错，只是一个选择——主题落点：**"移位"是玩家自己选的。**

---

## 6. 内容脚本：4 天 10 位客人

> 写法：`Shape+slot`，如 `□0` = Tomato、`·90` = Two。游戏内**不显示中文/原文含义**。

### Day 1 · Our First Guest（教学）

| # | 客人 | 图形 | 真实含义 | 订单 | 耐心 |
|---|---|---|---|---|---|
| 1 | **Rumi**（披斗篷的旅人） | `□0 ○0 △0` | Tomato + Vinegar + Hot | `r01` | 180 s |

- 教全链路；不引入否定与份量。
- 首次开书：自动高亮 `□0/○0/△0` 三格，播放一次"转正"演示。

### Day 2 · The Same Shape, Turned

| # | 客人 | 图形 | 真实含义 | 订单 | 耐心 |
|---|---|---|---|---|---|
| 2 | **Grum**（矿工，急性子） | `□90 ○0 △0 ·90` | Mushroom + Vinegar + Hot ×2 | `r02` | 150 s |
| 3 | **Nia**（小孩，踮脚） | `□0 ⌣90 △180` | Tomato + Eyeball Candy + Cold | `r03` | 150 s |

- 核心洞察点：**转一下意思就变**（`□0` 番茄 → `□90` 蘑菇）。

### Day 3 · Not That One（否定 + 排队）

| # | 客人 | 图形 | 真实含义 | 订单 | 耐心 |
|---|---|---|---|---|---|
| 4 | **Vess**（祭司，说话慢） | `⌣0 ○90 △0` | Vine + Moon Dew + Hot | `r04` | 130 s |
| 5 | **Karr**（猎人，一次两份） | `□0 □90 △0 ·90` | Tomato + Mushroom + Hot ×2 | `r05` | 130 s |
| 6 | **Mute**（不说话的客人） | `○0 △180 ·0` | Vinegar + Cold ×1 | `r06` | 130 s |

- 新机制：排队（第 3 位在门口等）；否定（`□180`/`⌣180` 出现在干扰项里）。

### Day 4 · Closing（压力 + 反转）

| # | 客人 | 图形 | 真实含义 | 订单 | 耐心 |
|---|---|---|---|---|---|
| 7 | **Rumi**（回来了） | `□0 ○0 △0 ·180` | 和第一天一样，但要三份 | `r07` | 110 s |
| 8 | **Grum** | `⌣0 ○0 △0 ·90` | Vine + Vinegar + Hot ×2 | `r08` | 110 s |
| 9 | **The Twins**（两人一单） | `□0 □90 ○90 ⌣0` | 四味乱炖 | `r09` | 110 s |
| 10 | **The Previous Owner** | `◎`（唯一的图形，而且**不歪**） | You | 无 | ∞ |

- 第 9 位是 4 料 4 词的极限题；`○90`（Moon Dew）与 `○0`（Vinegar）极易看混。
- 第 10 位不点单：书第一页那句手写话原来是图形写的。只有一个图形，**玩家自己选朝向**：
  - 转到 0° 稳住 → `◎0` → **Stay**
  - 转到 180° 稳住 → `◎180` → **Leave**

### 每日词根解锁表

| 天 | 已解锁 | 新引入 |
|---|---|---|
| 1 | ○0 ○90 □0 △0 △180 ·0 ·90 | 基础 7 格（liquid 2 / fruit 1 / heat 2 / amount 2） |
| 2 | + □90 ⌣0 ⌣90 | 第二类原料（mushroom / vine / eyeball candy） |
| 3 | + □180 ⌣180 ○180 | 否定（180° 用在原料上 = not） |
| 4 | 全 24 格 | 人称 ◎（I / You）、漂移判定 |

---

## 7. UI / UX

### 7.1 布局（英文界面）

```
┌────────────────────────────────────────────────────────────┐
│ DAY 2 · 20:41                      ¢ 142        [ESC]       │
│                                                            │
│              （3D shop, fixed camera）                      │
│   [guest glyphs]                    [cauldron temp ring]    │
│                                                            │
│   ┌ PATIENCE ████████░░ 62% ┐                              │
│                                                            │
│ [Vinegar][Dew][Tomato][Mushroom][Vine][Candy]  ← shelf bar  │
└────────────────────────────────────────────────────────────┘
```

- **固定机位**：沿用 `main.tscn` 的 `Node2/Node/Camera3D`（靠柜台内侧的视角）。
- **交互**：鼠标射线点选 3D 物件，可交互物高亮；`E` = 确认/打开。
- **无文字教程**：只用图标 + 手指指示。

### 7.2 翻译书（核心界面）

```
┌───────────────────────────────────────────────┐
│  LEFT PAGE: WHAT THEY SAID                    │
│   [□0] [○?] [△0]      ← current glyph          │
│                                                │
│  RIGHT PAGE: ROOTS                             │
│   ○ □ ⌣ △ · ◎   /   0° 90° 180° 270°           │
│                                                │
│  READING: [Tomato] [Vinegar] [Hot] [ ] [ ]     │
│                        [SERVE?] [R  RE-LISTEN] │
└───────────────────────────────────────────────┘
```

- 打开书：全屏半透明黑 + 世界轻微模糊（`CanvasModulate` 就够，不必 DOF）。
- 书页动画：`翻译书.gltf` 的 `shuye` 节点轻微旋转。
- 解读栏只显示**已解锁**的词义；未知显示 `?`，允许硬猜。

### 7.3 键位

| Key | Action |
|---|---|
| 鼠标左键 | 点选原料 / 拖成品 / 拖词义 |
| `E` | 对话 / 开书 / 出餐 |
| `A` `D` | **切换视角**：前台 → 后台 → 坩埚 → 货架（循环）；`1`–`4` 直达 |
| `←` `→`（或鼠标拖） | QTE 旋转图形（**不要和 A/D 抢键**，见下） |
| `Space` | QTE 稳住 / 坩埚加热（按住） |
| `R` | Re-listen（每位客人 1 次） |
| `Tab` | 随时翻词根表 |
| `Esc` | 暂停 / 设置（Wide tolerance / No Timer / Volume） |
| `F1` | 开发用：Tuning 面板（仅调试构建） |

> ⚠️ **A/D 冲突**：A/D 现在是切视角。打开翻译书 / QTE 时，必须先把 `camera_rig.input_enabled = false`（关书再设回 true），否则转图形会顺手切镜头。QTE 内部建议改用 `←` `→` 或鼠标拖动。

### 7.3.1 视角系统（已实现）

4 个固定机位，点一下直接到位（无过渡）：

| 视角 | 看什么 | 场景节点 |
|---|---|---|
| **FRONT** | 前吧台 + 翻译书 + 门口（客人站的位置） | `Views/Front` |
| **BACK** | 后操作台：瓶、罐、番茄、藤蔓 + 出餐祭坛 | `Views/Back` |
| **CAULDRON** | 坩埚（炼制，配合 `Ganguo/OmniLight3D` 的温色） | `Views/Cauldron` |
| **SHELF** | 左侧货架（原料摆放处） | `Views/Shelf` |

- 每个视角 = `Views/<名字>`（位置）+ 子节点 `Focus`（朝向偏移，`target = 视角位置 + Focus 位置`），可选 `metadata/fov`。
- `scripts/shop/camera_rig.gd` 挂 `main/Node2/Node`：A/D 循环、`1`–`4` 直达、点击 `CameraUI/CameraBar` 的按钮直达，当前视角按钮高亮。
- 想加第 5 个视角：在 `Views` 下复制一个节点 + `Focus`，再在 `CameraUI/CameraBar` 加一个 Button（顺序即编号），不用改代码。

### 7.3.2 可点选道具与像素化（已实现）

**拾取器**：`main/IngredientPicker`（`scripts/shop/ingredient_picker.gd`）运行时扫描 `table_item` 下的道具，**自动生成碰撞盒**（Area3D + BoxShape3D，取子网格包围盒再外扩 `pick_padding`），不用手动摆碰撞体。两种标记：

| metadata | 行为 | 现有 |
|---|---|---|
| `ingredient_id = "tomato"` | 点击 → **进物品栏**（满了才直接进锅）+ `picked(id, node)` 信号 | 番茄×2、`vine`（布/藤）×2、苹果醋×3 |
| `selectable = true` | 点击 → **也进物品栏**（id 用节点名）+ `selected(node)` 信号 | `bottle`、`bottle_2`、`panz` |

- 悬停（两种都生效）：给该道具所有 `MeshInstance3D` 挂 `material_overlay`（倒角外扩描边，`shaders/outline.gdshader`）+ 轻微抬升 0.05。
- 悬停互斥：同一时刻只有一个道具高亮（进入新的会自动退出上一个）。
- 描边宽度按道具缩放换算（`outline_width` 是世界单位），小番茄和大醋瓶看起来一样粗。
- 物品 id → 模型/颜色集中在 [item_models.gd](scripts/shop/item_models.gd)，物品栏和坩埚共用一张表；没配模型的 id 会显示彩色方块占位。panz 目前故意映射到 小物件/eyeball.tscn（点托盘显示眼球），要换回托盘模型改这一行即可。

#### UI 素材（`assetes/ui_.png`，已接入）

128×128 的像素 UI 表，由 [ui_skin.gd](scripts/ui/ui_skin.gd) 按区域切图并 4 倍最近邻放大（改素材只需改文件里的矩形常量）：

| 元素 | 区域(px) | 用在哪 |
|---|---|---|
| 普通格子 | `(2,6,19,19)` | 物品栏 4 格 |
| 金框格子 | `(104,5,20,21)` | 右侧**成品饮品格**（SubViewport 渲染做好的饮品） |
| DAY 面板 | `(1,42,24,9)` | 左上角（[hud.gd](scripts/ui/hud.gd)），数字用 Label 叠在右边 |
| 金币面板 | `(1,51,29,11)` | 左上角第二行，数字叠在金币图标右侧 |
| 进度槽 | `(1,82,125,8)` | 火候小游戏的横槽 |
| 黄游标 / 绿游标 | `(13,95,15,6)` / `(30,95,11,6)` | 玩家游标 / 目标区（绿的被横向拉宽成"区域"） |
| 数字字体 | y=45 那排 3×5 字形，x=38/44/51/57/63/69/76/82/87/92 → 1..9,0 | HUD 天数/金币，6 倍放大（[pixel_number.gd](scripts/ui/pixel_number.gd)）；DAY 面板 9-slice 拉宽、数字放在面板内部 |

火候参数都在 `brew_station.gd` 的 `@export`：`accelerate / max_speed / drag / zone_half / inside_rate / decay_rate / green_min_speed / green_max_speed / green_pause_min / green_pause_max`。出餐给 `coins_per_serve` 金币（HUD 自动加）。`CAULDRON · …` 那行状态文字已隐藏。
#### 客人 · 语言 · 翻译 · 交付（已实现）

素材：`assetes/Npc.png`（256×256）——3 帧幽灵立绘（按 64×182 的格子切）+ 光环 `(28,168,46,18)` + 恶魔角 `(88,150,54,42)`。光环/角的像素正好压在格子下半部分，所以切完会用 `_erase_decoration()` 把那几块**按像素抹成透明**，再用 `_trim_image()` 裁掉空白，三帧尺寸各约 52×112。

| 脚本 | 职责 |
|---|---|
| [customer.gd](scripts/shop/customer.gd) | 幽灵本体：3 帧待机动画 + 上下飘 + 头部装饰（`NONE` / `HALO` / `HORNS`），`Sprite3D` + `shaded = false` + 最近邻 |
| [customer_queue.gd](scripts/shop/customer_queue.gd) | 接待队列：一次一位客人，随机装饰/语言/订单，交付判定与结算，客人飘走后自动来下一位 |
| [languages.gd](scripts/shop/languages.gd) | 三种语言 + **程序生成的 5×5 像素符文**（不依赖字体/素材，每个字由固定种子画出来） |
| [rune_text.gd](scripts/ui/rune_text.gd) | 把符文序列画成一排贴图 |
| [translator.gd](scripts/shop/translator.gd) | 翻译与交付的 HUD：客人的话、语言切换、QTE、订单图标、交付 |
| [translation_book.gd](scripts/props/translation_book.gd) | 前台翻译书：平时播 `待机`，切语言 / 开始 QTE / 每锁定一个词播 `翻页`，播完自动回待机 |

**流程**

| 步骤 | 操作 | 说明 |
|---|---|---|
| 1 | 客人出现 | 顶部 `THEY SAY` 显示他用**自己语言**写的订单（看不懂的符文） |
| 2 | `Shift` 切语言 | 右上角显示当前懂的方言；三种：`GHOST / DEMON / HALLOW TONGUE` |
| 3 | `E` 翻译 | 语言不对 → `YOU CANNOT READ …`；对了 → 进入 QTE（自动切回前台视角） |
| 4 | QTE | 上方是要翻的词，下面 3 个候选符文，黄色游标来回扫；`空格` 锁定游标下的那个，错了会加速。词有几个原料就几轮 |
| 5 | 拿原料 → 坩埚煮 | 和原来的取料/火候流程一样 |
| 6 | 点右下角金框 | 交付饮品：原料集合和订单一致 → `+14` 金币；不一致 → 提示客人真正想要什么 |

### 翻译书 UI（`assetes/T_ui.png`，已接入）

| 素材区域 | 用在哪 |
|---|---|
| 顶部 6 个原料图标 | 订单显示 / QTE 成功后的"原料图片" |
| 每个图标下方 3 行文字（蓝 / 黄 / 红） | 同一原料在三种语言里的写法 |
| 底部整本书 | E 打开的翻译书：左页两框（上=词、下=语种），右页 4 框（Z X C V） |

- 切图在 [t_ui_skin.gd](scripts/ui/t_ui_skin.gd)，格子给的是大致范围，取出来会 `get_used_rect()` 自动裁边。
- 书中逻辑在 [book_ui.gd](scripts/ui/book_ui.gd)：**E 开/关**，`Shift` 换语种，语种对上自动开始 QTE，**按 Z/X/C/V**，越错越快，成功后在书下方 + 左侧 ORDER 显示原料图片。
- **语种跟装饰绑定**：无装饰 = 蓝（GHOST），光环 = 黄（HALLOW），恶魔角 = 红（DEMON）。
- 原料 id ↔ 素材列号的对应在 `Translator` 和 `TranslationBookUI` 的 `ingredient_order` 数组里，素材列顺序变了就改这个数组。
- 订单图标目前是**占位**（原料色的方块 + 3 字母代码），等原料图做好后改 `translator.gd` 的 `_make_icon()` 即可。
- 交付判定只看「原料集合」，不看饮品名字/质量；想做质量要求可以读 `inventory.drink_quality`。
#### 取料 → 火候 → 出餐（已实现）

`scripts/shop/inventory.gd`（物品栏）、`brew_station.gd`（火候）、`drink.gd`（饮品占位模型）。

| 环节 | 界面/操作 | 数据流 |
|---|---|---|
| **取料** | 点桌面上的原料/杯子/托盘（悬停有描边） | 进 `InventoryUI` 的 **4 格**物品栏 |
| **物品栏** | 右下角 `TRAY`：每格一个 `SubViewport`（`own_world_3d` + **俯视 25° 的正交相机**）渲染真 3D 模型并缓慢自转；**左键点格子丢回，右键直接丢弃** | `items: Array[StringName]` |
| **火候** | 切到 `CAULDRON` 视角 → 底部进度槽：**黄色游标**（按住空格往右冲、松手往左，带阻尼）追**绿色目标区**（会自己换点游走）；压在区域里进度涨，离开回落 | 开火瞬间 `take_all()` → `cauldron.add_ingredient()` |
| **出餐** | 达标后**不在桌上摆模型**，直接放进右下角金框格子，HUD 金币 +12 | `Drink.create(ingredients, quality)` |
| **糊锅** | 22 s 内进度一直是 0 → `BURNT`，原料报废 | 清空锅与状态 |

- 饮品是**占位模型**（[drink.gd](scripts/shop/drink.gd)：透明杯 + 彩色液体 + `Label3D` 名字，放大 1.6 倍）。真模型做好后只改 `_build_meshes()`，`Drink.create()` / `summary()` 接口不变。
- 配方名由原料集合查表（`RECIPES`，如 `tomato|vinegar → Tomato Sour`），查不到就是 `Mystery Brew`，方便以后接「顾客点单校验」。
- 火候参数都在 `brew_station.gd` 的 `@export`：`heat_rate / cool_rate / green_min / green_max / green_hold / over_temp / burn_limit`，可直接在检查器里调。
- `step(delta, heating)` 是公开的推进函数，方便写自动化测试或做自动演示。
- ⚠️ 打开翻译书时同时把 `IngredientPicker.enabled`、`camera_rig.input_enabled` 关掉，避免点料/切镜头。

**像素化**：`main/PixelLayer`（CanvasLayer **layer=1**）+ 全屏 `ColorRect`，材质 `shaders/pixelate.gdshader`。

| 参数 | 默认 | 作用 |
|---|---|---|
| `pixel_size` | 3 | 每个像素块占几个屏幕像素（1=关，4~6=明显的复古块） |
| `color_levels` | 24 | 颜色量化级数（越低越"土"） |
| `amount` | 1 | 0=关掉（可做成设置项） |

- 只作用于 3D 世界：UI 在 `CameraUI`（layer=2），文字保持清晰。
- `ColorRect.mouse_filter = Ignore`，不会挡住鼠标点原料。

### 7.4 英文文案与字体

- 全部游戏内文案见 **附录 D**，代码里一律 `tr("KEY")`，不硬编码英文（方便日后加中文）。
- 字体：正文 **Atkinson Hyperlegible**（可读性最好，OFL）；标题/显示 **Silkscreen** 或 **Pixelify Sans**（OFL，像素感配体素店）。
- 字号：正文 ≥ 18 px，订单卡 ≥ 22 px；全部文字同时有图标。

### 7.5 可读性与无障碍

- 图形只靠**形状与朝向**区分，不依赖颜色（色盲友好）。
- `Wide tolerance`、`No Timer` 两个开关；音量三档（Master/SFX/Music）。
- 立绘表情同时配**图形反馈**（不只是表情），确保看不清立绘也能判断结果。

---

## 8. 技术设计

### 8.1 现状

| 项 | 值 |
|---|---|
| 引擎 | Godot 4.6.3 stable |
| 渲染 | 当前 Forward+ / d3d12 → **要切 Compatibility**（§8.8） |
| 物理 | Jolt |
| 场景 | `res://main.tscn`（`house_`、`Ganguo`+`OmniLight3D`、`book`、`table_item`、`Node2/Node/Camera3D`） |
| 资产 | 4 个 gltf（房子/大坩埚/翻译书/苹果醋）+ 已拆分的独立道具场景（小物件 5 / 祭坛花坛 2 / 植物 2） |

### 8.2 目录结构

```
res://
├─ scenes/
│  ├─ shop.tscn                  # 由 main.tscn 改造
│  ├─ proto/proto.tscn           # 原型专用（可独立运行，灰盒 UI）
│  └─ ui/  hud · book · qte · cauldron · results · menu · ending
├─ scripts/
│  ├─ autoload/game_state.gd · audio.gd · tuning.gd
│  ├─ systems/glyph_qte.gd · interpretation.gd · order_judge.gd · playtest_log.gd
│  └─ shop/day_director.gd · customer.gd · queue.gd · cauldron.gd · interactable.gd
├─ data/  tuning.tres · glyph_roots/*.tres · recipes/*.tres · days/day_*.tres
├─ art/customers/  cust_rumi_neutral.png …
├─ ui/theme/shift_theme.tres
└─ assetes/model/…               # 现有模型（注意当前拼写是 assetes）
```

### 8.3 场景树（`shop.tscn`）

```
shop (Node3D)
├─ World
│  ├─ house_ (house, SpotLight3D, pen)
│  ├─ Ganguo (ganguo, OmniLight3D, Bubbles)
│  ├─ book (翻译书)            → Interactable (Area3D) "open book"
│  ├─ ServePad (jitai)         → Area3D，接住成品杯
│  ├─ Shelf                   → 6 个 Ingredient + Area3D
│  ├─ QueueRoot
│  │   ├─ SpotF    (Marker3D)
│  │   ├─ Spot1    (Marker3D)
│  │   ├─ Spot2    (Marker3D)
│  │   └─ DoorSpot (Marker3D)
│  └─ Customers (Node3D)      → 运行时生成的 Sprite3D 客人
├─ Node2/Node (CameraRig)     → scripts/shop/camera_rig.gd
│  ├─ Camera3D
│  └─ (Views 已提到根节点下 ↓)
├─ Views                      → 4 个固定机位（Front / Back / Cauldron / Shelf + 各自 Focus）
├─ CameraUI (CanvasLayer)     → CameraBar(4 个 Button) + Hint
├─ WorldEnvironment           → 夜色背景（否则窗外是默认灰）
├─ UI (CanvasLayer)  → HUD / BookLayer(QTE) / Popups
└─ DayDirector (Node)
```

> 视角节点放在根节点下（`main/Views`）而不是相机父节点下：相机父节点带位移和 2.1° 旋转，会让 Focus 的局部坐标被扭曲，取景对不上。

### 8.4 2D 客人在 3D 场景里的呈现（关键）

用 `Sprite3D` 公告板，**不用 Sprite2D + 视差**（后者在固定机位下更难对齐柜台）。

```gdscript
# scripts/shop/customer.gd（要点）
@export var sprites: Dictionary          # {neutral, pleased, annoyed} → Texture2D
@onready var spr: Sprite3D = $Sprite3D

func setup(data: CustomerData) -> void:
    spr.texture = sprites["neutral"]
    spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD   # 避免半透明排序闪烁
    spr.no_depth_test = false
    spr.pixel_size = 0.0016                          # 1024px → 约 1.6 m 高，按需改
    spr.render_priority = 1
    spr.offset = Vector2(0, spr.texture.get_height() * 0.5)  # 底部对齐脚线
```

**摆放规则**

- 三个槽位只在 **x** 上错开（约 0.9 m 一个），**z 相同**（建议 z ≈ 2.35），避免透视大小差。
- ⚠️ **立绘要「悬浮」摆放，不要站在地面上**：前吧台台面高度 1.36 m，客人若脚踩地面（y=0、身高 1.7 m），只有 0.34 m 露在台面之上——从柜台内看只剩一个头顶。把立绘底边抬到 **y ≈ 0.95**（像"扶着吧台探身过来"），1.7 m 高的立绘会有约 60% 露在台面上，实测读感正常（见 §7.3.1 的 FRONT 机位）。
- 立绘之间允许少量重叠（`render_priority` 保证前面的压住后面的），重叠本身就是排队感。
- 说话时 `scale` 1.0 → 1.02 脉动；呼吸用 `position.y += sin(t)*0.006`。
- 头顶耐心环用 **2D**：`camera.unproject_position(spr.global_position + Vector3.UP*1.4)` 得到屏幕坐标，放 `Control` 里。
- **光照**：门口那一带在店内灯光之外，`Sprite3D` 必须 `shaded = false`（或用 unshaded 材质），否则立绘会黑掉。

> ⚠️ 如果试玩发现纸片出戏（Q4 失败），备选方案：立绘只出现在**对话 UI**（CanvasLayer 里的大立绘），3D 场景里改成"剪影 + 气泡"。这条 fallback 不需要重做美术，只要改挂载点。

### 8.5 单例与数据

```gdscript
# autoload/tuning.gd —— 所有手感数值集中在这里，运行时热改
extends Node
@export var qte_tolerance := 12.0
@export var qte_hold := 0.35
@export var qte_snap := 0.9
@export var qte_snap_radius := 30.0
@export var qte_drift := 0.0
@export var qte_per_word := 5.0
@export var patience_front := 1.0
@export var patience_wait := 0.6
@export var queue_max := 3
@export var brew_green := 25.0
@export var brew_hold := 3.0

# autoload/game_state.gd
var day := 1
var coins := 0
var score := 0
var unlocked: Array[StringName] = []
signal coins_changed(v: int)
```

**数据资源**（编辑器里填，不硬编码）

```gdscript
class_name GlyphRoot extends Resource
@export var id: StringName
@export var shape: StringName          # circle / square / arc / triangle / dot / eye
@export var slot: int = 0              # 0 / 90 / 180 / 270
@export var ingredient: StringName = &""
@export var label_en: String           # "Tomato"

class_name Recipe extends Resource
@export var id: StringName
@export var ingredients: Array[StringName] = []
@export var hot := true
@export var name_en: String

class_name CustomerData extends Resource
@export var id: StringName
@export var name_en: String
@export var portraits: Dictionary      # {"neutral": Texture2D, ...}
@export var glyphs: Array[StringName] = []
@export var recipe_id: StringName
@export var patience := 150.0
```

### 8.6 代码骨架

**A. QTE 判定**

```gdscript
signal word_locked(index: int, slot: int, tier: int)   # 0 perfect / 1 fuzzy / 2 lost

var index := 0
var current := 0.0        # 玩家转到的角度
var drift := 0.0
var _hold := 0.0
var _holding := false

func _process(delta: float) -> void:
    if absf(drift) > 0.001:
        current = fposmod(current + drift * delta, 360.0)
    if _holding:
        _hold += delta
        if _hold >= Tuning.qte_hold:
            _resolve()

func nearest_slot(deg: float) -> int:
    return int(round(deg / 90.0)) * 90 % 360

func _resolve() -> void:
    var slot := nearest_slot(current)
    var err := absf(angle_difference(deg_to_rad(current), deg_to_rad(slot))) * 180.0 / PI
    var tier := 0 if err <= Tuning.qte_tolerance else (1 if err <= Tuning.qte_tolerance * 3.0 else 2)
    word_locked.emit(index, slot, tier)
```

**B. 队列与耐心**

```gdscript
# scripts/shop/queue.gd
var spots: Array[Marker3D]
var line: Array[Customer] = []

func enqueue(c: Customer) -> void:
    line.append(c)
    _reflow(0.4)

func remove(c: Customer) -> void:
    line.erase(c)
    _reflow(0.35)

func _reflow(t: float) -> void:
    for i in line.size():
        var spot := spots[mini(i, spots.size() - 1)]
        create_tween().tween_property(line[i], "global_position", spot.global_position, t)\
            .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# 耐心：每帧一次，速率由槽位决定
func _process(delta: float) -> void:
    if GameState.translating:   # QTE 中冻结（§1.2 硬规则）
        return
    for i in line.size():
        var rate := Tuning.patience_front if i == 0 else Tuning.patience_wait
        line[i].patience -= delta * rate
        if line[i].patience <= 0.0:
            leave_unhappy(line[i])
```

**C. 试玩日志（D5 靠它出数据）**

```gdscript
# autoload/playtest_log.gd
var _f: FileAccess

func _ready() -> void:
    _f = FileAccess.open("user://playtest.csv", FileAccess.WRITE)
    _f.store_line("tester,glyph,seconds,tier,attempts")

func log_word(glyph_id: String, seconds: float, tier: int, attempts: int) -> void:
    _f.store_line("%s,%s,%.2f,%d,%d" % [OS.get_environment("TESTER"), glyph_id, seconds, tier, attempts])
```

**D. 出餐判定**

```gdscript
# cup = {"ingredients": Array[StringName], "hot": bool, "count": int, "required_count": int}
static func judge(cup: Dictionary, order: OrderData) -> Dictionary:
    var recipe := load("res://data/recipes/%s.tres" % order.recipe_id) as Recipe
    var got: Array = cup["ingredients"].duplicate(); got.sort()
    var want: Array = recipe.ingredients.duplicate(); want.sort()
    var ok := got == want and cup["hot"] == recipe.hot and cup["count"] >= cup["required_count"]
    return {"correct": ok, "score": 50 if ok else 0}
```

### 8.7 本地化（英文为源，保留中文可能）

- 全部 UI 字符串走 `tr()`；`res://i18n/strings.csv` 用 Godot 的 CSV 导入生成 `.translation`。
- CSV 列：`key,en,zh`（zh 先留空，或先填好，日后能一键切）。
- 图形语不需要翻译；客人"台词"是浮字，也走 `tr()`。
- 字体：英文两套（正文/标题）；若日后加中文，只需再挂一个中文 fallback 字体。

### 8.8 渲染与导出（⚠️ 原型 D1 就切）

- **Web 导出必须用 Compatibility**（Forward+ 不支持 WebGL2）。体素小模型 + 2 光源完全够。
  `项目设置 → 渲染 → 渲染方式 = gl_compatibility`；关掉 SDFGI / 体积雾 / SSAO。
- 贴图保持不压缩（体素风无损更好）；音频 `.ogg`。
- 桌面导出：Windows 单文件（Embed PCK）；Web 包体目标 < 15 MB。

### 8.9 性能预算

| 项 | 预算 |
|---|---|
| MeshInstance3D | < 150（现有约 80） |
| 额外 Sprite3D | ≤ 4（3 槽 + 门口） |
| Draw call | < 300 |
| 光源 | 3（只留 1 个投影） |
| 粒子 | ≤ 2 组 × 128 |
| 目标帧率 | 60 fps（集显 / Web） |

---

## 9. 美术（2D 客人规格 + 现有资产）

### 9.1 2D 客人交付规格（可直接发给画师）

**数量（全量 6 位；原型只需前 3 位）**

| 角色 | 性格 | 表情需求 |
|---|---|---|
| Rumi | 旅人，披斗篷，话少 | neutral / pleased / annoyed |
| Grum | 矿工，壮，急 | 同上 |
| Nia | 小孩，踮脚，好奇 | 同上 |
| Vess | 祭司，慢，长袍 | 同上 |
| Karr | 猎人，背弓，爽快 | 同上 |
| The Twins | 两人一单（同一张图两个人） | 同上 |
| The Previous Owner | 只有剪影/背影，无脸 | 单张 |

**每张图规格**

| 项 | 要求 |
|---|---|
| 尺寸 | **1024 × 1024**，PNG，透明底 |
| 构图 | 半身（bust）：头顶到腰/手，**手要可见**（端杯/比划） |
| 朝向 | 3/4 侧脸，**面朝画面左侧**（柜台在左，玩家视角从左侧看） |
| 基线 | 统一：图片**底边往上 40 px** 是"桌面线"，三位角色必须对齐 |
| 表情 | 同一构图、同一裁切、同一基线，**只换表情**，否则切换会跳 |
| 描边 | 4 px 深色描边（与体素风格统一），暖色边缘光由 3D 灯光补，不要画死 |
| 背景 | 无；阴影另给 `_shadow.png`（可选，48 px 高的椭圆） |
| 命名 | `cust_rumi_neutral.png` / `cust_rumi_pleased.png` / `cust_rumi_annoyed.png` |
| 源文件 | 需要分层源文件（PSD / Procreate / Aseprite），方便改表情 |

**风格建议**（二选一，先出 Rumi 试画一张确认再批量）

- **A. 纸偶/故事书**：厚描边、平涂 + 两阶阴影，和体素店最搭。
- **B. 剪纸剪影 + 单色高光**：更神秘、更省工，近看略糙。

> 交付前自查：把图缩到 **256 px 高**放在深色背景上，看是否还能认出是谁、表情是否能区分。

### 9.2 其它 2D 资源

| 资源 | 规格 | 数量 |
|---|---|---|
| 6 个词根图形 | 128×128 PNG 白描，透明底；我会在运行时旋转 0/90/180/270 | 6 |
| 原料图标（HUD 用） | 128×128，彩色小图 | 6 |
| 耐心环 | 256×256 圆环（或直接矢量画） | 1 |
| 书页底纹 / 羊皮纸 | 1024×1024 可平铺 | 2 |
| 面板九宫格 | 48×48 拉伸边 | 2 |
| 结局插画（可选） | 1920×1080 | 2 |

### 9.3 现有 3D 资产映射（已核对项目）

| 资产 | 路径 | 用途 |
|---|---|---|
| 房子（20 节点 / 16 网格，含 `jia` 货架、`zuoz` 桌面） | `assetes/model/房子.gltf` | 店面主体（已在 `main.tscn`） |
| 大坩埚（14 节点） | `assetes/model/大坩埚.gltf` | 炼制锅 `Ganguo/ganguo` |
| 翻译书（9 节点，含 `shuye` 书页） | `assetes/model/翻译书.gltf` | 书道具 + 翻页动画 |
| 苹果醋（24 节点，含 `gai` 瓶盖，3 材质） | `assetes/model/苹果醋.gltf` | 原料 `vinegar` |
| 祭坛 | `assetes/model/祭坛和花坛/jitai.tscn` | **出餐台** `ServePad` |
| 花坛 | `assetes/model/祭坛和花坛/pen.tscn` | 装饰（可每天枯一点） |
| 番茄 | `assetes/model/植物/fanqie.tscn` | 原料 `tomato` |
| 藤蔓 | `assetes/model/植物/fubu.tscn` | 原料 `vine` |
| 眼球 | `assetes/model/小物件/eyeball.tscn` | 原料 `candy`（改色） |
| 瓶 / 带塞瓶 | `小物件/bottle.tscn`、`bottle_2.tscn` | 成品杯（单份 / 双份） |
| 托盘 | `小物件/panz.tscn` | 端菜载体 |
| 挂锅 | `小物件/gaosp.tscn` | 装饰（"前任店主的锅"） |
| 光源 | `Ganguo/OmniLight3D`、`house_/SpotLight3D` | 锅光随温度、店灯随天数变冷 |

### 9.4 待补 3D（很少，因为客人变 2D 了）

| 资产 | 工作量 | 备注 |
|---|---|---|
| 蘑菇 `mushroom` | 30 min | 体素，同风格 |
| Moon Dew 瓶 | 20 min | 或直接改色苹果醋 |
| 成品液面平面 | 30 min | 一个平面 + 卷动 shader |
| 门口剪影 | 10 min | 一张纯黑立绘即可 |

### 9.5 占位方案（美术没到之前）

- 客人：**纯色矩形 + 名字 + 表情色条**（`ColorRect` / `Sprite3D` 用 1×1 白图 + `modulate`）。
- 图形：用 `_draw()` 画圆/方/弧/三角（20 行代码），不依赖贴图。
- 这样 D1–D4 的试玩完全不被美术阻塞——**美术到位只换纹理，不改逻辑**。

---

## 10. 音频

| 类型 | 内容 | 数量 |
|---|---|---|
| 环境 | 夜虫、木头吱呀、远处风 | 3 |
| 交互 | 翻书、拿料、投料、搅拌、倒液、金币、铜铃 | 7 |
| QTE | 吸附 "click"、稳住 "hum"、失败 "thud" | 3 |
| 顾客 | 咕噜音节 4–5 个（随机拼接） | 5 |
| 音乐 | 1 首循环（手风琴 + 拨弦，约 3 min）+ Day4 变调 | 2 |

> 预算：一律用免费音源（freesound / Kenney / Sonniss），**不要自己录**。原型只做 QTE 三音 + 铜铃。

---

## 11. 排期

### 11.1 第 1 周：原型（见 §1.4）

只做手感 + 排队。周五出 5 人试玩结论。

### 11.2 第 2–4 周：内容与打磨

| 周 | 目标 | 退出条件 |
|---|---|---|
| **W2** | 4 天 10 客数据、真图形/立绘接入、书 UI、日结、升级 | 能连打 4 天（美术可占位） |
| **W3** | 叙事、每日店面变化、音效音乐、结局、存档、无障碍 | 完整一周目 + 结局 |
| **W4** | 平衡、Web 导出、itch 页面、3 轮外部测试、缓冲 2 天 | 可提交 |

**每周五硬指标**：能从菜单玩到当天结束。

### 11.3 48 小时版（若时间不够）

3 天 6 客 · QTE 只留吸附（去掉稳住/漂移）· 无升级无存档 · 结局二选一 · 保留拼句与控温。

---

## 12. 风险与预案

| 风险 | 影响 | 预案 |
|---|---|---|
| **QTE 不好玩** | 全作崩 | §1 原型周先验证；只调 `Tuning`，不加机制 |
| 排队变成焦虑 | 流失 | `queue_max`→2、降 `patience_front`、开预告 |
| **2D 立绘与 3D 店不搭** | 观感出戏 | 先出 1 张试画确认风格；fallback：立绘移到对话 UI（§8.4） |
| 美术延期 | 阻塞开发 | 全占位方案（§9.5），逻辑先行 |
| Web 兼容/性能 | 发不出 | D1 就切 Compatibility，第 2 周做一次 Web 试跑 |
| 英文文案太"游戏感" | 氛围差 | 全部走 `tr()`，集中在一个 CSV 里改，附录 D 已备稿 |
| 范围膨胀 | 做不完 | 只做 §1.7 之外的东西需写进 `IDEAS.md` 并顺延 |

---

## 13. 验收标准与 QA

**DoD**

- [ ] 从菜单 → 4 天 → 结局，全程无阻塞、控制台无报错
- [ ] 每单判定正确，做错时玩家能从反馈理解原因
- [ ] QTE 三档都可达；`R` 重听可用且 HUD 有次数
- [ ] 排队：3 人在场不重叠错乱、前移平滑、耐心环跟随正确
- [ ] `Wide tolerance` / `No Timer` 都能通关
- [ ] Web 版 Chrome/Edge 能完整玩一局
- [ ] 中途退出再进入能从当天继续

**QA 清单**

- [ ] 第一次开书的引导能跳过吗？跳过会卡死吗？
- [ ] 耐心归零时正在 QTE（应冻结，退出后才判）
- [ ] 坩埚 0/100 边界、连按 Space、炼制中途拿料
- [ ] 份量 3 但只做了 1 杯就上菜
- [ ] 开书时客人离场 / 打烊时间到，UI 是否正确关闭
- [ ] 排队客人离场时，队列是否正确前移（不能跳格/留空）
- [ ] 立绘在 16:9 / 21:9 / 窗口化下是否被裁切
- [ ] 两条结局都能触发，且不残留上一局状态

---

## 14. 发布清单

- [ ] 标题 **SHIFT**，副标题 *A four-night bar between worlds.*
- [ ] 标签：narrative, management, puzzle, godot, game-off
- [ ] 5 张截图：符文盘 / 翻译书 / 出餐瞬间 / 排队三人 / 结局招牌
- [ ] 8 秒 GIF：转正 → click → 书页翻 → "Tomato. Vinegar. Hot."
- [ ] 简介 3 段内（what / how / how long）
- [ ] Windows zip + Web 版；注明 "Mouse + keyboard, ~25 min"
- [ ] README 写清外部素材与许可证

---

## 附录 A · 词根全表（24 格）

| Shape | 0° | 90° | 180° | 270° |
|---|---|---|---|---|
| ○ | Vinegar `vinegar` | Moon Dew `dew` | not liquid | — |
| □ | Tomato `tomato` | Mushroom `mushroom` | not solid | — |
| ⌣ | Vine `vine` | Eyeball Candy `candy` | not bitter | — |
| △ | Hot | Extra Hot | Cold | — |
| · | One | Two | Three | — |
| ◎ | I | You | Not | Please |

> "—" = 暂不支持，保留扩展位。实际句子只用 6–10 格。

## 附录 B · 配方全表

| ID | 名称 | 原料 | 温度 | 份量 | 首现 |
|---|---|---|---|---|---|
| r01 | Tomato Sour | Tomato + Vinegar | Hot | 1 | D1 |
| r02 | Double Shroom | Mushroom + Vinegar | Hot | 2 | D2 |
| r03 | Iced Eye | Tomato + Eyeball Candy | Cold | 1 | D2 |
| r04 | Bitter Dew | Vine + Moon Dew | Hot | 1 | D3 |
| r05 | Red Earth | Tomato + Mushroom | Hot | 2 | D3 |
| r06 | Plain Sour | Vinegar | Cold | 1 | D3 |
| r07 | Triple Tomato Sour | Tomato + Vinegar | Hot | 3 | D4 |
| r08 | Bitter Return | Vine + Vinegar | Hot | 2 | D4 |
| r09 | Four-Way Stew | Tomato + Mushroom + Moon Dew + Vine | Hot | 1 | D4 |

## 附录 C · 数据（JSON）

```jsonc
// data/days/day_1.json
[
  { "customer": "rumi", "glyphs": ["square_0", "circle_0", "triangle_0"], "recipe": "r01", "patience": 180 }
]
// day_2
[
  { "customer": "grum", "glyphs": ["square_90", "circle_0", "triangle_0", "dot_90"], "recipe": "r02", "patience": 150 },
  { "customer": "nia",  "glyphs": ["square_0", "arc_90", "triangle_180"],             "recipe": "r03", "patience": 150 }
]
// day_3
[
  { "customer": "vess", "glyphs": ["arc_0", "circle_90", "triangle_0"],                "recipe": "r04", "patience": 130 },
  { "customer": "karr", "glyphs": ["square_0", "square_90", "triangle_0", "dot_90"],   "recipe": "r05", "patience": 130 },
  { "customer": "mute", "glyphs": ["circle_0", "triangle_180", "dot_0"],               "recipe": "r06", "patience": 130 }
]
// day_4
[
  { "customer": "rumi",  "glyphs": ["square_0", "circle_0", "triangle_0", "dot_180"], "recipe": "r07", "patience": 110 },
  { "customer": "grum",  "glyphs": ["arc_0", "circle_0", "triangle_0", "dot_90"],     "recipe": "r08", "patience": 110 },
  { "customer": "twins", "glyphs": ["square_0", "square_90", "circle_90", "arc_0"],   "recipe": "r09", "patience": 110 },
  { "customer": "owner", "glyphs": ["eye_free"], "recipe": null, "patience": 9999 }
]
```

## 附录 D · 英文文案全表

> 代码里用 `tr("KEY")`；`en` 是当前唯一语言，`zh` 列留空备用。

**HUD / 通用**

| KEY | en | 备注 |
|---|---|---|
| `hud_day` | DAY %d | 顶部左侧 |
| `hud_coins` | ¢ %d | 顶部右侧 |
| `hud_patience` | PATIENCE | 耐心条标签 |
| `hud_order` | ORDER | 订单卡标题 |
| `hud_serve` | SERVE | 出餐按钮 |
| `hud_brew` | BREW | 炼制按钮 |
| `hud_book` | BOOK | 开书 |
| `hud_relisten` | RE-LISTEN (R) | 重听 |
| `hud_next` | NEXT | 下一位 |
| `hud_pause` | PAUSED | 暂停 |
| `hud_resume` | RESUME | |
| `hud_settings` | SETTINGS | |
| `opt_wide` | Wide tolerance | 设置项 |
| `opt_notimer` | No timer | 设置项 |
| `opt_volume` | VOLUME | |
| `btn_quit` | QUIT | |

**翻译书**

| KEY | en |
|---|---|
| `book_left` | WHAT THEY SAID |
| `book_right` | ROOTS |
| `book_reading` | READING |
| `book_confirm` | CONFIRM |
| `book_unknown` | ??? |
| `book_legend` | Turn the glyph back to its slot. Hold SPACE to lock. |

**结果与反馈**

| KEY | en |
|---|---|
| `res_pleased` | "Yes. That one." |
| `res_neutral` | "Hm. It'll do." |
| `res_annoyed` | "No. Not this." |
| `res_silent` | "..." |
| `res_day_end` | DAY %d — CLOSED |
| `res_score` | SCORE |
| `res_coins` | COINS |
| `res_streak` | STREAK |
| `res_next_day` | OPEN TOMORROW |
| `res_line_good` | They'll come back. |
| `res_line_bad` | Word gets around. |

**升级**

| KEY | en |
|---|---|
| `up_pages` | Dog-eared Pages |
| `up_stirrer` | Copper Stirrer |
| `up_bell` | Counter Bell |
| `up_stone` | Warm Stone |
| `up_buy` | BUY |
| `up_owned` | OWNED |

**结局**

| KEY | en |
|---|---|
| `end_stay` | Somebody has to be in here before it closes. |
| `end_leave` | If you can hear it, you can stay. |
| `end_sign` | %s · OPEN |
| `end_credits` | SHIFT — made in 4 weeks for Game Off |

**旁白（Day 1–4）**

| KEY | en |
|---|---|
| `nar_1` | The shop is in the seam. On the first night, the sign lit itself. |
| `nar_2` | After sundown the street moved back half a meter. I counted three times. |
| `nar_3` | Tonight's guests have a second bend in their glyphs. |
| `nar_4` | The seam is closing. Tonight they'll come early. |

**图形名（书里显示）**

| Shape | en |
|---|---|
| ○ | Circle |
| □ | Square |
| ⌣ | Arc |
| △ | Triangle |
| · | Dot |
| ◎ | Eye |

**原料名**

| id | en |
|---|---|
| vinegar | Apple Vinegar |
| dew | Moon Dew |
| tomato | Tomato |
| mushroom | Mushroom |
| vine | Vine |
| candy | Eyeball Candy |

## 附录 E · 美术交付清单（可整段发给画师）

```
PROJECT: SHIFT (cozy 3D voxel bar, night, warm lamp light)
NEEDED: 2D character busts, storybook / paper-puppet style, 4px dark outline

FOR EACH CHARACTER: 3 expressions (neutral / pleased / annoyed), same pose,
same crop, same baseline — only the face changes.
SIZE: 1024x1024 PNG, transparent background.
FRAMING: bust, head to waist, hands visible (holding a mug / gesturing).
FACING: 3/4 view, facing screen-LEFT (the counter is on the left).
BASELINE: the "table top" line sits 40 px above the bottom edge — must match
across all characters and expressions.
SHADOW: optional separate soft ellipse PNG, 48 px tall.
NAMING: cust_<name>_<expression>.png   eg. cust_rumi_neutral.png
SOURCE: please send layered source files (PSD / Procreate / Aseprite).

CHARACTERS (prototype needs only the first 3):
01 rumi   — traveler, hooded cloak, quiet, big calm eyes
02 grum   — miner, broad, impatient, soot on cheeks
03 nia    — small kid, tiptoes to reach the counter, curious
04 vess   — priest, slow, long robe, glowing glyph on chest
05 karr   — hunter, bow on back, cheerful
06 twins  — two figures in one image, one order
07 owner  — silhouette / back view only, no face (the previous owner)

ALSO NEEDED (2D):
- six glyph shapes, 128x128, black line art, transparent, no gradient,
  must stay readable when rotated 0/90/180/270:
  circle / square / arc / triangle / dot / four-petal eye
- ingredient icons 128x128: apple vinegar bottle, moon dew vial,
  tomato, mushroom, vine bundle, candied eyeball
- one parchment page texture (1024x1024, tileable) and one panel 9-slice
- patience ring 256x256 (or tell me and I'll draw it in-engine)
```

## 附录 F · 待定

1. **排队客人的图形要不要提前显示？**（更难 = 只显示 `?`；更好规划 = 显示淡图形）→ 原型里做开关，D5 用试玩对比决定。
2. **要不要好感度/交租这种额外压力层？**（会削弱叙事，建议只在 W3 有余力时加）
3. **最后一位客人**是"剪影"还是"空椅子 + 图形"？（后者更省美术、更神秘）

---

*文档结束。改动请只动：§5.3 词根、§6 内容、§9.1 美术规格、附录 D 文案；其余系统不依赖具体内容。*
