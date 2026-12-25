# Migration Decisions — 历史

这里是已被后来的决定取代、或只有历史意义的条目，原文照录，顺序同原文件；每条第一行说明为什么在这里。
现行规则以 [DECISIONS](DECISIONS.md) 为准。引用写作 DECISIONS_HISTORY「条目名」。

以下「小屏战斗场景过半」「战斗一排」「小屏战斗排法」「战斗演出 E」「战斗界面 · 节拍条」五条由「战斗界面 · 图画」取代（老面板、两侧的旗、名牌、节拍条和小屏的另一套排法都删了）；「战斗演出 E」里擂台的两条更早已由「战斗观感 A」取代。

## 小屏战斗场景过半（owner 2026-12-18「接着做」，三种样子里选丙；续「战斗一排」「小屏战斗排法」）

- **之前（小屏，界面画布不到 600 高，鼠标尺寸）：** 960×540 的画布上从上到下是：留白 16、标题栏 52（「看起来X想杀死你！」一行 21 + 战斗记录一条 28）、场景 278、面板 170、留白 16。场景占 51.5%。对手不止一个时标题栏右边「换目标」的按键提示另起一行，标题栏 55。
- **现在：** 场景 317（58.7%），一对一和多人战一样。
  - **「想杀死你」小屏不钉**：它没有自己的一行了，标题栏是一行。说出来的时候它在战斗记录那一条里（红字），之后被后面的招式顶走；战斗记录仍以它开头，指着「死斗」能看到全部（`_pin_warning`）。宽排照旧钉着（「How a fight opens」）。
  - **上下留白 8**：战斗各排离屏幕顶和底 8，不是外壳的 16（`_content_rect`、`SHORT_EDGE`）；左右照旧。触屏尺寸（小窗口、手机）的留白不收，安全区照旧（那里面板也是收紧的，所以警告同样不钉；按键提示触屏本来就不显示）。
  - **拍数格的槽边 3**（原来 5，`BattleBeatChips.COMPACT_PAD`）：拍数那一排 36 高。
  - **「换目标」提示在对方人物牌下面**：小屏时它不在标题栏里（在那里它总要另起一行），站在对方那一栏的底下、人物牌的燕尾之下，一行，深色底；人物牌给它留了位置（`_place_target_hints`、`_flank_foot`）。宽排照旧在标题栏按钮下面。
  - **标题的行高封顶 34**：俄文的标题那一行原来 48 高（字体的行高；字是按宽度摆的方块，并不更大），把标题栏撑高 15。现在按标签自己量，行高超过 34 就减字号，不低于 18（`_fit_title`）。
  - **战斗记录那一条按实际宽度截短**：开场那一行写下时版面还没排好，长句（俄文一伙人的「想杀死你」）原来断在半个词上；现在行宽一变就重新截，末尾是省略号，悬停看全句（`_refit_recent`，两种排法都是）。
- **顺带的好处：** 场景一过 297，两侧人物牌放得下头像了（原来小屏只有字）。
- **为什么：** 1280×720 上面板和标题栏占了近一半。「想杀死你」整场钉着是小屏上最贵的重复：红字「死斗」和对面的人物牌已经说了谁要杀你。面板底下那 16 的留白只是漏出一条场景，放不了东西。
- **没动：** 规则、警告的原文和合并（「同名杀意合一行」）、战斗记录、宽排的一切。

## 战斗一排（owner 2026-12-18「把交锋条和拍数条并成一排」；续「小屏战斗排法」；owner 看过两种样子选甲）

- **之前（小屏，界面画布不到 600 高）：** 面板上面有两排：交锋条（缘由印、一句提示、出手顺序头像、「连战选招 / 不耗拍」12 号小字和抢攻 / 稳守 / 应变三个钮）和面板里的拍数条（还剩几拍、拍数格、一句话、全自动）。场景只占画面高度的 46%。
- **现在（只在收紧时）：** 一排，在面板里，横贯整块面板（盖过姿态列和「开战」印的上方）：缘由印 → 拍数格 → 还剩几拍 → 一句话 → 锁定、出手顺序 → 连战选招 → 取消 / 加力 / 全自动。场景占 52%。
  - **一句话：** 交锋条那句和拍数条那句并成一句。说得出具体事的缘由（危机「谁 · 什么招 → 谁」、精气神告急、谁露出破绽、得拍、换敌、追招、无招可用）写在句子开头；「点『开战』连续过招」这类通用提示不常驻，成了缘由印的悬停提示（印上的字和旁边「开战 / 接管 / 继续」那方印已经说了）。指着一招时仍是「占几拍、出完还剩几拍」。
  - **连战选招：** 三个钮变成一个，写当前选的那个，点一下换下一个（抢攻 → 稳守 → 应变）；宽度按三个词里最长的定，换的时候这一排不动。「连战选招」和各项的说明在它的悬停里，那行 12 号小字没有了。逐拍手动时照旧不显示。
  - **谁让位：** 句子先写全。放不下时「还剩几拍」先让（它站到了拍数格后面，让的时候格子不动；格子本身说了还剩几拍），再让出手顺序。出手顺序只看静止时的句子让不让（指着招式时句子变长，头像不跟着闪；那时有招式签）。
  - **顺手：** 姿态三个钮原来比旁边的招式排高（字自己要 30，排是 26），只是被上面的拍数条撑着看不出来；现在和招式排一样高，面板矮 8。
- **没动：** 宽排（交锋条自成一排、三个钮和小字照旧）；规则、拍数、连战选招怎么选招；手柄焦点区（这一排上能走到的仍只有取消 / 加力 / 全自动）；节拍填格的飞牌。
- **为什么：** 1280×720 上面板占了半屏，两排说的是同一件事（这一拍为什么停、该出什么）。俄文下两排的东西加起来比一排宽六成，所以要并就得有先后：句子最要紧，别的能从旁边看出来的先让。连战选招试过放在标题栏（乙）：俄文标题栏放不下，「死斗」偏离正中，而且离「开战」远；放在这一排的右端，正在「开战」印上方。
- **还差：** 目标 55% 在「小屏战斗场景过半」里做到了。俄文指着招式时那句话仍会截（招名长；招式签上有全名）。

## 小屏战斗排法（owner 2026-12-18「好的，做吧」：Codex 的小屏方案加四点修正；原型，样子待 owner 看过对比再定）

- **之前：** 界面画布不到 600 高（1280×720、1600×900、1080p 的「大」档都是 960×540）时，战斗面板靠缩字挤进去：招式牌 78×40、两行，第二行和指令、姿态、节拍条的句子都是 12 像素（12 点的像素字压成 8 格，笔画缺）；姿态挤进指令那一行；英文、俄文的招名只剩开头几个字母；宽排里指令一行放不下时也缩到 12。
- **现在（只在收紧时）：** 不缩字，少摆东西，面板上的字都是 18。
  - 招式排成两排：一个标签两招，上下叠着，每块牌一行、宽一倍，只写招名（标签和几拍在这一列的头上，本来就有）。
  - 指着哪一招（鼠标悬停或手柄焦点），面板上方立一张**招式签**（`BattleMoveCard`）：全名、标签和拍数、不能出的原因（拍不够、够不着）、这一招的原文和标签的说明，对上他的起手时盖「克 / 怕」。0.12 秒浮出，换一招不重放；别的按钮不动。它站在两面旗之间，不挡双方的气和他的起手。牌子自己不再带悬停文字。
  - 价钱画成金色菱点（和列头、节拍格一样一拍一点）：姿态、绝招、运功、逃跑上不再写「耗 1 拍」。当前姿态是朱漆那块。
  - 姿态留在左边一列，和招式、指令的三行对齐。
  - 没有克制环（牌上的印和招式签说了）；右边只剩「开战 / 继续」那方印。
  - 面板的木框上下各收几像素。
- **两种排法都改的：** 指令一行放不下时不缩字、不滚动：先把逃跑、投降收进行尾的「…」，还放不下再把运功的几项也收进去（俄文的三个绝招就是这样）；放得下就照旧各有各的钮。「开战」那方印按字宽加宽，不缩字。
- **没动：** 规则、拍数、手柄焦点区（两排之间上下走，最上一排往上是节拍条，最下一排往下是指令）；宽排的样子；新手引导照旧（克制那一步在小屏指招式列头，逃跑收起时指「…」）。
- **为什么：** 小屏挤，是因为同一套东西硬缩进去；1280×720 是最常见的窗口，12 像素的字在那里最难认。招名和几拍要一眼看得见，别的等指着再说。
- **还差：** 场景露出来的高度是屏幕的 46%（原来 48%，Codex 的目标 55%）：两排牌子比原来高，靠木框收回一部分。要到 55% 得把上面的交锋条和节拍条并成一行，等 owner 看过再定。两面旗上的小字、节拍格里的「将用」还是 12。

## 战斗演出 E (owner 2026-11-08 看了包 D：「左右两边分的不明显，像素人物，就这么放在一起就像一堆小人；卡牌显示的两方也不明显；UI 需要重新设计一下……尽量设计出一个比较有特色的 UI 布局」；和 Muse 谈了两轮，方向 B「对面开打」；owner「你把两种面板样式都做出来我看下」，看过后 2026-11-09 定阵旗、要体素做、会动、开场飘入、出招时鼓动；纪要 `build/plans/战斗UI重做_与Muse讨论.md`)

- **ES2：** 没有这块面板；只改界面和画面，**规则、结算、站位、存档都不动**，经典模式一样。
- **我们（改了「战斗演出 A」的卡片排法）：**
  - **两侧大面板**：没有一排卡片了。你的卡片成为屏幕左边的一面大面板，右边一面是对方那边的焦点：先是等你了结 / 放过的人（他倒下以后你另选了目标，就让给那个目标；他的名牌照样写着倒，再选回他，按钮也跟着回来——审查 2026-11-12 补上入口：倒地的人名牌可点、Q / E 也轮到他，只换右边的面板，不改战斗的目标；他醒来、被了结或放过时记号清掉；没有人可打时右边优先给还在等的人），其次是当前目标；按 Q / E 换目标时右边跟着换。面板上方是这个人的立绘胸像（`_bust.png`；敌人有怒容就用怒容，你的按性别），按立绘像素的整数倍放大，两侧取同一档；地方不够时不显示立绘（720 下就是这样）。下面是原来卡片上的几行：名字、气条、气、精 神（面板窄，只写当前值，满值在悬停里）、内力，或者预判、起手，再下面是状态。了结 / 放过的按钮、飘字、震动、倒下的印章都照旧在面板上。
  - **体素阵旗**（owner 2026-11-09 选了阵旗：「旗要设计的有质感……要真的像动态的旗子，用体素做」；`BattleVoxelBanner`）：面板衬在一面体素旗上。
    - 布用阵营色染深（你方铜绿、对方朱漆），有织纹；两边一道亮色布边加一道织金线；底下深色的边，最下面是燕尾。两条燕尾尖上各垂一根穗，打一个结、下面有流苏。
    - 旗杆横在顶上，两头伸出布外，当前目标那面的杆头是金色。
    - 布一直在微微飘（`banner_cloth.gdshader`），越往下摆得越开；整面旗还挂在杆上前后荡、左右轻摇（owner 2026-11-09「像挂在那里那样有一点前后左右摇曳」），出招时猛抖一下再慢慢停；镜头从侧上方看，看得出砖块的厚度和旗的前后摆动。
    - **开场**：面板滑入时旗从杆上一路放下来，展开时抖一下，0.35 秒（随「战斗速度」）；字跟着布显出来。战斗中换了目标，新的右面板也会这样放下来。
    - **出招**：哪边出手，哪边的旗鼓起来，再慢慢平复。普通招小鼓，重招大一些，绝招和致命一击最大。
    - **字跟着布走**（owner 2026-11-11「战旗在飘动/抖动的时候上面的字不跟着动，感觉字和战旗没有在一起」）：旗的摆动改用旗自己的时钟（着色器的 `clock`，不再用 `TIME`），GDScript 照同一套算式算出旗面正中此刻的位置，面板（立绘、名字、气条、几行字、印章、了结 / 放过）绕旗杆中点跟着转、跟着上下伸缩，最多转 0.08 弧度、伸缩 6%；旗面贴图按反变换画，旗本身不多动。倒下的面板照旧整面歪着。布局测试量的是不算摆动的位置（`laid_global_rect()`）。
    - 水墨样式试过，owner 没选，已删掉。
  - **倒下等你选的时候**（owner 2026-11-09 试玩：老鼠倒下后「战斗结束不知为何卡住了」——其实是在等了结 / 放过，可那两个按钮压在窄面板的几行字上、被倒字和遮罩盖着，看不出是要选的）：右面板上的「了结 / 放过」单独一行放在最下面，金字，画在遮罩上面；倒字挪到上面立绘处。这时你去点招式（没有别人可打），提示条写「对手倒下了，先在右边的旗上选「了结」或「放过」。」，两个按钮闪三下。审查 2026-11-12 补：不等你点招式——一对一时招式全灰、点不了，所以一到「等你选、没人可打」就写这句、闪按钮，焦点交给「放过」，两钮接进方向键的链；一打多时还有人站着，招式照出（核心改打站着的人），不再拦。
  - **名牌**（`BattleNameplates`）：台上每个人脚下一块小牌，写名字（阵营色：你方铜绿、对方朱漆）和一条细气条，读的是这个人卡片上的气，跟着同一拍演。当前目标金边；不能选的变暗；倒下的名字后写倒 / 亡。同一列后排的人用瘦牌挂在头顶，前后排的牌不会叠在一起；同排太挤时牌变窄、名字截断。点对方的名牌就换成他做目标；悬停看他卡片上的说明。头上原来的白字名字这时不再显示。
  - **擂台更薄更碎、夹着发光砖**（owner 2026-11-09，参考 Max Parata 的 voxel ancient environment 那种遗迹感）：每层台阶厚 0.065（原 0.1），边上的砖缺得更多（jitter 0.34），高低差更大；切磋和拆招台下也撒碎石。每层边上约一成多的砖、台面里零星几块换成会发光的「符石」，慢慢明暗起伏（`glow_brick.gdshader`）。颜色按模式：切磋青玉、拆招暗金、死斗余烬橙红（`looks.*.glow_bricks`）；切磋变死斗时跟着换色。四角的旗 / 火盆改为放在离角最近的砖上（边缘碎了也不丢）。
  - **台面分两阵**：顶层左半（你方）从前沿打铜绿地光，右半打朱漆地光，到后三分之一淡掉；中间一道暗缝。强度按模式：死斗左 1.0、右 0.9，切磋和拆招左 0.75、右 0.6。每一层台阶的前沿亮一排，台阶读得出层次。
  - **镜头和取景**：取景带改成两块面板之间、标题下、底板上的那一块。一对一最近推到 0.35（原来是 0.4）。
- **为什么：** owner 说两阵分不出、卡片和人对不上。Muse 的诊断是：每一层都是满宽横条，720 下场景只剩一条细带；卡片在屏幕上、人在世界里，中间只靠名字连。方向 B 把卡片和人合成一样东西（名牌），立绘第一次在战斗里露脸，左右两侧、地光、名牌颜色、面板色边四条线索说的都是同一件事。
- **偏离 Muse 的稿子：** 精 / 神只写当前值；地光比效果图强；720 下面板不放立绘（Muse 设想 96px 的头像，但底板 230 高以后放不下一整倍）。
- **不做：** 帮手和其他敌人的大面板（只有名牌，悬停看详情）；手柄在名牌之间移焦点（换目标仍是 LB / RB）。
- **后来：** 「擂台更薄更碎、夹着发光砖」「台面分两阵」两条随擂台一起由「战斗观感 A」取代（没有台面，也就没有发光砖和地光；两阵靠左右站位、名牌和面板的颜色分）；一对一最近的镜头由 0.35 改到 0.12。面板、阵旗、名牌照旧。
- **测试：** `battle_stage_test`（发光砖夹在石砖里、不到三分之一；后排判定：一列三人里最近的在前、另两人在后，你和单独的帮手不算；真实战斗里：死斗两半地光的强度、你的卡片在左面板且选了你的立绘、店小二在右；两块名牌左右分开、你的在脚下；点店小二的名牌就选他；两面体素旗（目标的杆头标出）、开场结束时已放下、店小二出手时他那面旗鼓动而你的不动），`combat_multi_target_test`（E 选 A、排定后 E 换 B：B 在右面板而且金色、A 的卡片写已排定目标；Q 回到 A；150% 下左边是你、右边是 A、B 没有卡片；E 以后 B 进右面板），`battle_presentation_test`（各种窗口下战斗内容不出界）。

## 战斗界面 · 节拍条 (owner 2026-11-07「战斗界面有点丑，玩家看不明白拍、攻守、虚实，武功一多按钮更难看」；与 Muse 三轮商定第一步、两版效果图，owner 2026-11-08「可以做了……按照你的想法做就好了，注意界面的合理分布」；纪要 `build/plans/战斗界面_与Muse讨论.md`)

- **ES2：** 没有这块面板（命令行）；改的是「战斗拍数 B」的版式和措辞，**不改规则和结果**（拍价、交手序、赢拍、收势、忙都照旧）。
- **我们：**
  - **拍在界面上叫「手」**：「还剩 2 手」「重 · 2 手」「手不够」「剩 2 手」「抢得一手（隙）」、见识录「第 1 手总是…」；代码和规则条目里仍叫拍。
  - **节拍条**（底板最上一行，取代 26×16 的小筹）：「还剩 N 手」+ 一条木槽，一格一手（96×44，矮屏 56×28）；花掉的格染标签色写一字，重招占两格连成一块；收势 / 忙的格划掉；赢来的格金边、角上小字「隙 / 压 / 连」；门派这回合还能挣手时，后面一格虚线金框，里面写挣法（封山「对方打空 / 得 1 手」）；轮到你出的那格金边加小三角。条后一句话：平时「他起手：守」（没看熟「？」，守势写「守势」）；出完一手写结果「你出虚，对上他的守 · 被克」（用出手前他亮的那一招比，和结算里的克制同一个依据；审查 2026-11-19：那一招卡片上还写「？」时不写名，只写「你出虚 · 被克」，不说出没认出的招；原来的「他起手守」改成「对上他的守」，免得和后面的「他起手：？」挨着）、挣到手加「多一手（隙）」；鼠标或焦点停在招上写「空山鸟语占 2 手，出完还剩 0 手」/「出完你这回合没手了，他连出 2 手」（一对一时），手不够红字「不够：空山鸟语要 2 手，你还剩 1 手」，同时条上那几格出虚影（不够是红的）。
  - **出招分四栏**：按标签快 / 重 / 虚 / 守（再有平招第五栏），栏头小色块 + 一字，栏内照招式原顺序，顺序整场不变；没有招的栏不画。副行只写「标签 · N 手」——**删掉「克他这招 / 被他克」**：按钮替玩家算好克制，玩家就永远不用记环（Muse 11-05 提的这一行，与同一轮「不标推荐」冲突，这次留后者）。引 / 守 / 逐 的门派分组不再画在面板上（数据里的 `group` / `groups` 留着，锁招仍按它）。
  - **克制环**（样子已由「战斗观感 C」的「双印对线」取代）：面板右侧一个菱形（上快、右重、下守、左虚，顺时针箭头即「克」），他起手的那一印圈出；指着某招时亮那一类的两条箭头，出去的标「克」、进来的标「怕」，其余变淡。它是一张图，不是建议。
  - **命令行**：绝招一钮一个（按钮只写招名「封字诀」「玄羽乱舞」，角上价钱「2手」；一出就让自己忙得比价钱久的，悬停和条上写「出手后自己要忙 3 手」——玄羽乱舞价 1、自忙 3）；所有运功收成一个「运功」按钮，点开列各项和价钱，用不了的灰掉写原因；逃跑、投降是小铜钮放在后面，再后收势；等你出招、取消、加力、改为自动在同一行末尾（矮屏移到节拍条末尾）。
  - **矮屏**（逻辑高 < 600，1280×720 窗口是 960×540、150 % 桌面是 853×480）：招钮 84×42、副行小字、栏距 8，姿态到命令行开头，命令行用小号字，环 76×68；一屏放得下八招、四绝招、运功、逃、降、收势和环。
- **为什么：** owner 的三条；Muse 第一轮：四栏是出招时要做的决定（「他守，我出什么」），门派分组是设定；个性靠招名、每栏满不满、挣手的规矩；亮「克他那一栏」就是变相推荐，所以用环图连上而不评价；节拍条放在出招区紧贴按钮，用结果教而不是用预测教。
- **偏离 Muse 的定稿：** 逃跑、投降不收进「其他」菜单（少点一下，按钮也放得下）；第一场那句教练提示没做（见下）；节拍条只画自己一条泳道。
- **不做（这一步）：** 对手泳道和整回合播放光标；教学触发与分步解锁（含第一场一句提示）；出战装配；给绝招补标签；顶部三区、战斗记录、旁白；经典模式不变（没有节拍条和价钱，副行只写标签）。
- **测试：** `battle_interface_test`（四栏顺序与色、副行无评价、节拍条的格 / 剩几手 / 虚线格与挣法、一句话的三种、虚影与不够、克制环的圈与亮、运功菜单与灰掉的项、绝招价与自忙、矮屏高度与焦点、FocusTip「手不够」）；`internal_power_combat_test`、`modern_fixes_two_test`、`waterfog_celestial_test` 改成从运功菜单选；措辞改「手」的套件跟着改字。

以下「金线木牌」由「一笔」取代。

## 金线木牌（界面普查第 8 项，owner 2026-12-16 选 A）

- 普通按钮、未选中的切换按钮和默认下拉框沿用像素木纹，铜角收边。悬停或获得焦点时，金线从中间向两端展开，按下仍下沉。长按钮的装饰给文字和按键图标让位。
- 统一木框上的普通按钮，保留朱漆主按钮、危险按钮、青铜小按钮和各页专用样式。仅改呈现，操作和焦点走向照旧。

以下「师娘线修补一」和「第四鞭」三条的离门与赴湖规则由「师娘线修补三」取代。

- **回派的人：** 《孤亭剑泣》要「山门复命」。离了天邪，势力线永久断（「线断了」），潘军禅不再派山门的差事，所以复命前离门、后来又回派的人永远开不了这条线，事前也没有提醒（实跑复现在 `faction_celestial_a_test`）。现在线断过的人回了天邪，裴令仪不问山门，其余照旧（成年、天邪神功 40 级），她的招呼和门槛话各多一句。没离过门的人照旧要先复命；课上到一半离门的照旧失约（那一条改投前有提醒）。
- **问之前的提醒（`confirm_warns`）：** 问话前的确认框可以按玩家的情况多几行（`{when, text}`），写明这一问对他永久关掉什么。瑷伦「湖底」加两行：接过三鞭、这一课还没了结的人看到「她这一走，东厢「第四鞭」那一课就不再开了；没上完的，也到此为止」（还没做护法的也算：蓝止萍往后还肯让他做，课就还上得成；已经松手学成、错过、离了庄门或宝衣另有去处的不提）；系过发、夜里还有那盏茶的人看到那盏茶往后没有人斟。规则没动：叫走即失约、终章后不恢复，要不要改成「主线借走只暂停」等 owner 定。
- ES2 的瑷伦只在收徒时试三鞭，寒雪鞭法没有绝招（`d/latemoon/room/npc/elon.c`、`daemon/skill/snowwhip.c`）。续写以第四章的守衣人考验为引。祖师在东厢梅花几旁用蓝绢教收劲，护法可凭老妇的鞭谱达到门槛（`room/eastroom.c`、`room/npc/obj/whip_book.c`）。不改拜师与宝衣去向，不代授门派基础。夜课婢女暂退，问湖底召走瑷伦或断线则未完的课失约。婢女刷点改为随剧情在场，更新世界修订号。

以下「成长横幅」由「成长纸卷」取代，战斗和到达横幅的字形规则沿用。

## 成长横幅 (owner 2026-11-29 试玩「拿到推荐信那个屏幕上冒出老的提示动画很丑，且看不清，而且在别的语言显示下还有问题，你查一下，同时检查所有这种提示横幅」；看过三种样式的录像后选卷轴，「换成深色底浅颜色字」，两种深色里选「ink 墨褐」)

- **之前：** 成长时刻（「练功演出」）用战斗绝招那道笔刷横幅：浅色笔触上写深色志莽行书、外加黑描边，字糊成一团；中等的时刻约 1.9 秒，字真正能读的时间不到 1 秒；压在状态卡边上。志莽行书没有西语葡语的带音标字母、俄文、韩文、日文假名和不少繁体字，缺的字由系统字体补，韩文成了黑体且出了笔触；文字没经过 `ShownText.of()`，西语葡语俄语屏幕上露出 `{:0}`、`{:им}`。到达横幅的「地区 · 地点」在俄语西语里最长比屏幕还宽。
- **我们：**
  - 成长时刻是一幅从中间向两边展开的深色卷轴（`MomentBanner`）：墨褐色绢面、上下裱边各一道金线、淡淡的织纹，两头木轴带金色轴头；字是界面的像素字（各语言用自己的像素字形）、米白色，字旁一枚这类时刻颜色的小印（技能金、上限青、剧情物品紫、任务和拜师朱砂）。停够了再卷回去。放在屏幕高度 0.3 处（状态卡下方）；一行最宽到屏幕的六成，再长就折行；不出屏。颜色在 `growth.json` `moments.banner`，各时刻的颜色是 `accent`。
  - 停的时间加长：小的（技能升级、上限）约 1.8 秒，中的（学会武功、剧情物品、任务完成）约 2.9 秒，拜师约 3.5 秒（`growth.json` tiers 乘手感 `growth_moment_ms`）。
  - 成长时刻的文字和别的填好的句子一样经 `ShownText.of()`：名字带冠词、变格，不留标记。
  - 战斗里的笔刷字（绝招名横幅、头顶招名、战斗标题、胜 / 败印章）只在志莽行书有那种语言全部字母的语言里用它（`languages.json` 的 `brush`：简体中文、英文）；别的语言用该语言的像素字，字号取像素字清晰的那一档，不再一半毛笔一半系统字。绝招名太长时写小，留在屏幕里。
  - 到达横幅的字连同木牌比屏幕宽时折成两行。
- **测试：** `growth_moments_test`（卷轴不出屏、长句折行、展开停留卷起；西葡俄韩日繁的文字没有 `{` `}`，这些语言战斗笔刷字换像素字且字号清晰，英文仍用毛笔，切回后恢复）；`battle_scene_show_test`（超长绝招名写小、在屏幕里）；`feel_test`（西语长地名在各界面缩放下都在屏幕里、不压状态卡和房间描述）。

## 像素界面的普通按钮（下列两处的铁板按钮由「金线木牌」替代）

- 界面是做旧的乌木、铁、青铜、朱漆和纸：框里乌木长板、四角包锈铁的窗口，铆钉铁板按钮（下沿流锈，按下下沉），长铜绿的青铜小按钮，掉漆的朱漆主要按钮，暗红危险按钮，撕边纸气泡；轮廓有缺角，面上按控件撒裂纹、锈斑、砍痕等痕迹；灯火黄方框加晃动箭头的焦点。所有文字是缝合像素 12 px（18 / 36 两档，霞鹜文楷补缺字），界面缩放对齐到整数个屏幕像素一个字点；地图上头顶的名字、出口名、警觉标记、指路 / 目标、地上东西的名字也是像素字，各立在一块深色小木牌上，占画面的比例固定、偏小（名字约是画面高度的六十分之一，字点取整个画面像素、宁小不大，窗口和全屏一样；不跟界面和界面缩放、不跟地图取景，镜头推近也不变大），招牌等地图上的字仍是霞鹜文楷。「世界里的字」「名字牌的大小」颜色只在 `UiPalette`，样式只在 `GameTheme`。「像素界面」游戏菜单开着时状态卡和提示收起；角色页是一幅画轴加四格和一条历练路（「角色页」），任务分成凹槽卡片，武学是左边武学谱、右边选中那一项的卡片（「武学谱」），背包是一块铺开的蓝印花布（「背包页」），百科是左列表右正文、选中即读（「背包」；B / Esc 关菜单），系统按钮居中一列。世界里的 HUD 卡片、交互窗口、对话框（名牌）、气泡（纸）、提示条也换成方块；交互窗口约占屏幕六成，标题是名字加强弱小牌（放不下时从前面整段截掉称号，名字留全，整个称号在悬停里），「E 交互」在目标脚下，不再有光圈（「交互闪光点」）；会拼命、会昏倒、会丢东西的确认用暗红。战斗面板也用这一套：卡片按内容收紧、居中并排，目标是灯火色边，招式和姿态选中是朱漆。「界面样式」

  - 普通按钮：铆钉铁板，下沿流锈。次要按钮（原来的石块）：长铜绿的青铜。主要、危险按钮：掉漆露出木头的朱漆，四角镀金钉。

## 任务页旧版现行规则（由「山水行路册」替代）

- 任务页是「行路帖」：左边目录——「进行中」的每件事一行，名字下面是它自己的下一步；了结和中止的折成一行「已结 N 卷」（打开后按主线／势力／地区／差事分组），见闻链折成「见闻 N 则」；朱鸿雪的差事、「留在路上的」各自一行；「消息记录」一行钉在目录底部。右边是选中的那件事：名字、地方、一句话，「下一步」一块（这一步要找的人的头像，没有头像就是地方的一字印；这一步有去处就有「在地图上看」，点了到地图页选中那处），清单，下面一幅走过的路——每记下一步一个点、要做的这一步是金色方印、做完的以朱印收尾，键或鼠标停在哪个点上，路上方就写那一步的整句和那一步的人；没走到的步骤不画也不写。打开时默认选中「目标」行跟着的那件事；焦点从页面外进来落在已选中的那一行，在目录里上下走才换选中；打开约 0.3 秒（各行依次淡入、路重新画一遍）。只改呈现。「任务页」

由「山水行路册」替代下列旧版任务页设计。

## 任务页 (owner 2026-12-05「看看菜单界面里面别的界面还有什么可以优化的，要做的酷炫一点」「和muse讨论一下先」；看过两种样子的录像（甲「行路帖」/ 乙「大路」）：「用甲 行路帖」；与 Muse 两轮讨论。取代「任务系统」「界面重做 2」里任务页的排法——四栏、一事一卡)

- **ES2：** 没有任务页：`quest` 命令只写朱鸿雪那一件差事的两行字。这一页是呈现，**任务的规则、记录、存档、追踪哪一件都不动**，页面列的东西还是原来那些（`StoryQuestLog.shown`、`JournalLog.shown`、quest.c 的两行、「留在路上的」）。
- **之前：** 主线／势力／地区／差事四栏从上往下排，每件任务、每条见闻链一张卡，卡里是名字、一句话、「下一步：…」、清单和记下的每一句；了结的和进行中的混在一起往下滚；「消息记录」在最底下。任务一多，要做什么得滚着找。
- **我们（`QuestPage`）：**
  - **目录**（左，宽 320）：「进行中」的每件事一行——线的颜色一道竖条（主线朱红、势力金、地区青、差事米）、名字、名字下面一行它自己的下一步（放不下截短，整句在悬停里）。了结的、中止的折成一行「已结 N 卷」，打开后按线分组，一行一件，行尾一枚小印（做完是勾、中止是叉）；见闻链折成「见闻 N 则」。朱鸿雪的差事、「留在路上的」各自一行。「消息记录」一行钉在目录底部，不随目录滚走。
  - **选中的那件事**（右）：名字（标题字）、地方（线色小方点）、了结的在右上盖一枚印；一句话；**「下一步」**一块——这一步要找的人的头像（步骤的 `target.npcs` 里第一个有头像的；没有就是地方的一字印），这一步有去处时一枚「在地图上看」，点了到地图页选中那处（`MapPage.show_place`；沙盘上还没有的地方不露出来，选中的是去那儿的路上已知的最后一处，和「目标」箭头站的是同一格）；清单（三条以上排两列）。名字一行放不下（译文可以是页宽的两倍）就在行内换行，地方落到名字下面；头像按图自己像素的整数倍画（「人物外观」），小窗口里因此比 2560×1440 时占的地方大。
  - **走过的路**：右边余下的地方是一幅画——暮色、红日、两层墨山、近处的松，一条路从地方的一字印出发，每记下一步一个点，要做的这一步是金色方印、后面是渐淡的虚线（路还没完），做完的以朱印收尾、中止的是叉。键、手柄或鼠标停在哪个点上，画上方的框里就是那一步的整句和那一步的人；默认停在最新记下的那一步。**没走到的步骤不画、不写**（页面读出来的文字里也没有）。
  - **默认选中**「目标」行跟着的那件事（`StoryQuestLog.tracked`），没有就选第一件进行中的。键和手柄从页面外进来落在已选中的那一行（不因为落在第一行就改选）；在目录里上下走才换选中；折叠行用键打开后焦点留在它上面，右边不重画；鼠标点哪一行，一下就选中。从目录按「右」到右边第一处能停的地方（滚在视野外也到）。**选中的那件事做完或中止了**，页面回到要做的事上（追踪的那件，否则第一件进行中的），不停在刚了结的那卷上；本来就选着已了结的，留着。
  - **消息记录**：选中那一行，右边换成记录；「消息」（`open_messages`）直接到这一行。看记录是「看一眼」：页面关上再开，回到要做的事上。
  - **打开**约 0.3 秒：目录各行依次淡入，路从头再画一遍。页面开着时有新记录，只换内容，不重播。
  - **小窗口**（1280×720）：同样的两栏；右边放不下（清单长、译文长）就在自己的框里滚，目录和「消息记录」不动；路的画最矮 150，画上的句子框不压住路上的点；步骤多的路（十四五步）点挨近些，不出画。
  - `shown_text()`（测试读的）照旧把整页读出来——「留在路上的」，再主线／势力／地区／差事各线的任务和见闻链，一栏没东西就不写——与选中哪件无关；`JournalStories`（旧的见闻卡）删了。
- **没照 Muse 的三条：** 顶上不另加一条「当前主线下一步」（默认选中的就是它，下一步一块已经是第一眼）；路上的点不写字（步骤没有短名，只有整句）；下一步的人**没见过也显示头像**（知道该找谁比保密要紧）。
- **为什么：** 现在的 RPG 任务页是「左边一列、右边一件」：进行中的几件事和各自的下一步一眼看全，做完的收起来。路是这一页自己的画面，和角色页的历练路、画轴是同一套东西（「角色页」）。
- **测试：** `quest_page_test`（什么都没有时的样子；进行中的行带下一步、悬停是整句；默认选中被追踪的那件；了结的折叠、展开、合上后选中退回进行中的；路上的点数、停在点上换句子、没走到的步骤不出现；差事、留在路上的、消息记录各一行；焦点从外面进来不改选、行间移动改选、折叠行留住焦点；2560×1440 和窄页都放得下、小窗口里右边自己滚；鼠标从页面别处一下点中；选中的做完了回到要做的事；看过记录再开不停在记录上；长名字换行、十五个点不出画）；`map_atlas_test`（「在地图上看」到见过的地方选中它、没见过的不露出来、没有地图页时不动）；`game_menu_test`、`cloud_quest_test` 跟着改；读 `shown_text()` 的二十几个套件不用动。

## 标题画面旧版现行规则（由「云开见镇」替换菜单样式）

- 标题画面：开场满屏云，云从太阳处散开、光柱从 logo 笔画间射到沙盘上（拨云见日）；logo 是平面的水墨题字，不做浮雕和金属质感：主标题（中文云峰飞云体毛笔字「东方故事」，粗犷带毛边，四个字大小不同、挨得紧、沿中线小幅起伏，带一点枯笔飞白；英文用飞云体自带的拉丁字母写成 Eastern / Stories 两行（owner 2026-11-22：英文主标和中韩一样是毛笔字），比「东方故事」高时整体缩小、左边仍对齐菜单；韩文추사 사랑체 Bold 毛笔字「동방이야기」，五个字同样排；日文衡山毛筆フォント行書毛笔字「東方物語」（「故事」在日语里是典故），四个字同样排；俄文 Mister Brush 粗犷干笔大写「Восточные / истории」两行，排法同英文；巴西葡语 Water Brush 加粗的潦草尖锋草书「Histórias / do Oriente」两行，第二行右错；西语用飞云体自带的拉丁字母写「Historias / de Oriente」两行，同英文主标一手字（owner 2026-11-28）；繁中暂用简体「东方故事」那张毛笔字——飞云体没有「東」）下方一行端正的副标（Cinzel 或霞鹜文楷，居中、字距适中；拉丁副标至少主标宽度的 7.5%，又扁又长的「동방이야기」下和「东方故事」下一样大）：英文界面（以及没有自己主标的语言）英文做主标、副标写「东方故事」，其他语言本语言做主标、副标写 EASTERN STORIES（owner 2026-11-22，去掉了试过的绸带）；毛笔主标右下朱红「侠」印；标题和菜单在左侧排成一列（手机上也是；比 16:9 宽的屏幕上标题保持 16:9 时的大小和位置，多出的宽度给沙盘），屏幕左侧一层暮色渐变，沙盘留在右边。开场以云为纸：黑墨从笔画中心洇开、从左到右写成，副标浮现，印章独占一拍盖下；云散时一道金色光带从左扫过，墨字变成宣纸白、暮色随之出现，之后菜单才出；选项切换时金光扫过、选项天气等菜单出来才飘；菜单是左下一列像素体素字（各行把像素字行高上下多出的空白收掉、行距 0，整列落在副标下面，owner 2026-11-22 选收紧行距而不缩主标；界面按整档放大时，标题菜单另选最接近它在 1920×1080 时占屏比例的整档、不比界面大：1280×720、1366×768 下小一档、行距 14、列往下挪，owner 2026-11-23 嫌低分辨率下菜单仍挤、抢标题的戏；手机上不缩），选中时朱笔垫底、镜头飞到那一项的地方并写出地名、那里的天气从这一项飘出；开始旅程时字微亮、从左到右化作云烟升散（此时太阳压低），烟散后云才合拢、白光后进世界，开始本身不等动画。「标题画面」「手机试玩：标题菜单和手柄」

## Currency exchange / payment core (S3B only) — A 款

(商店和还债的部分已被「凑不整就不收钱」取代，2026-11-19：`pay()` 凑不整时先拒绝，不再付到一半；`can_afford()` 本身照旧。)

- **A — Type A:** Preserve executable `can_afford()` presence checks, strict `<` comparisons and
  distinct 0/1/2 meanings, including false rejections and false-positive1. Coin100 paying100 is2;
  silver1 paying100 and gold1 paying10000 are1; gold1+silver1 paying9900 is1 although payment fails.

## 空手对兵器（双向招架） (全项目审查第四批 2026-11-12「练拳的角色打不过主线必打的仗」；owner 2026-11-12「按推荐调」：空手也要打得过，加数据旋钮，拳、剑两种角色都在六成上下，记进 DECISIONS)

(招架两个旋钮双向的这一版，2026-11-20 被 DECISIONS「空手对兵器」取代：owner「按推荐」，招架只往玩家这边偏，玩家拿兵器时照 ES2。)

- **ES2（`adm/daemons/combatd.c` do_attack() 第 (4)(5) 步、`std/force.c`）：** 空手的人挡不了兵器（招架力 0）；拿兵器的人挡空手，招架力翻倍；空手出手没有兵器那一份伤害（`apply/damage` 是兵器的），只有力量那份；内力比对手弱时，空手出手还会被反震。
- **之前：** 新玩家遇到的第一个师父（雪亭镇淳风武馆）教的柳家拳是空手功夫。练柳家拳、只走主线的角色（三个种子各 15 局合计，见「主线必打的仗」）：第三章祭坛 5%、狱卒 0%、第五章树洞 2%、第六章踏平工地 26%（七个帮手在场）、潜入 36%（郭承并肩）、终章湖畔 0%、商玦 0%、侮天鬼 0%；同样经验的剑系角色 57–95%。预判说「必败」，第二句却怪经验。只加招架（16%）或只加伤害（16%）都不够。
- **我们：** `pacing.json` 三个旋钮，只在玩家自己的仗里起作用（玩家出手或挨打的那一下；NPC 之间照 ES2）：
  - `armed_parry_percent` 100（ES2 200）：兵器挡空手不再翻倍——NPC 拿兵器挡玩家的拳，玩家拿兵器挡 NPC 或野兽的空手，都按招架力算这么多。
  - `bare_parry_percent` 100（ES2 0）：空手挡兵器，按自己空手功夫的招架力算这么多——玩家空手挡 NPC 的兵器，NPC 或野兽空手挡玩家的兵器，都一样。
  - `bare_damage_percent` 120（ES2 0）：玩家练过拳法的空手（手里没兵器、空手启用了一门拳法）出手，另加启用后空手等级的 120% 作兵器那一份伤害（第三章约 45，终章约 115；长剑 25、大秦短剑 55、旋芒 95）。没练拳法的空手没有这一份。
  反震照 ES2（主线必打的仗里只有侮天鬼内力够大，见「主线必打的仗」）。预判跟着同样的旋钮算；玩家空手对着拿兵器的人，换成练过拳法会好一档时，第二句说「他有兵刃在手，你空手难以近身」。`Es2Pacing.use_combat()` 等钉移植公式的套件仍是 0 / 200 / 0。
- **之后（同样的角色、同样的打法）：** 柳家拳角色祭坛 74%、狱卒 60%、树洞 60%、踏平 90%、潜入 95%、湖畔 62%（剑系拿旋芒 71%）；前两小时的普通仗：老松林山坡的土匪（150 经验）胜率 73% → 100%、掉气 60% → 21%，松林口的高个土匪（400 经验）86% → 100%、37% → 13%（剑系 98%、13% 和 98%、7%），拿剑的角色这几仗不变。
- **普通仗对照（试玩工具包修正，2026-11-19；`ORDINARY` 里加了李火狮、山烟寺僧人、金银花蛇，公园那个就是飞贼）：** 两个招架旋钮是双向的：玩家拿剑时，空手的对手也照自己的空手功夫招架，玩家的剑挡空手也不再翻倍。剑系对空手的对手因此难了一截（飞贼 1820 经验 80% → 33%，李火狮、金银花蛇 100% → 88–89%）；拳系对拿刀的对手容易了（守寨土匪 48% → 83%）。拿刀对拿刀两边一样。是否只留「帮空手的玩家」那一半，等 owner 定（STATUS 待决定）。

| 战斗（对手的手） | 经验 | 剑·今天 | 剑·ES2 | 拳·今天 | 拳·ES2 |
|---|---|---|---|---|---|
| 雪亭镇 客栈二楼 老鼠（空手的兽） | 50 | 100% / 3% | 100% / 1% | 100% / 1% | 100% / 1% |
| 同上 | 150 | 100% / 1% | 100% / 1% | 100% / 0% | 100% / 0% |
| 老松林 山坡 土匪（刀） | 150 | 97% / 17% | 97% / 17% | 100% / 18% | 90% / 41% |
| 同上 | 600 | 100% / 1% | 100% / 1% | 100% / 3% | 100% / 8% |
| 老松林 松林口 高个土匪（刀） | 400 | 98% / 8% | 98% / 8% | 100% / 17% | 91% / 34% |
| 同上 | 1000 | 100% / 1% | 100% / 1% | 100% / 3% | 100% / 7% |
| 绮云镇 公园 飞贼（空手） | 1000 | **3% / 99%** | **35% / 81%** | 3% / 100% | 3% / 100% |
| 同上 | 1820 | **33% / 83%** | **80% / 52%** | 40% / 85% | 40% / 85% |
| 老松岭 寨门 守寨土匪（刀） | 1820 | 85% / 45% | 85% / 45% | **83% / 64%** | **48% / 78%** |
| 同上 | 4127 | 100% / 10% | 100% / 10% | 100% / 12% | 100% / 22% |
| 雪亭镇 武馆 李火狮（拳） | 2495 | **88% / 30%** | **100% / 12%** | 88% / 44% | 88% / 44% |
| 同上 | 5477 | 100% / 7% | 100% / 1% | 100% / 10% | 100% / 10% |
| 山烟寺 山路 僧人 | 8443 | 100% / 6% | 100% / 2% | 100% / 7% | 100% / 7% |
| 同上 | 13712 | 100% / 0% | 100% / 0% | 100% / 1% | 100% / 1% |
| 老松岭 石顶 金银花蛇（空手的兽） | 21136 | **89% / 27%** | **100% / 13%** | 100% / 15% | 100% / 15% |
| 同上 | 30434 | 100% / 1% | 100% / 1% | 100% / 7% | 100% / 7% |
| 野羊山 山路 山贼 | 1000 / 1820 | 量不出 | 量不出 | 量不出 | 量不出 |

每格：胜率 / 平均掉气（输了算 100%）；剑、拳是 `tests/support/grown_character.gd` 的两种角色（封山剑法拿剑、柳家拳空手），每格 40 局（种子 7、11，各 20 局），`run_mainline_fight_sim.gd ordinary only=<战斗> build=… [rules=bare_parry_percent:0,armed_parry_percent:200]`，每场一个进程。老鼠和两种老松林土匪的剑·拳四格用的是同一个工具较早的 60 局一跑。野羊山山贼的每一局都拖满模拟的 4000 步、两种取值都量不出（别的会话的事，记在 PR）。
- **为什么只在玩家的仗里、伤害只给练过拳法的玩家：** 同一条规矩给所有人，侮天鬼（空手 150–190 级）每下多一百多点伤害，衙役（柳家拳 80 级）这类 NPC 每下也多一百上下，全游戏徒手的 NPC 和野兽都跟着变，量不过来；NPC 本来就有自己的数值（`es2_npc_values`）。招架两个方向都扯平，是因为侮天鬼这种空手的头目：只扯平玩家挥拳那一边时，剑系 95%、拳系 0%——剑挡空手翻倍、空手又挡不了剑，对剑、对拳是两场不同的仗。前两小时拿剑打老鼠、土匪，扯平前后胜率和掉气不变（老鼠 1% → 3%）。
- **测试：** `combat_bare_hands_test`（三个旋钮的读取、ES2 原值、招架和伤害的算法、没练拳法只少那份伤害、NPC 之间照 ES2、预判跟着走、第二句）；`boss_strength_*_fist_test` 四个钉拳系的主线必打的仗。

## 主线必打的仗（第一轮） (owner 2026-11-10「按这个调」：主线必打的仗按「只走主线的角色约六成能赢」，有剧情帮手在场约九成；能绕开的不动；暂定)

(已被「主线必打的仗」第二轮（owner 2026-11-12「按推荐调」）改写：剑、拳两种角色都量，模拟换了打法、到达经验从历练推，玄冥子和第五章护送算必打，数值重定。)

- **之前：** 两小时之后的对手是凭感觉写的。只走主线的角色（各章进章经验取只走主线那条路线：第三章 4695、第五章 8442、第六章 11625、终章 37275；`tests/support/grown_character.gd` 的剑系成长角色，终章拿旋芒）照游戏的真实打法对打（`tests/sim/mainline_fight_sim.gd`：真的协调器和调度器，玩家每回合 2 手、对手按各自的手数，整组一起上，保证在场的帮手照实），每档 40 局，结果见 PR 的前后对照表：后期的仗几乎打不过（踏平工地有七个帮手也 0%），前面的又白送（狱卒、树洞、终章湖畔）。
- **我们（只改对手的数据，都是原生的；武功等级、气不动，除了下面写的）：** 第三章的鬼卒经验 6000 → 5000；带钥匙的狱卒 4500 → 8500；守夜武官 10 万 → 2.5 万；工地的白衣武官 10 万 → 1.3 万、裴照 25 万 → 3.5 万、吕隼 10 万 → 1.3 万；商玦（四处）50 万 → 17 万；冰龙厅的黑冠道士 12 万 → 2.5 万；侮天鬼——穿宝衣没拔过 60 万 → 29.5 万，没宝衣、拔过各一项的两种 80 万 → 20 万，没宝衣又拔过 100 万 → 7.5 万（它气最多、武功最高，经验压得最低才排在最难；四种形态的气 2400 / 3000 / 3000 / 3800 照旧）。鬼卒在第三、五、八章和终章都是同一个定义，一个数没法三处都落在六成：第五章树洞的两只另成 `native.npc.hell_runner_tomb`（1.25 万经验），终章湖畔没人守时那三只另成 `native.npc.hell_runner_finale`（9 万经验，叉 88、招架和闪躲 78，气 850——旋芒一下一个，光加经验没用）；外观、立绘、台词、闲逛都沿用原来的鬼卒（`same_as`），第八章和终章别处的鬼卒仍是原来那个（跟着第三章一起降到 5000，那几仗都能绕开）。
- **之后（同样的角色、同样的打法，每档 40 局）：** 祭坛 64%、狱卒 56%、树洞 56%、踏平 92%、潜入 85%、湖畔 64%、商玦 69%（仍两回合定胜负）、带四个道士 69%、侮天鬼 77% / 72% / 72% / 67%（宝衣和没拔过仍让它好打）；顺手探索的那一档（第三章 8837 起）全部 95–100%。第九章揭发冯策并肩打庾子建是选择的仗、没调：只走主线（32234）约 36%。
- **没动：** 能绕开的仗（追宫主的玄冥子、第七章四个浪人、第八章拔剑之夜、第九章的武举和揭发——庾子建那一仗是冯策并肩的选择，按「主线人物的武功」照旧）；第一章山洞的黑衣道士（1820 经验 100%，前两小时的套件守着）；玩家的成长、`exp_power_divisor`、各区的 `recommended_exp`、移植来的公式。
- **为什么只是暂定：** 成长角色假设潜能（经验的一半）全花在武功上，实际玩家受精的回复限制只会更弱；模拟的打法是固定的（每手打第一个还站着的敌人、默认姿态、不用绝招和守势），会用绝招和克制的玩家更强。对手强弱几乎全由经验项决定，胜率在经验上很陡、一档 40 局也有约 ±8% 的噪声，成长节奏定了要重量。侮天鬼一仗要打二十回合上下、商玦两回合就分胜负：前者是玩家的气不长，后者是旋芒和商玦都一下见血，调对手的经验都治不了，等 owner 定。
- **测试：** `boss_strength_test`（第三到六章、第九章揭发）、`boss_strength_finale_test`（湖畔、冰龙厅）、`boss_strength_demon_test`（侮天鬼四形态，最好打的不比最难打的难）：固定种子、成长角色、每场 16 局、宽区间（没帮手的 35–90%、帮手在场的 70–100%）；`story_chapter6_test` 和 `story_finale_b_test` 不再给 100 万气、不再把敌人的气压到 1，改用成长角色真打（第六章 17432 经验、终章 15 万经验，空手柳家拳，剧情测试照旧是自动打法——自动打法要过 ES2 的勇气关又空手，比模拟弱得多：终章 8 万经验在「再封」那条路上输给商玦和四个道士）。模拟只让剧情里在场的人上（`away`）：冰龙厅的六条冰龙、甬道里没钥匙的两个狱卒先撤下地图——模拟的玩家先动手、一动手整间屋子一起上，冰龙曾在每档第一局跟着上，一局拖到一千五百多步（这一个套件六分钟）；阵容检查也数「别的人」，再有外人上场就报。

## 战斗演出 D (owner 2026-11-08 试玩包 B 后：「搭建擂台是直接在地图场景里面搭建的……我想要的是镜头缩进后，交战人物渐渐脱离出实际地图场景，被‘移出’实际地图场景，转换到一个专门的/以实际地图为背景的擂台场景，在此转换过程中擂台同时搭建」；「按你的推荐，在新会话做」= 半空擂台 + 地图虚化、对阵站位、按模式染色、约 0.8 秒的转场；计划 `build/plans/战斗演出_计划.md` 包 D)

(已被「战斗观感 A」取代，2026-12-03：不砌擂台、不升到半空、地图不虚化不染色；对阵站位、画面上的人挪位而 2D 身体不动这两条沿用。)

- **ES2：** 没有画面；这是演出，**规则、结算、2D 站位、碰撞、随机数、存档都不动**，经典模式一样。
- **我们（改了「战斗演出 B」的几条）：**
  - **擂台不再按地图切格**：标准尺寸，只看人数——顶层包住所有人的站位再各留两块砖，三层（不再有小房间两层），方向正对镜头（不再顺着地图的格子）；形状、边不齐、砌法、每排一声砖、各模式的砖色 / 旗 / 火盆 / 碎石 / 声音、切磋变死斗都照包 B。
  - **人和擂台一起升到半空**：镜头推近的同时，擂台一边砌一边从战场中间（你和对手中点）升到地图上方 3.4 格高（在屋里至少高过墙，`battle_stage.json` 的 `float_height`），人从原地一边升一边走到台上的站位，约 0.8 秒（`feel.opening_rise_ms`，跟着「战斗速度」、简短版减半、任意键一步到位）。站位（`formation`）：你在左，帮手排在你身后（更左），对手在右面对你，一列最多三人、人多排两三列，每列后排略往外错开，免得被前排挡住。台上有自己的一盏灯（切磋暖白、死斗橙红）。画面上的人移到台上，**2D 身体不动**（`WorldVoxelView.place_actor()`，只画）；后来加入的人（召唤的天将等）排到他那边的最后、从原地飞上台，台不够大就当场补宽（不再响一遍锣鼓；包 B 没做的「补宽一圈」）；中途离场还站在地图上的人（逃走、放走）落回原地；打死的人尸体留在台上，等台拆了才落到原地。
  - **地图退成背景**（`VoxelBackdrop`）：擂台的空间（台的底面往外 0.6 格、台脚以上）之外的整个画面虚化、压暗、轻微褪色、按模式染色——切磋淡暖、压暗 0.18；死斗暗红、压暗 0.45（`looks.*.backdrop`）；切磋变死斗时背景跟着擂台一起变。地图上其他人的名字、地上的东西的名字、出口的名字这时不显示；台上的人名、残影、格挡的弧光画在背景之上。界面的压暗层只留三成（`backdrop.shade`），背景已经暗了，台上的人不再被压暗。
  - **镜头**：按台上的人和台的前沿取景，整座擂台露在底板之上，看得出它悬在半空。
  - **收场**：反过来——人落回各自身体所在的地方、擂台一层层拆掉、背景复原、镜头回到原来的俯角和远近，一起约 0.5 秒。
- **为什么：** owner 要的是「从地图里移出到一座以地图为背景的擂台上」；不另开场景、不截图，体素人物直接挪到半空的台上，背景用一层按深度判断的虚化，规则和存档一概不碰，任何地图都通用。
- **不做：** 一边超过约十二人时最外一列会站到台外（台面最大 28 × 20 块）；台下的影子 / 地图「沉下去」的位移（虚化和镜头上移已经读出「升起」）；擂台之外的地图物件刚好伸进擂台空间时仍是清楚的（屋里墙矮于台脚不会发生）。
- **后来：** 一对一最近推到 0.35、取景带夹在两块面板之间，见「战斗演出 E」。
- **测试：** `battle_stage_test`（站位：一对一左右对面隔 gap、帮手在你身后、六个对手两列三排、后排外错、没有两人同位；一场真的战斗：擂台升到 3.4 以上、转向和镜头一致、每个人的站位都在顶层上、画面上的人在站位上而 2D 身体没动、你在画面左边对手在右、背景虚化压暗且擂台的空间留清楚、压暗层变浅、地图上别人的名字藏起；有人加入时排上台、台补宽；打完人落回身体、背景没了、压暗层复原、镜头还原；第四场按键一步到位：台已升起、背景已满）。

## Old Pine remainder B — killed_enemy 款

(化尸「连同一切」被「任务物品不被拿走」（owner 2026-11-19「都按推荐」）取代：不能丢的东西留在尸体原处。条目其余各款仍在 DECISIONS。)

- **killed_enemy is data** (`{say, dissolve_after_ms}`): 黑衣人 laughs and a second of world time
  later dissolves the newest corpse in his room with his 化尸粉 (present() finds the object moved
  in last). **Owner: as ES2**, also the player's own corpse with all it holds. The pending
  dissolve is not saved (a call_out). The death screen's native line on where the corpse lies
  becomes 你的尸体已经不在了。 once it is gone (**owner**; ES2 tells the dead nothing).

## Fresh water supply loop (S6B only) — J 款

(已被「拿不动就不收钱」取代，2026-11-12：牛皮酒袋和别的货一样，付钱后拿不动就不卖、不收钱。条目其余各款仍在 DECISIONS。)

- **J — wineskin-specific Vendor extension:** Explicitly extend S4B waiter A–D ONLY to this offer.
  Resolve/validate item/liquid/persistence facts and canonical price before affordability/payment;
  malformed static facts reject free. Preserve S3B0/1/2 and ordered payment. After payment allocate
  → full-weight registration → index → fresh liquid state → post-payment capacity transfer.
  No pre-payment final-weight preflight. Paid failure retains money and sequence/ID consumption;
  destroy only safe parentless product through authoritative ItemLifecycle, then liquid association,
  then derived index. No refund/drop/orphan Save/timer/fallback. Cleanup failure is authority failure.
  Truthful paid=true/delivered=false. Dumpling remains unchanged; no generic Vendor/Bank policy.

## Snow waiter / dumpling supply loop (S4B only) — A、B 末句、C 款

(已被「拿不动就不收钱」取代，2026-11-12：买不动的货不再收钱，先说明原因。条目其余各款仍在 DECISIONS。)

- **A — Vendor-specific Type B:** Resolve/quote, affordability, successful ordered payment,
  allocate/create goods, then attempt full-weight delivery. Ordinary capacity failure keeps all
  payment/depletion and consumed IDs/sequences. Immediately remove the provably parentless
  product through authoritative ItemLifecycle, remove associated food state only after removal,
  then update the derived index. No refund, ground drop, orphan persistence, timer or retry.
  Cleanup failure is an explicit authority failure; no fallback. This is separately approved
  for Vendor, not inherited from Workplace S2 or Bank S3B and not a general failed-transfer policy.
  Capacity admission still uses post-payment inventory, never an earlier final-weight preflight.
- **C — Type B truthful presentation:** Report paid=true/delivered=false when paid goods
  are not received. Suppress LPC Vendor's unconditional success text without changing money order.
  Preserve underlying affordability, payment, allocation, transfer and cleanup evidence.

## Currency exchange / payment core (S3B only) — C、D 款

(已被「拿不动就不收钱」取代，2026-11-12：换完拿不动的兑换先拒绝，原币目标币都不动；已有目标堆也查。条目其余各款仍在 DECISIONS。)

- **C — Bank-only Type B:** New target allocation and authored amount1 creation precede its
  one-unit-weight transfer attempt. On ordinary failed delivery, establish the converted target
  amount, debit source in source order, then immediately destroy the parentless target through
  ItemLifecycle. Forget index state only after authoritative removal. Keep consumed sequence;
  no refund/source restoration/drop/persistent orphan/timer/retry. Cleanup failure is an authority
  failure with no fallback. This is separately approved for Bank, not inherited from S2 or applicable
  to Vendor. Exact MudOS cleanup timing is deliberately not preserved.
- **D — Type A:** Existing target growth has no transfer/capacity admission. New targets move at
  amount1 before full growth and before source debit. No final/net/gross weight preflight or
  post-growth veto; over-cap results and strict-cap equality are retained.

## Snow Workplace undeliverable reward cleanup (S2 only)

(已被「拿不动就不收钱」取代，2026-11-12：工钱拿不动时先说明、不干活，不再扣了精神又销毁工钱。)

**Decision (owner-approved):** When the source work reward is created but cannot be moved to
Player because of capacity, Native preserves the already-applied sen30 then gin30 costs and
consumed SessionItemIdAllocator sequence, then immediately destroys the undelivered reward
through the existing ItemLifecycle authority. Its derived index snapshot is removed only after
authoritative destruction. Native does not refund the work cost, drop the reward, persist the
orphan or introduce a cleanup timer.

**Compatibility impact:** `d/snow/workplace.c` ignores `silver->move(me)` failure; source leaves
a transient ownerless object for later MudOS/driver cleanup (`feature/move.c`, `feature/clean_up.c`).
Immediate deterministic cleanup replaces only that infrastructure lifetime, not eligibility,
resource order, reward amount, inventory outcome or allocator consumption. Exact cleanup-timing
parity is not claimed. Cleanup failure is an authority error with no alternate destruction or
persistent-orphan fallback. This decision applies only to the audited Snow Workplace path; it is
not a general policy for future failed transfers.

## Hockshop valuation / payout / sell lifecycle (H2) — H、I 款

(已被「拿不动就不收钱」取代，2026-11-12：钱拿不动的卖断先拒绝；拿得动的整份付清。条目其余各款仍在 DECISIONS。)

- **H — Type A ordered partial capacity result:** Sold item remains held/equipped during
  admission. Ordinary capacity refusal continues after its required cleanup; retain earlier
  delivered money and destroy the sold item after normal attempts complete, even if both fail.
  No refund, rollback, ground drop, final-total/net-weight preflight or existing-stack bypass.
- **I — NEW Hockshop-specific Type B cleanup:** Immediately after each ordinary capacity
  refusal, destroy that parentless clone through authoritative ItemLifecycle, retaining consumed
  allocator sequence/ID, BEFORE attempting the next denomination. No orphan persistence, ID reuse,
  cleanup timer or compensation. This deliberately replaces later MudOS cleanup, NOT its exact
  timing, and is separately approved, NOT inherited from Work/Bank/Vendor. Cleanup failure returns
  AUTHORITY_FAILURE, retains reached effects and stops: no later denomination or sold-item
  destruction. This supersedes H1's suggested all-attempts-before-cleanup order.

## 条件看模式 (势力线第一批 封山 B)

(已被「取消经典模式」取代：游戏只有一种节奏，条件 `{"pace"}` 删掉；大黄石的推法和「点」字诀学了就有。)

- **我们：** 条件多一种 `{"pace": "modern"}`／`{"pace": "classic"}`，读存档里开局选的模式。用在大黄石的推法和「点」字诀上。
- **为什么：** 经典模式答应的是 ES2 的规则原样；给今天的玩家加的捷径和新招，要有一个写在数据里的地方把经典留在原样，而不是各写一个开关。

## 经典模式总开关 (前两小时 E, owner 批准 2026-10-26; Q6 现在做)

(已被「取消经典模式」取代，owner 2026-11-10：新游戏面板不再有「节奏」，`PacePresets` 和 `CharacterState.pace` 删掉；各开关和它们的 ES2 原值照留。)

- **ES2：** 没有难度或节奏的选择；本项目的每个节奏开关各自留着 ES2 原值作经典值，但没有一处能一起切（STATUS 的已知问题）。
- **我们：** 新游戏面板性别下面一行「节奏：现代（推荐）/ 经典」。经典 = 把 A2 的六个进度开关一起按回 ES2：`milestone_rewards` 关、
  `catch_up_max_percent` 0、`staged_potential_cap` 关、`player_exercise_gain` 1、`bounty_board` 关、`training_dummies` 关
  （`PacePresets`，和套件用的 `Es2Pacing.use_without_progression()` 同一套）；手感类（淡入淡出、气泡、战斗速度、连续修炼）不动。
  选择存进 `CharacterState.pace`（存档可选字段，旧存档读作现代，不升修订号）；会话建世界前先按它设好目录的 pacing（木人、悬赏榜
  从第一张图起就对），会话结束时还原。开局后不能改：设置页没有这一项，角色页「修为」里写明「节奏：经典（开局选定）」。
- **为什么：** 活侠传的教训——难度要在第一屏选；经典的玩家一开始就知道自己玩的是原来的数。中途切会让木人、榜、历练账本对不上。

## 首发只做桌面 (owner, 2026-10-24)

(已被「手机端暂停」取代：手机端从「发售后看评价再定」改为暂停，CI 不再跑 Android / iOS；只发桌面、不为手机帧率减配、PR #161 封存照旧。)

- **之前：** 桌面和手机一起做；PR #161 为手机的帧率给体素视图加了一套手机画质档（低分辨率渲染、少阴影、
  只点最近的灯、草丛减半），另有单遍遮挡物和同色合批。
- **owner 决定：** 第一版只发桌面端。手机版等发售后看评价再决定要不要移植。
- **所以：** 画面不为手机帧率减配，各区域的体素地图按桌面定丰富程度；不改画面的优化（合批、少画看不见的
  东西）照常可做。PR #161 不合并，转成草稿封存；分支 `phase/mobile-voxel-perf` 保留，移植手机时从那里
  接着做（先合入最新 main，再在手机上重新量帧率）。CI 照旧跑 Android 和 iOS 两个必需作业（AGENTS.md
  「Git and CI」），只当构建门槛，手机帧率不再是区域的验收条件。

## Snow: walls on the tile grid, collision on tiles (2026-10-01)

(已被「雪亭镇's maps drawn by the painter」和「Old Pine: one map per height level, collision on tiles」取代：3B6 手画的墙带和 SouthBlocker 随画家地图去掉，按瓦片碰撞见后者。)

Owner decisions for Package 3B6:
- **Snow collides through its tiles**, as Old Pine does since 3B5. The 24 px off-grid wall shapes
  are gone; every wall, town boundary and shop wall is redrawn as one 32 px band (two tiles, the
  Inn's thickness) on the 16 px grid, so a wall blocks exactly where it is drawn. Walkable widths
  move by up to 8 px. Doors, the closed Old Pine exit (`SouthBlocker`), the counters and the teacher
  stay nodes; doors and `SouthBlocker` fill their tile openings exactly.

## Terrain on TileMapLayer, collision unchanged (2026-09-30)

(已被「Old Pine: one map per height level, collision on tiles」和「固定俯视体素地图」取代：瓦片负责碰撞，2D 色块不再显示。)

Owner decisions for Package 3B4:
- **Tiles are visuals only.** Terrain is drawn with 16 px tiles from one placeholder TileSet
  ([TERRAIN_TILES](TERRAIN_TILES.md)). Collision stays in `StaticBody2D` shapes, so routes and
  spawns are unchanged. The old geometry is off-grid, so a painted edge may sit up to 8 px from
  its collision. Aligning collision to the grid (or moving it into a physics layer) waits for art.
  (Collision superseded by「Old Pine: one map per height level, collision on tiles」, 2026-09-30:
  static terrain collides through its tiles.)
- **Tiles name terrain kinds, not zones.** About 20 kinds (grass, path, water, wall…) replace the
  per-zone grey-box shades. Neighbouring Old Pine zones no longer differ in colour.

## Old Pine Lake — owner-revised engineering acceptance scope

(历史记录：老松林水潭阶段的工程验收范围；触屏设备验收现属以后的手机移植。)

Owner decision (2026-09-26), after [P2C acceptance](PHASE_OLDPINE_LAKE_SERPENT_PRODUCTION_P2C_ACCEPTANCE.md):
accept the recorded desktop fifth-target mouse input, manual complete-set Attack, five-alive
and mixed death/corpse cross-process Save/Continue, exact durable state/three-RNG equality,
non-resurrection on return, and complete `verify.py` PASS on
`ef8b7d601983c80d817bf28a93e554f2472a49a6` (543.86s).

**TOUCH DEVICE QUALIFICATION — PENDING — NON-BLOCKING FOR LAKE ENGINEERING INTEGRATION.**
This defers missing device evidence only; it is not touch PASS, all-platform acceptance,
or a blanket exemption for later milestones. Actual touch defects, if found, remain separately
reportable. The mobile port in [ROADMAP「Later — release readiness」](../production/ROADMAP.md#later--release-readiness)
retains Lake touch movement, horizontal scrolling, fifth-target selection, Flee, and applicable
safe-area, focus, Pause/Back/background/resume checks. Qualify the then-target devices before
claiming verified Lake touch support or external long-term testing/formal release of the related
mobile version. Later device qualification may be completed directly without reopening all Lake
work or creating a prerequisite development phase, test platform or plugin upgrade.

P2C's original PENDING conclusion and all P1/P2A/P2B reports retain their historical meaning.
M/W/R and product behavior are unchanged. This decision authorized one bounded
[Final Audit](PHASE_OLDPINE_LAKE_SERPENT_PRODUCTION_FINAL_AUDIT.md), not PR creation, merge,
or the next milestone. Engineering acceptance under this revised scope does not mean integrated main.

## Migration Tooling v1 P2 — owner-locked extraction boundary

(已被「Content importer and Snow's first NPCs」取代：Migration Tooling v1 已退役，只留词法器。)

**OWNER APPROVED / LOCKED D1–D9.** P1 analysis is OWNER APPROVED / CLOSED at
`0e5ff6a5cbc8d4091102e280c66868ba8763b4bb`. P2 is authorized on
`phase/migration-tooling-v1`, based on green main `cd07808cb76147d0b8c0dad9b82d078b49fefe64`.
The owner explicitly requested this tooling contract here; it is not a new gameplay substitution.
The [P1 analysis](MIGRATION_TOOLING_V1_P1_ANALYSIS.md) remains historical analysis, not rewritten approval.

- **D1 — Language/location:** Python 3.12 standard library only under `tools/migration/`.
  No Godot runtime or third-party parser dependency.
- **D2 — Objects:** Only `reference/es2/mudlib/d/**/*.c` reliably identified as direct
  `inherit ROOM` in code after excluding comments, strings and multiline text. BANK, HOCKSHOP,
  CLASS_GUILD, NPC, ITEM, weapons, armor, food, containers, daemons, commands, skills, vendors
  and masters are OUT_OF_SCOPE for fact extraction; discovery/dependency findings may retain them.
- **D3 — Facts:** Source identity/path, direct inherit declarations, literal short/name,
  literal long as TEXT_ONLY, ordered static exit entries, and explicit static outdoors/indoors/
  no_clean_up/no_fight values only. No runtime, reachability, door, population or callback semantics.
- **D4 — IR:** Independent Migration IR schema version 1, deterministic UTF-8 JSON.
  Ordered source declarations remain arrays. Player, item and Godot runtime schemas do not change.
- **D5 — Provenance:** Each fact retains source-relative path, raw-byte SHA-256, function/top-level
  scope, construct, raw source/expression, ordinal, zero-based byte start/end-exclusive,
  1-based line/column, classification, and normalization rule/version when applicable.
  Source hash and byte span are primary; CRLF is not normalized before indexing.
- **D6 — Unsupported:** Explicit findings, never execution or guesses. Beyond literals only
  narrow `__DIR__` plus literal-string exit normalization is approved. No arbitrary macro,
  variable, function, closure, RNG, arithmetic, inherited-default or driver evaluation.
- **D7 — Output:** Whole-corpus output is ephemeral under ignored `build/migration-tooling-v1/`.
  Only small hand-reviewed fixtures/goldens may be committed; never generated output in `game/`.
- **D8 — Tests:** Standard-library unittest; expected outputs independently hand-authored/reviewed,
  never generated by the extractor under test. Real ES2 samples remain read-only; copied snippets
  retain provenance. No whole-source copies or bulk generated goldens.
- **D9 — Failure:** Exit0 means complete scan without quarantined syntax/encoding errors;
  expected OUT_OF_SCOPE/semantic findings are allowed and never mean semantic PASS. Exit1 means
  completed scan with object-level syntax/encoding quarantine and safe diagnostic output.
  Exit2 means fatal argument/root/path/I/O/schema/internal/output failure. No silent skipping,
  truncation, source repair or incomplete output masquerading as a complete manifest.

All emitted records start UNREVIEWED. Extraction is not migration approval. Reference source is
read-only; no LPC execution/emulation, NPC/item support, Native generation, gameplay/save changes,
PR, merge or P3 is authorized. P2 implementation and local verification must stop for owner review.

## Snow First Progression P2B-ZE1 — zero-EXP combat defense boundary

(已被「MudOS random(n <= 0) is 0, everywhere」取代。)

(Superseded by「MudOS random(n <= 0) is 0, everywhere」, 2026-10-01: every non-positive `random()`
bound rolls 0 and draws nothing.)

**OWNER APPROVED — narrow Type B compatibility translation.** P2B analysis
`affbe5030a5a2f03c2bff2ab14195f9f86c5f53c` is approved/closed. This decision authorizes
only the existing combat defense-factor boundary on `phase/snow-first-progression-loop`.

Source: `reference/es2/mudlib/adm/daemons/combatd.c:362–366`:
`defense_factor = your["combat_exp"]`, then `while (random(defense_factor) > my["combat_exp"])`
reduces damage by integer damage/3 and halves the factor. Repository evidence does not prove
historical MudOS `random(0)` return/error behavior or RNG-state consumption.

Only when execution actually reaches this stage, **original defender EXP == 0 and attacker EXP >= 0**
means **zero experience-reduction iterations and zero RNG draws**. Continue normal requested damage,
damage mutation, wound, progression, status, busy, relationship/post-action and chain completion.
Do not move the gate before earlier source stages, roll back mutations, or promise later success.

Positive defender EXP retains every existing draw, strict comparison, integer reduction/halving
and ordering. Negative defender/attacker cases remain fail-closed, including attacker -1 with
defender 1 that performs the existing iteration before factor becomes0 and fails at its old stage.
No clamp0→1, fake draw, generator advance or new observation/API surface is required.

This specifically supersedes the older combat invalid-bound decision for this one condition only.
It is not Type A historical-driver evidence or a global `random(0)=0` rule. Generic Combat/World/NPC
RNG adapters and all other nonpositive-bound policies remain unchanged, including wound, force,
progression, riposte cps, perception, Vine and Learn. No EXP gift, initialization/enemy/skill tuning,
source edit, new RNG stream or Save schema change is authorized. Apply equally to Player/NPC
defenders and forward/QUICK/RIPOSTE ordinary attacks without ID-specific exceptions.

Implementation and P2 real-input acceptance rerun are authorized; a new semantic blocker must be
reported without another fix. Final Audit, PR, merge, P3 and Migration Tooling remain unauthorized.
See [historical analysis](PHASE_SNOW_FIRST_PROGRESSION_COMBAT_ZERO_EXP_BLOCKER.md).

## Snow First Progression P2 — owner-approved bounded teaching embodiment

(已被「Give, drop and put; shops and teachers on their NPCs」取代：柳淳风是完整的 NPC 师父，教学是数据；激发、战斗见「Offense/defense routes A」「Offense/defense routes B」。)

**Authority:** Owner approved/closed P1 `5780139b82fad932f6bc7786ea295c20602ae0a5`
and authorized P2 A–F on `phase/snow-first-progression-loop` only.

**Decision:** Embody school1 → school2 → schoolhall as three continuous Snow outdoor zones.
The red gate supports physical Open/Close from both sides, defaults closed on cold start/Continue,
and is transient. Its closed collision footprint remains save-invalid even while open; no relocation
on load. Side routes, guard, fist trainer, trainees and the inner school remain deferred.

Liu Chunfeng is a bounded teaching contact, not a combat/persistent NPC. Preserve his authored
identity, all eleven skill levels and source teaching facts; expose only basic unarmed Learn.
Use existing LearnService, F_MASTER, improvement and combat formulas. One request makes at most
one gameplay draw from the existing saved world-interaction stream at the source progress point;
presentation text consumes none. No gifted experience, balance changes or advanced skill UI.

The public first-apprenticeship chain retains effective cor/cps ≥20, failed pending intent,
Cancel/retry, and idempotent master acknowledgement. Pending is transient per Player. Cross-family,
reverse recruitment and betrayal interfaces remain deferred. Correct active Session/map/zone,
placement, proximity, active life, noncombat/nonbusy and input quarantine are approved Type B
contact gates, not claims about LPC busy restrictions.

First recruitment records the complete source family/master/generation14, distinct family title
and privileges, swordsman class, actual UTC entry seconds, and source display title through a
controlled recruitment seam. No skills or rewards are granted. Owner permits the smallest strict
versioned relationship extension within root2; item3 and SOURCE_ENTRY_V1 remain unchanged.
Historical absent fields remain absent; historical nonempty relationships without an entry time
retain UNKNOWN/NOT_RECORDED, never load time. Old valid root2 saves must remain readable.

**Compatibility impact:** Narrow physical/contact staging only; not full school or Liu NPC parity.
Type C: none. Natural combat evidence may be BLOCKED; no gameplay correction is authorized to
manufacture success. Sources: `d/snow/school1.c`, `school2.c`, `schoolhall.c`,
`daemon/class/swordsman/master.c`, `cmds/std/{apprentice,recruit,learn}.c`,
`feature/{apprentice,skill,attribute}.c`, relative to `reference/es2/mudlib/`.

## Snow north public spine and Core Hub finish line (S7B)

(历史记录：雪亭镇北街里程碑的分期范围；店铺和房间此后由 4B、4C、4E 和画家地图、「地图重构」做完。)

**OWNER APPROVED — S7B.** S7A is OWNER APPROVED / CLOSED at
`04c77650ea72d48cae1173a422a78c3c0188abd5`. Record these decisions separately before
production implementation. They approve the bounded S7A A–L recommendations, not a final
Snow audit/PR/merge. Source semantics remain Type A; the observable staged omissions and
physical embodiment below are **Type B milestone scope**, not authored source closures.

- **A — extent:** Extend the existing `snow.outdoor` resident continuously from mstreet2
  through distinct `snow.mstreet3`, `snow.mstreet4`, `snow.crossroad` zones. Preserve exact
  reciprocal north/south source adjacency; no new map, ordinary-walking portal or shortcut.
  Southwestern sroad2–5 and other optional branches remain deferred.
- **B — external boundaries:** Crossroad itself is required. Its north Goathill and east
  Green directions remain visible static closed content boundaries, with no destination
  definition, travel action, portal, guard, key or invented authored lock.
- **C — Hockshop:** Static east frontage only. No interior, NPC, appraisal, pawn/sell,
  payout/destruction, custody/ticket/retrieve or persistence. Source doors do not authorize
  generic door runtime. No failed-transfer cleanup decision is generalized to Hockshop.
- **D — Herbshop:** Static west frontage only. No interior, herbalist/woodcutter, medicine,
  inquiry, healing or poison cure. Frontage is not service parity.
- **E — Postoffice:** Static west frontage on mstreet4 only. No interior, officer, mailbox,
  mail fees, accounts, online/offline mail or fake local inbox.
- **F — School:** Later progression; mstreet1 east remains closed. No teachers, training,
  faction/apprenticeship or free weapon access.
- **G — Smithy:** Later commerce/weapon content; mstreet2 west remains closed. No hammer,
  repair or crafting.
- **H — ordinary interiors:** Exposed source services receive honest facades/signs and
  collision boundaries, not empty accessible interiors or unusable service buttons.
  These closures are staging, not claims that ES2 permanently closes the shops. mstreet4
  has no executable east exit: add no alley route, zone, interaction or future-region gate.
- **I — secret/storage:** herbshop1, secret_storage, weapon-storage puzzle and unrelated
  storerooms do not block this bounded milestone; no invented secret entrance.
- **J — healing:** Accept existing eligible S5B slow effective-resource recovery as the
  current healing finish line. Preserve cadence, food/water, condition freezes and lifecycle;
  no new recovery Timer, combat recovery, poison scheduling or medicine.
- **K — loot:** Excess-loot monetization remains an acknowledged high-value later commerce
  gap, not a Snow Core blocker. Do not add selling/value projections in S7B.
- **L — completion:** Source New Game, Work, Bank, dumpling, wineskin/water, eligible recovery,
  Old Pine link, north spine, honest deferred frontages/regions and old/new-position Save/
  Continue must work within existing authority. Keep root2/item3/SOURCE_ENTRY_V1; no new
  mutable street/door/NPC state or gameplay RNG use. All38 rooms are not required. A distinct
  Final Snow Audit is the next possible phase **only after S7B owner approval and separate
  authorization**; implementation completion does not close the milestone or authorize PR.

Sources: `reference/es2/mudlib/d/snow/mstreet2.c`, `mstreet3.c`, `mstreet4.c`, `crossroad.c`,
`hockshop.c`, `herbshop.c`, `postoffice.c`, `d/green/path6.c`, `d/goathill/mroad1.c`.
See [S7A analysis](PHASE_SNOW_TOWN_CORE_HUB_NORTH_STREET_CORE_SERVICES_REBASELINE.md).
No Type C redesign is approved; existing PlayerBodyFacts, item authority, prior service
failure policies and owner-local tooling remain unchanged.

## Legacy Native Save Preservation

(已被「Pre-Cutover Development Save Compatibility」取代。)

**Status: SUPERSEDED by Pre-Cutover Development Save Compatibility (NGE5A1).** The following
records the previously approved old-save A decision, not the current branch policy.

**Decision (NGE1 owner-approved A):** Legal native saves created before Snow cutover remain
Legacy Native Technical-Demo Saves and restore their actual stored values. New Game revisions do
not rewrite existing saves. This is a **save compatibility policy**.

Do not relocate the player to Snow, reset attributes/experience, remove the starter weapon, grant
cloth, replenish food/water, rerun birth, revive NPCs/rebuild tombstones, alter corpses, redraw RNG,
or change allocator continuation. Existing native schema1 itself identifies the technical profile;
never infer it from experience, inventory or timestamps. Its absent Player metadata is interpreted
as the existing Player/age20 facts without recalculating saved gameplay values. This approves no
schema2, world revision implementation, Snow geometry, shops or training work.

## Active Semi-Auto V1 SPAR establishment is unarmed-only

(已被「切磋: fight.c, accept_fight and armed spars」取代。)

(Superseded by「切磋: fight.c, accept_fight and armed spars」, 2026-10-01: armed spars as in ES2.)

**Decision:** CXR9 owner authorization restricts SPAR establishment to participants
without a wielded primary weapon. A weapon yields typed `SPAR_WEAPON_NOT_ALLOWED`
before Encounter activation/freezing. No automatic unwield, damage suppression,
HP clamp, revive, lethal conversion or corpse is introduced. Existing
`SPAR_MORTAL_WOUND` remains defense-in-depth for invalid/future states.

**Reason:** `cmds/std/fight.c` establishes reciprocal friendly intent, but
`adm/daemons/combatd.c::do_attack` allows wounds when either lethal intent OR a
weapon is present, before positive friendly damage removes the relationships.
`std/char.c` treats negative effective resources as mortal. That conflicts with
the native non-corpse SPAR contract.

**Compatibility impact:** Legacy armed friendly fights are deliberately unsupported
in V1; future armed/practice-weapon spar needs a separate policy. The newly exposed
unarmed zero-base-damage conflict is resolved by the separate owner authorization
below, not by inventing a positive damage floor.

## Unarmed zero base damage contributes zero without a random draw

(已被「MudOS random(n <= 0) is 0, everywhere」取代。)

(Superseded by「MudOS random(n <= 0) is 0, everywhere」, 2026-10-01: every non-positive `random()`
bound rolls 0 and draws nothing.)

**Decision:** Following the reproduced CXR9 unarmed-SPAR blocker, the owner
explicitly authorized only this exception: when the attacker has no primary
weapon and projected base damage equals zero, its base random term is zero and
consumes no RNG. Continue the unchanged source-ordered action/strength/armor
calculation. Negative base damage and armed zero base damage still fail at
`APPLY_DAMAGE_RANDOM_BOUND`; all other non-positive random-bound rules remain.

**Reason:** `adm/daemons/combatd.c::do_attack` calculates
`(damage + random(damage)) / 2` before adding strength. Human unarmed action and
`chard.c::setup_char` do not establish a positive base damage; the native empty-hand
projection is zero. Local `doc/efuns/random` does not establish historical driver
semantics for zero. Rejecting that ordinary unarmed path prevented the approved
unarmed-only SPAR from concluding.

**Compatibility impact:** This is an explicit narrow substitution, not a claim
that the old driver consumed no RNG for `random(0)`. It supersedes the earlier
non-positive-bound decision only at this empty-primary-hand base-damage stage.
It applies equally to unarmed LETHAL and SPAR; it does not grant damage, suppress
wounds, alter skills, clamp HP, or generally redefine the random adapter.
Sources: `reference/es2/mudlib/adm/daemons/combatd.c`, `adm/daemons/chard.c`,
`adm/daemons/race/human.c`, `doc/efuns/random`.

## Inactive resident Old Pine maps freeze outside the SceneTree

(已被「别的地图时间补算」取代。)

(Superseded by「别的地图时间补算」, 2026-10-23: a map the player left catches up to the present before
it is next used; every map stays resident and the session is `WorldSessionController`.)

**Decision:** Phase 9B3B1 retains instantiated Old Pine map Nodes for the lifetime of one
`OldPineWorldSession`, but only the active map is attached to the SceneTree. An inactive resident map is
detached without being freed and receives no physics, Area overlap, input, Camera, `_process()`,
`_physics_process()`, OpportunityTimer, combat, recovery, condition, or aggression progression.

**Reason:** The original MUD can continue processing objects outside the player's current room, but the
native prototype has no proven off-screen scheduling contract. Keeping a detached map instance preserves
NPC, corpse, loot, item, signal, and physical-view identity across a map round trip without prematurely
building persistence or a global heartbeat simulator.

**Compatibility impact:** Inactive Old Pine maps are frozen rather than globally simulated. They resume
from their retained runtime state when reattached; no elapsed off-screen combat, recovery, condition, or
NPC activity is synthesized. This is an in-memory session-lifetime rule, not save persistence.

## Non-positive authored world random bounds become ordered typed ambiguities

(已被「MudOS random(n <= 0) is 0, everywhere」取代。)

(Superseded by「MudOS random(n <= 0) is 0, everywhere」, 2026-10-01: every non-positive `random()`
bound rolls 0 and draws nothing.)

**S6B supersession:** The owner-approved SOURCE_ENTRY_V1 playable Vine exception above now selects
Waterfall for effective dodge<=0 with zero draws. The original policy/evidence below is historical
for that case and remains current for other revisions/interactions. Positive Vine behavior is unchanged.

**Decision:** When a future authored world interaction reaches an LPC `random(bound)` call with
`bound <= 0`, native code returns a typed legacy ambiguity/failure at that exact source position, consumes
no RNG draw, applies no clamp, and selects no invented branch. Phase 9B3B1 records this boundary but does
not yet implement or execute Vine randomness.

**Reason:** `d/oldpine/epath2.c` calls `random(query_skill("dodge"))`, while the locally available MudOS
documentation does not define zero or negative bounds. The existing Combat decision already uses ordered
typed failures for the same missing driver evidence; authored world interactions require an explicit scope
extension before the Vine path is implemented.

**Compatibility impact:** Positive authored bounds will retain their exact range and source ordering.
Non-positive states become diagnosable instead of crashing, clamping, or silently choosing waterfall or
passage. Presentation and mutations completed before the random position remain observable. Sources:
`reference/es2/mudlib/d/oldpine/epath2.c`, `reference/es2/mudlib/doc/efuns/random`.

## Old Pine Outdoor directly connects to the Pine Maze

(已被「老松林按原文方位排布」取代。)

(Superseded by「老松林按原文方位排布」, 2026-10-25: the native way in is epath3's plank road from the
East Bridge into pine1. `pine2 → keep1` and `cliffdown → cliff2` are open since「Old Pine remainder A:
the keep, the caves and cliff2」, 2026-10-04.)

**Decision:** Phase 9B1 adds one bidirectional, continuously walkable physical threshold between the existing Old Pine Outdoor prototype and the native Pine Entrance zone. It is an RPG geography consolidation, not a `PortalDefinition` and not a claim that the LPC rooms have a direct exit.

**Reason:** The LPC graph has no ordinary edge from the currently embodied Central/North Outdoor area to `pine1`. Its source route is `epath2` vine → `passage` or `waterfall` → River/Cliff → `cliffside` → `pine1`. Requiring that entire chain would block the low-dependency Pine content on conditional skill/RNG traversal, Cave/River authoring, and cross-scene state handoff. Native RPG geography may cluster legacy rooms into continuous maps while retaining their authored identities and meaningful boundaries.

**Compatibility impact:** Players can enter Pine Entrance directly from the current Outdoor map earlier than the LPC topology permits. The Pine-side `pine2 → keep1` and `cliffdown → cliff2` boundaries remain represented but closed, all eight Phase 9B1 legacy room IDs remain traceable, and no new LPC exit is recorded. Sources: `reference/es2/mudlib/d/oldpine/epath2.c`, `passage.c`, `waterfall.c`, `riverbank1.c`, `cliff1.c`, `cliffside.c`, `pine1.c`.

## Snow Martial Progression II — automated functional acceptance

(历史记录：一个已关闭阶段的验收方法，不描述任何现行规则。)

**Owner decision (2026-09-25):** P2 engineering closure uses deterministic automated
production-path verification. This supersedes the live-grind/full-process acceptance
method in D-SMP2-01/08 above, not the gameplay finish or source rules. Genuine prior
[production combat](PHASE_SNOW_MARTIAL_PROGRESSION_II_CHANGED_PATH_LIVE_ACCEPTANCE.md)
already observed EXP0→1; stochastic time-to-EXP6 is deferred to balance/pacing and
usability qualification. Test fixtures may construct exact prerequisite checkpoints
(EXP6/basic unarmed4); these are test-only and never naturally earned live evidence.
No gameplay formula, EXP probability/rule, EXP6 Learn threshold, or unarmed4/liuh5
finish changes. Public Save/Continue with fresh graph reconstruction closes the
functional persistence loop; later human play/Final Audit smoke remains separate.
See the [automated acceptance report](PHASE_SNOW_MARTIAL_PROGRESSION_II_AUTOMATED_ACCEPTANCE.md).

## Random Pine room exits become one fixed continuous maze

(已被「老松林的林径与藏起来的寨门」取代，2026-10-28：崖上的松林不再是迷宫，是一条林径；老松寨的路藏在灌木后，跟着刀痕才开。)

**Decision:** Phase 9B1 translates `pine1` through `pine7` and `cliffdown` into one fixed continuous spatial maze with repeated forks, occlusion, a traversable loop, a safe dead end, a reliable route to Pine Cliff Edge, and a reliable return route. There is no ROOM exit emulator, reset-time topology mutation, or navigation RNG.

**Reason:** The Pine rooms use random exit targets to create disorientation within a text-room runtime. `pine1`, `pine2`, and `pine4` through `pine7` rebuild those exits during reset, while `pine3` selects them during create; several fixed links provide an authored skeleton: `pine1 west → pine4`, `pine4 north → pine5`, `pine5 north → pine6`, `pine6 west → pine7`, `pine7 southwest → cliffdown`, plus `pine2 east → keep1`. Reproducing mutable exit tables would port the LPC runtime representation instead of its maze intent and would make physical collision/navigation unstable.

**Compatibility impact:** A given playthrough and scene reload use the same Pine geometry instead of source reset/load randomization. The native layout preserves getting-lost pressure through physical loops, similar branches, barriers, and dead ends while guaranteeing reachability and return. Pine navigation consumes no random source. Sources: `reference/es2/mudlib/d/oldpine/pine1.c`, `pine2.c`, `pine3.c`, `pine4.c`, `pine5.c`, `pine6.c`, `pine7.c`, `cliffdown.c`.

## 乔阴 A：The 北门's north stays shut, as ES2

(已被「老松岭南坡」取代，2026-12-10：路乙把老松岭下坡道和乔阴北门之间的路接上了，一张自己的图，从开局就通。)

**Owner, in the A session (three plan claims rested on dead LPC):**
- **The 北门's north stays shut, as ES2.** n_gate.c's north and oldpine/spath4.c's south are both
  commented out (the plan said one way); the 1995 map put 乔阴 south of the pines, the later
  南岸 took the way in.
