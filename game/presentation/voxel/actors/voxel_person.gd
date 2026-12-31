extends Node3D

## A person on the voxel map: about twenty-six flat-coloured boxes. What they wear and carry
## comes from their look (`configure()`; PersonLooks: a card per person, DECISIONS「人物外观」):
## colours of the coat, trousers, skin and hair, the hair's style, headwear, beard, what is round
## the waist, one thing carried, how tall and how broad. Without a key the figure is the town's
## everyday person (the colours and parts every figure had before the cards).

const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const TradeSample = preload("res://presentation/voxel/actors/voxel_trade_sample.gd")
const Costume = preload("res://presentation/voxel/actors/voxel_costume.gd")
const PlayerGear = preload("res://presentation/voxel/actors/voxel_player_gear.gd")
const OffHand := preload("res://presentation/voxel/actors/voxel_off_hand.gd")
const TeaService = preload("res://presentation/voxel/actors/voxel_tea_service.gd")
const Needlework = preload("res://presentation/voxel/actors/voxel_needlework.gd")
const TwigGathering = preload("res://presentation/voxel/actors/voxel_twig_gathering.gd")
const DoorPeek = preload("res://presentation/voxel/actors/voxel_door_peek.gd")
const States = preload("res://presentation/voxel/actors/voxel_states.gd")
const Lash = preload("res://presentation/voxel/actors/voxel_lash.gd")
## Leg, torso and head lengths and the body's width by `height` (child: a smaller head too).
const HEIGHTS: Dictionary = {
	"child": {"legs": 0.7, "torso": 0.72, "head": 0.9, "width": 0.82},
	"short": {"legs": 0.92, "torso": 0.93, "head": 1.0, "width": 1.0},
	"standard": {"legs": 1.0, "torso": 1.0, "head": 1.0, "width": 1.0},
	"tall": {"legs": 1.09, "torso": 1.06, "head": 1.0, "width": 1.0},
}
## The torso's width and depth by `build`.
const BUILDS: Dictionary = {
	"slim": {"width": 0.88, "depth": 0.92},
	"standard": {"width": 1.0, "depth": 1.0},
	"heavy": {"width": 1.2, "depth": 1.18},
}
const HAIR_STYLES: Array[String] = ["topknot", "ponytail", "double_bun", "long", "short", "bald"]
const HEADWEAR: Array[String] = ["none", "straw_hat", "cloth_cap", "headscarf", "crown", "official_cap", "helmet"]
const BEARDS: Array[String] = ["none", "moustache", "chin_three", "full", "long"]
const WAISTS: Array[String] = ["belt", "sash", "apron", "none"]
const PROPS: Array[String] = ["none", "sword_waist", "sword_back", "blade_back", "staff", "spear", "fan", "teapot", "basket_back", "umbrella", "gourd", "book", "needle", "lute", "hammer", "axe", "glaive", "whisk", "cleaver", "blade_waist", "blade_sword_waist", "bundle_back", "haw_pole", "hoe", "dipper", "flower_basket", "pick", "broom", "rod", "barrow"]
## The tool a gesture (NpcLifeBook.GESTURES, DECISIONS「街上的人会动」) puts in a hand that holds
## nothing by its look.
const GESTURE_TOOLS: Dictionary[String, String] = {
	"hoe": "hoe", "pick": "pick", "chop": "axe", "hammer": "hammer", "sweep": "broom", "fish": "rod",
}
## What the look carries in its hand (the rest hang at the waist or ride on the back, leaving the
## hand free for a gesture's tool).
const IN_HAND: Array[String] = ["staff", "spear", "fan", "teapot", "umbrella", "book", "needle", "hammer", "glaive", "whisk", "axe", "cleaver", "haw_pole", "hoe", "dipper", "flower_basket", "pick", "broom", "rod", "barrow"]
## Of those, what is too long or too heavy to fight with in the hand: put down for a fight (both
## hands are free), taken up again after it; a gesture's tool is put down too, whatever it is.
const PUT_DOWN: Array[String] = ["haw_pole", "hoe", "pick", "broom", "rod", "barrow"]
## Seconds one round of a gesture takes.
const GESTURE_SECONDS: Dictionary[String, float] = {
	"hoe": 1.9, "pick": 1.7, "chop": 1.4, "hammer": 1.0, "sweep": 1.6, "fish": 5.0, "drill": 1.3,
	"wipe": 1.8, "teach": 3.6, "count": 0.9,
}
## A pose's leg angle (forward, radians): on a low stool, cross-legged on the ground.
const POSE_LEGS: Dictionary[String, float] = {"sit": -1.2, "sit_ground": -1.5}
## Native (势力线第三批 山烟寺 A): one that lies still on its back, awake (the sick on a pallet): the whole
## figure laid down as one fallen senseless is, its limbs at rest, its eyes open.
const LIE: String = "lie"
## The step of the breath's rise (the torso goes up and down 0.012 at rest).
const BREATH_STEP: float = 0.004
## towel_neck: the waiter's cloth round the neck; bracers (护腕) round the wrists; leg_wraps (绑腿)
## round the shins; armor (甲): a plate on each shoulder and one on the chest; shield (圆盾, 铁盾会):
## strapped to the left forearm; lantern (灯笼, 巡夜禁军): hung from the left hand.
const EXTRAS: Array[String] = ["towel_neck", "bracers", "leg_wraps", "armor", "shield", "lantern"]

## One that falls has gone through its buckling knees by this share of the fall; one off a horse comes down this
## far to its side.
const BUCKLES_BY: float = 0.4
const OFF_THE_HORSE: float = 1.0
## How big a rider is beside one on foot.
const RIDER_SIZE: float = 0.92
## What a fighter's hand may hold, by the weapon's skill ("" bare-handed: nothing).
const ARMS: Array[String] = ["sword", "blade", "dagger", "axe", "hammer", "staff", "fork", "whip", "throwing"]
## What a look carries in its hand that is a weapon already: nothing more is drawn there.
const OWN_ARMS: Array[String] = ["staff", "spear", "glaive", "hammer", "axe", "cleaver", "whisk", "fan"]
## 战斗特效 (DECISIONS「战斗特效」): the stretch of a weapon a blow's light follows (strike_edge()).
## A drawn weapon's (ARMS), along it from the hand (the weapon lies along +z); nothing for what
## is thrown (it flies) or a bare hand.
const WEAPON_EDGE: Dictionary[String, Array] = {
	"sword": [0.14, 0.99], "blade": [0.12, 0.89], "dagger": [0.08, 0.41], "axe": [0.34, 0.6], "hammer": [0.36, 0.68],
	"staff": [0.3, 1.1], "fork": [0.5, 1.27], "whip": [0.25, 1.15],
}
## A look's own weapon (OWN_ARMS), from the grip in the arm's space: its near and far ends.
const OWN_EDGE: Dictionary[String, Array] = {
	"staff": [Vector3(0, 0.35, 0), Vector3(0, 1.2, 0)], "spear": [Vector3(0, 0.6, 0), Vector3(0, 1.38, 0)],
	"glaive": [Vector3(0, 0.75, 0.06), Vector3(0, 1.44, 0.06)], "hammer": [Vector3(0, -0.1, 0.04), Vector3(0, -0.37, 0.04)],
	"axe": [Vector3(0, -0.12, 0.08), Vector3(0, -0.4, 0.14)], "cleaver": [Vector3(0, -0.1, 0.09), Vector3(0, -0.32, 0.09)],
	"whisk": [Vector3(0, -0.02, 0.1), Vector3(0, -0.27, 0.1)], "fan": [Vector3(0, -0.06, 0.1), Vector3(0, 0.13, 0.1)],
}

## From the leading hand along the haft: where the other one can take it (else right beside it).
const SHAFTS: Dictionary[String, Vector2] = {
	"axe": Vector2(-0.11, 0.38), "hammer": Vector2(-0.11, 0.38), "staff": Vector2(-0.5, 1.0), "fork": Vector2(-0.5, 0.85), "whip": Vector2(-0.07, 0.0),
	"own staff": Vector2(-0.5, 1.0), "own spear": Vector2(-0.5, 0.9), "own glaive": Vector2(-0.5, 0.8), "own sledge": Vector2(-0.2, 0.8), "own hammer": Vector2(0.0, 0.14), "own axe": Vector2(0.0, 0.12),
}

const LONG: Dictionary[String, float] = {
	"staff": 1.2, "spear": 1.38, "glaive": 1.44, "hammer": 0.37, "axe": 0.4, "cleaver": 0.32, "whisk": 0.27, "fan": 0.13,
}

## The way each of those lies in the hand as it is carried: up along the arm, or hanging below it.
const OWN_UP: Array[String] = ["staff", "spear", "glaive", "fan"]

## 打斗动作 (DECISIONS「打斗动作」): elbows, knees and ankles. What is below a joint hangs from its own
## node, in the space of the whole limb (what is drawn there keeps its place on the limb). The
## limbs straighten at rest and bend for a run or a fight.
## Lengths by the figure's height: an arm to the hand's grip, its upper part; the foot under the ankle.
const ARM: float = 0.45
const UPPER_ARM: float = 0.21
const FOOT: float = 0.15
## The middle of the sole from the ankle; how far to each side of the point two palms are put; how far
## the head turns over the shoulders (radians).
const SOLE := Vector3(0, -0.15, 0.07)
const PALMS: float = 0.1
const NECK_TURN: float = 1.0
var elbows: Array[Node3D] = []
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
## The head and what is on it, over the neck (a joint like the others: the torso's space).
var neck: Node3D
## The pose the fight's show holds the figure in (null: none: its guard's own), the one shown last, and the point in the world its blade is brought to (INF: none), how surely (0..1).
var fight_pose: VoxelFightPose
var shown_pose: VoxelFightPose
var aim := Vector3.INF
var aim_share: float = 0.0
## What is brought to that point: &"blade" (it turns in the hand), &"hand", &"off" (the other hand),
## &"both" (the palms, side by side), &"foot" (the leading hand's side) or &"lash"; and, for a lash
## that winds round something there, which way that runs (ZERO: it does not).
var aim_with: StringName = &"blade"
var aim_round := Vector3.ZERO
## A blade: how far from the hand along it the point is (the hand gives way for that); below 0: anywhere.
var aim_far: float = -1.0
## Both hands put this much higher than the pose has them (units, times aim_share): it parries one much
## taller or smaller than itself.
var hands_up: float = 0.0
## Whether it is in an exchange now: its rocking and its breath are held, so that the two meet
## where they were worked out to.
var poised: bool = false
## A pose on its way to another (hold_pose()): from, to, how far, how long.
var _pose_from: VoxelFightPose
var _pose_to: VoxelFightPose
var _pose_at: float = 0.0
var _pose_seconds: float = 0.0
var _rock: float = 0.0
var _puff: float = 0.0
var _bent: bool = false

var walking: bool = false
## The player's faster gait. Measure a stride on the walking plane, before camera and
## terrain displacement; a step sounds each half cycle.
var running: bool = false
var run_speed_px: float = 0.0
var _run: float = 0.0
## 轻功. Each whole step starts with the toe brushing down (even right, odd left).
## Only the articulated body rises; its root stays on the same walking plane.
var gliding: bool = false:
	set(value):
		if value and not gliding:
			glide_steps = 0.0
			glide_lift = 0.0
		gliding = value
var glide_steps: float = 0.0
var glide_lift: float = 0.0
var _glide: float = 0.0
var glide_blend: float:
	get: return smoothstep(0.0, 1.0, _glide)
## Whether the person is in a fight (take_guard(), stand_down()): it stands on guard, its weapon
## in its hand.
var fighting: bool = false
## How far over it lies, fallen senseless (0 upright .. 1 flat on its back; the view moves it):
## the whole body turns back about its heels and its limbs go slack.
var limp: float = 0.0
## How high it sits on a horse (0: it is on foot; mount()).
var saddle: float = 0.0
var _seated: bool = false
var _lying: VoxelFightPose
## How far the body has rotted (0 none .. 1): every part gone toward a grey-green and darker
## (VoxelRemains). Before it enters the tree.
var rot: float = 0.0
## 状态挂在身上 (DECISIONS「战斗运功」): how worn the figure is (0 fresh .. 1 spent: 气 low, or
## drugged) — it stoops, its arms sink and it pants; how far it rocks from side to side (radians:
## drunk) and trembles (units: cold). The view sets them from the character's state.
var weary: float = 0.0
var sway: float = 0.0
var shiver: float = 0.0
var _weary: float = 0.0
## 练功演出 (DECISIONS「练功演出」): one that sits down where it stands to work its 气 — cross-legged
## on the ground, both hands in its lap, its breath slow and deep — eased down and up over
## SIT_SECONDS; and a gesture (GESTURE_SECONDS) it shows whatever its work and whoever it attends
## to (a master showing a pupil).
var sitting: bool = false
var showing: String = ""
var _sit: float = 0.0
var _meditating: bool = false
var _fold: float = 0.0
const SIT_SECONDS: float = 0.35
## Seated: the arms forward and in (the hands meet in the lap), the knees apart.
const SIT_ARMS: Vector2 = Vector2(-0.72, 0.34)
const SIT_KNEES: float = 0.42
## person_states.json `weary`: the stoop (radians), the arms' sinking (radians), the panting.
var _worn: Array[float] = [0.22, 0.35, 1.0]
## 过场动作 (DECISIONS「过场动作」): the pose a scene puts the figure in (STAGED; "" none) and how
## far into it (0 at ease .. 1); the view sets them from the map's staging (WorldMapStaging). Not
## while it fights, lies senseless or walks. `staged_shiver`: a scene's own trembling (units).
var staged: String = ""
var staged_amount: float = 0.0
var staged_shiver: float = 0.0
## A staged pose: the right arm forward (negative: forward and up) and outward, the left arm
## forward and outward, the body's lean forward, the legs' angle back (kneeling: they trail behind,
## the hips sunk onto them), how much of that the hips sink, how far the arms feel about (radians).
const STAGED: Dictionary[String, Array] = {
	# 躬身: both hands joined before the breast, the body bent.
	"bow": [-1.15, -0.4, -1.15, -0.4, 0.62, 0.0, 0.0, 0.0],
	# 跪下: on both knees, the hands on the thighs, the head a little bowed.
	"kneel": [-0.28, -0.08, -0.28, -0.08, 0.14, 1.28, 1.0, 0.0],
	# 摸索: both hands out before it, feeling about.
	"reach": [-1.3, 0.22, -1.3, 0.22, 0.16, 0.0, 0.0, 0.16],
	# 递 / 抛: the right hand flung out.
	"give": [-1.6, 0.12, 0.1, 0.0, 0.1, 0.0, 0.0, 0.0],
	# 接: the left hand up to take it.
	"catch": [0.1, 0.0, -1.5, 0.1, -0.06, 0.0, 0.0, 0.0],
	# 出拳 (练功 五): the right arm straight out, the other drawn back, the body gone after the blow.
	"punch": [-1.74, 0.0, 0.5, 0.06, 0.2, 0.0, 0.0, 0.0],
	# 踉跄: thrown forward, both arms flung out and feeling for a hold.
	"stumble": [-1.3, 0.5, -0.9, 0.55, 0.27, 0.0, 0.0, 0.3],
}
## The staged poses that are the whole body's while it is moved too (one off its balance does not
## walk: it is carried a step).
const STAGED_MOVED: Array[String] = ["stumble"]
## One lying on its back is raised this far (half its depth would be under the ground).
const LIE_LIFT: float = 0.2
## The body (torso, legs, a seat) under the figure's own node, which the view and the fight's
## show turn and move: lying down turns this.
var frame: Node3D
## The weapon drawn in its hand ("" none) and the node that holds it.
var armed: String = ""
var _weapon: Node3D
var _edge := Vector2.ZERO
## A whip's lash (in the weapon's node).
var _lash: Lash
## What its look carries as a weapon (OWN_ARMS), on its own node at the grip, and how far a fight's
## pose turns it in the hand (0 as it is carried .. 1).
var _carried: Node3D
var _drawn_out: float = 0.0
## What it puts down for a fight (PUT_DOWN, a gesture's tool), on its own node.
var _laid: Node3D
var _drawn_from: float = 0.0
## How long until the hand that threw something has the next one.
var _flown: float = 0.0
## How far into the guard it is (0 at ease .. 1 on guard) and how long the change takes.
var _guard: float = 0.0
var _guard_seconds: float = 0.0
## The arm that holds the weapon (0 the figure's right).
var _lead: int = 0
## What the hands do while the person stands at work ("" none; NpcLifeBook.GESTURES) and how it
## stays put ("stand", "sit", "sit_ground", "lie"); set before it is added (activity()).
var gesture: String = ""
var pose: String = "stand"
## Whether the gesture plays now: the view clears it while the person attends to the player.
var working: bool = true
## Whether the person is up and about (the view clears it while it fights or lies senseless): only
## then does it sit or work.
var at_ease: bool = true
## The gesture's tool in a free hand ("" none).
var _tool: String = ""
## How far the pose lowers the body.
var _sink: float = 0.0
var _seat: Node3D
var pace: float = 0.0
var clock: float = 0.0
var torso: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var eyes: Node3D
var hat: bool = false
## No head (the 无头黑影 of 逆灵宫 C: 侮天鬼 looking for his, doc/help/history:56–58): the
## neck ends in a cut, nothing above it, no eyes.
var headless: bool = false
var coat: String = "397c87"
## A statue (神像, a figure that never moves): every part in shades of this stone or gilt.
var stone: String = ""
## The look's other keys (configure()); coat, hat and headless have their own fields.
var look: Dictionary = {}
## What was drawn beyond the plain body, by name ("apron", "beard:full", "prop:teapot" …): the
## suites read it.
var drawn: PackedStringArray = []

var costume: Costume
var _gear: PlayerGear
var _off_hand: OffHand
var peek: DoorPeek
var _idle_offset: float = 0.0
var _sample: TradeSample
var _towel: Node3D
var _tea: TeaService
var _needlework: Needlework
var _dipper: Dipper
var _broom: TwigBroom
var _burden: float = 0.0
var _ledger: Node3D
var _page: Node3D
var _lap_sword: Node3D
var _plume: Node3D
var _attention := 0.0
var _palms := false
var _shade_eyes := false
var _incline := 0.0
var _basket: Node3D
var _sprig: Node3D
var _twigs: TwigGathering
var _hand_lamp: Node3D
var _cutting: Node3D
var _incense: Node3D
var _kerchief: Node3D

const HotIron = preload("res://presentation/voxel/props/voxel_hot_iron.gd")
var irons: Array[HotIron] = []
var _sledge: Node3D
var _downswing := false
var _welcome: float = 0.0
var _s: Shapes
var _legs_k: float = 1.0
var _torso_k: float = 1.0
var _head_k: float = 1.0
var _wide: float = 1.0
var _deep: float = 1.0


## Takes a look (PersonLooks.resolve()): its colours and parts. Before the figure enters the tree.
func configure(data: Dictionary) -> void:
	look = data
	_palms = data.get("palms",false)
	_shade_eyes = data.get("shade_eyes",false)
	if data.has("peek_door"):
		peek = DoorPeek.new(StringName(data["peek_door"]))
	coat = String(data.get("coat", coat))
	hat = bool(data.get("hat", false))
	headless = bool(data.get("headless", false))


## The person's work and pose (NpcLifeBook's entry), before it is added: a gesture's tool goes in
## a hand the look leaves empty.
func activity(work: String, how: String) -> void:
	# A digger back in the stocks has put the pick down.
	gesture = "" if work == "pick" and look.has("cangue") else work
	pose = how if POSE_LEGS.has(how) or how == LIE else "stand"
	if GESTURE_TOOLS.has(gesture) and not IN_HAND.has(_word("prop", "none")):
		_tool = GESTURE_TOOLS[gesture]


func _ready() -> void:
	clock = float(get_index()) * 1.73
	var worn: Dictionary = States.data().get("weary", {})
	_worn = [float(worn.get("lean", 0.22)), float(worn.get("arms", 0.35)), float(worn.get("pant", 1.0))]
	var tall: Dictionary = HEIGHTS.get(_word("height", "standard"), HEIGHTS["standard"])
	var broad: Dictionary = BUILDS.get(_word("build", "standard"), BUILDS["standard"])
	_legs_k = float(tall["legs"])
	_torso_k = float(tall["torso"])
	_head_k = float(tall["head"])
	_wide = float(broad["width"]) * float(tall["width"])
	_deep = float(broad["depth"]) * float(tall["width"])
	frame = Node3D.new()
	frame.name = "Frame"
	add_child(frame)
	torso = Node3D.new()
	frame.add_child(torso)
	neck = Node3D.new()
	torso.add_child(neck)
	eyes = Node3D.new()
	neck.add_child(eyes)
	eyes.position = _at(Vector3(0, 1.45, 0.235))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side*(0.36 + 0.275*(_wide - 1.0)), _y(1.12), 0)
		torso.add_child(arm)
		arms.append(arm)
		var fore := Node3D.new()
		arm.add_child(fore)
		elbows.append(fore)
		var leg := Node3D.new()
		leg.position = Vector3(side*0.17*maxf(_wide, 0.9), 0.57*_legs_k, 0)
		frame.add_child(leg)
		legs.append(leg)
		var knee := Node3D.new()
		leg.add_child(knee)
		knees.append(knee)
		var ankle := Node3D.new()
		knee.add_child(ankle)
		ankles.append(ankle)
	_draw_figure()


## Only the player's clothes change in place. Keep the same bones and their transforms:
## a condition follows the neck, a blow follows the hand, and a walk keeps its stride.
func dress_player(items: Dictionary[StringName, StringName]) -> void:
	if _gear == null:
		_gear = PlayerGear.new(look)
	elif _gear.items == items:
		return
	var changed_weapon: bool = _gear.items.get(PlayerOutfit.PRIMARY) != items.get(PlayerOutfit.PRIMARY)
	var drawn_primary := _gear.skill == armed
	configure(_gear.dress(items))
	if frame == null:
		return
	var detail := costume != null and costume.visible
	if costume != null:
		costume.free()
		costume = null
	var bones: Array = [torso, neck, eyes] + arms + elbows + legs + knees + ankles
	for bone: Node3D in bones:
		for child: Node in bone.get_children():
			if child is MultiMeshInstance3D:
				child.free()
	drawn.clear()
	_draw_figure()
	if changed_weapon:
		if drawn_primary and _gear.skill != armed:
			_arm(_gear.skill if fighting and ARMS.has(_gear.skill) else "")
		elif _weapon != null:
			for child: Node in _weapon.get_children():
				if child is MultiMeshInstance3D or child.name == &"Item":
					child.free()
			_draw_weapon(armed)
	_show_equipment()
	set_detail(detail)


func _draw_figure() -> void:
	_s = Shapes.new()
	var skin: String = _hex("skin", "d7a36c")
	var pants: String = _hex("pants", "344047")
	var waist: String = _word("waist", "belt")
	_box(torso, Vector3(0, 0.91, 0), Vector3(0.55, 0.58, 0.34), coat)
	_box(torso, Vector3(0, 0.6, 0), Vector3(0.62, 0.22, 0.41), coat)
	if waist == "belt":
		_box(torso, Vector3(0, 0.76, 0.015), Vector3(0.57, 0.12, 0.37), _hex("accent", "a34f3c"))
		if look.get("pouch", true) != false:
			_box(torso, Vector3(0.17, 0.6, 0.23), Vector3(0.1, 0.34, 0.07), _hex("pouch_color", "bc6943"))
	elif waist == "sash":
		_box(torso, Vector3(0, 0.75, 0.015), Vector3(0.58, 0.17, 0.38), _hex("accent", "a34f3c"))
		_box(torso, Vector3(-0.15, 0.58, 0.2), Vector3(0.09, 0.26, 0.04), _hex("accent", "a34f3c"))
		drawn.append("sash")
	elif waist == "apron":
		_apron()
	# `collar` false: none (its colour is `collar_color`).
	if look.get("collar", true) != false:
		_box(torso, Vector3(0, 1.14, 0.15), Vector3(0.23, 0.16, 0.08), _hex("collar_color", "e9cfa0"))
		_box(torso, Vector3(-0.08, 1.04, 0.19), Vector3(0.11, 0.12, 0.06), _hex("collar_shade", "d5c49d"))
	if headless:
		_box(torso, Vector3(0, 1.22, 0), Vector3(0.24, 0.1, 0.22), "3a1a2a")
	else:
		_head(skin)
	for x: float in [-0.09, 0.09]:
		if not headless:
			_s.box(eyes, Vector3(x, 0, 0)*_head_k, Vector3(0.055, 0.06, 0.035)*_head_k, _tone("242d30"))
	var extras: Array = look.get("extras", [])
	for index: int in 2:
		var side: float = -1.0 if index == 0 else 1.0
		var arm: Node3D = arms[index]
		var reach: float = _torso_k
		var fore: Node3D = elbows[index]
		# The sleeve in two that lap at the elbow, the hand under the lower one.
		_s.box(arm, Vector3(0, -0.105*reach, 0), Vector3(0.2, 0.27*reach, 0.29*_deep), _tone(coat))
		_s.box(fore, Vector3(0, -0.245*reach, 0), Vector3(0.2, 0.13*reach, 0.29*_deep), _tone(coat))
		_s.box(fore, Vector3(0, -0.37*reach, 0.02), Vector3(0.17, 0.16, 0.19), _tone(skin))
		if extras.has("armor"):
			# A plate over the shoulder, wider than the sleeve.
			_s.box(arm, Vector3(side*0.02, -0.03*reach, 0), Vector3(0.26, 0.14*reach, 0.33*_deep + 0.04), _tone(_hex("armor_color", "6a6458")))
		if extras.has("bracers"):
			# Over the sleeve's end, just above the hand.
			_s.box(fore, Vector3(0, -0.25*reach, 0.005), Vector3(0.22, 0.12*reach, 0.3*_deep + 0.02), _tone(_hex("bracer_color", "4a3628")))
		if extras.has("shield") and side > 0.0 and _gear == null:
			# A round shield on the left forearm, held before the body with its face forward and a
			# little out: two crossed plates for the round edge, a metal boss in the middle.
			var face: String = _hex("shield_color", "7a6a58")
			var turn := Vector3(0, 0.35, 0)
			var centre := Vector3(0.05, -0.27*reach, 0.2)
			_held_tilted(fore, centre, Vector3(0.44, 0.32, 0.05), face, turn)
			_held_tilted(fore, centre, Vector3(0.32, 0.44, 0.05), face, turn)
			_held_tilted(fore, centre + Vector3(sin(0.35), 0, cos(0.35))*0.035, Vector3(0.1, 0.1, 0.04), _hex("metal", "b9a26a"), turn)
		if extras.has("lantern") and side > 0.0:
			# A paper lantern hung from the left hand on a short cord, a little forward of the hip:
			# the body, a dark cap above and below.
			var paper: String = _hex("lantern_color", "c8402a")
			var cap: String = Color(paper).darkened(0.55).to_html(false)
			var hang := Vector3(0, -0.62*reach, 0.08)
			var glow := _hex("lantern_glow", "")
			if not glow.is_empty() and stone.is_empty() and rot == 0.0:
				_hang_lamp(fore, hang, paper, cap, glow)
			else:
				_held(fore, Vector3(0, -0.47*reach, 0.05), Vector3(0.03, 0.12*reach, 0.03), cap)
				_held(fore, hang, Vector3(0.2, 0.24, 0.2), paper)
				_held(fore, hang + Vector3(0, 0.135, 0), Vector3(0.14, 0.03, 0.14), cap)
				_held(fore, hang - Vector3(0, 0.135, 0), Vector3(0.14, 0.03, 0.14), cap)
		var leg: Node3D = legs[index]
		var hip: float = 0.57*_legs_k
		var knee: Node3D = knees[index]
		var ankle: Node3D = ankles[index]
		# The shoe stays on the ground; the leg reaches from its top to the hip, in two that lap at
		# the knee (the shin a hair thinner: its back would lie in one plane with the shoe's).
		var bend: float = _shank()
		_s.box(leg, Vector3(0, -(bend + 0.03)/2.0, 0), Vector3(0.2, bend + 0.03, 0.23), _tone(pants))
		_s.box(knee, Vector3(0, (0.17 - hip - bend + 0.03)/2.0, 0), Vector3(0.2, hip - 0.17 - bend + 0.03, 0.228), _tone(pants))
		_s.box(ankle, Vector3(0, 0.14 - hip, 0.06), Vector3(0.23, 0.16, 0.35), _tone(_shoes(pants)))
		if extras.has("leg_wraps"):
			# Round the shin from the shoe's top to below the knee.
			_s.box(knee, Vector3(0, 0.17 - hip + 0.11*_legs_k, 0), Vector3(0.22, 0.22*_legs_k, 0.25), _tone(_hex("wrap_color", "5e4a38")))
	if extras.has("armor"):
		# Over the chest, below the collar; a darker band along its foot.
		var plate: String = _hex("armor_color", "6a6458")
		_box(torso, Vector3(0, 0.94, 0.185), Vector3(0.46, 0.3, 0.04), plate)
		_box(torso, Vector3(0, 0.8, 0.19), Vector3(0.48, 0.04, 0.04), Color(plate).darkened(0.25).to_html(false))
		if look.has("sentry") and not headless and _word("headwear","")=="helmet":
			_lamellar(plate,_hex("sentry","dcad56"))
	if _gear != null:
		_gear.draw(_s, torso, neck, elbows[0], ankles)
		if _off_hand != null:
			_off_hand.clear()
			_off_hand = null
		if _gear.secondary != null or not _gear.shield_look().is_empty():
			_off_hand = OffHand.new(_gear, elbows[1], _grip(), WEAPON_EDGE.get(_gear.second_skill, [0.0, 0.0]), _s)
	_prop()
	if look.get("sample", "") in TradeSample.KINDS and _word("prop","none") in ["none", "sword_waist"] and _tool.is_empty() and stone.is_empty():
		_sample = TradeSample.new(_s, arms[0], _torso_k, look["sample"])
	_pose()
	if look.has("cangue"):
		_cangue(_hex("cangue", "936038"))
	if extras.has("towel_neck"):
		_box(torso, Vector3(0.12, 1.14, 0.12), Vector3(0.12, 0.08, 0.3), _hex("towel", "ece6d6"))
		_box(torso, Vector3(0.14, 0.98, 0.21), Vector3(0.1, 0.26, 0.05), _hex("towel", "ece6d6"))
		if gesture == "wipe" and _word("prop","") == "teapot":
			_towel = Node3D.new()
			_towel.name = "HandTowel"
			arms[1].add_child(_towel)
			_towel.position = Vector3(0,-0.44*_torso_k,0.053)
			_held(_towel,Vector3.ZERO,Vector3(0.23,0.075,0.23),_hex("towel","ece6d6"))
			_held(_towel,Vector3(0.06,0,0.125),Vector3(0.12,0.052,0.084),"99afab")
			_towel.visible = false
	for extra: String in EXTRAS:
		if extras.has(extra):
			drawn.append(extra)
	# A limb's plain colours are one batch (DECISIONS「搭建开销」): a figure was some twenty
	# draws, a street of forty people a thousand.
	_s.pool_plain_colours()
	_s.flush()


## A short paper shade with dark bamboo ribs. This pool follows the hand,
## independent of the sight test and the ground markings of a watch.
func _hang_lamp(arm: Node3D, hang: Vector3, paper: String, cap: String, glow: String) -> void:
	_hand_lamp = Node3D.new()
	_hand_lamp.name = "HandLamp"
	arm.add_child(_hand_lamp)
	_hand_lamp.position = hang + Vector3.UP * 0.126
	_hand_lamp.set_meta("light_fixture", true)
	_held(_hand_lamp, Vector3(0, 0.044, 0), Vector3(0.027, 0.105, 0.027), cap)
	_held(_hand_lamp, Vector3(0, -0.126, 0), Vector3(0.235, 0.25, 0.235), paper + ":glow")
	for y: float in [0.013, -0.265]:
		_held(_hand_lamp, Vector3(0, y, 0), Vector3(0.249, 0.036, 0.249), cap)
	for x: float in [-0.113, 0.113]:
		for z: float in [-0.113, 0.113]:
			_held(_hand_lamp, Vector3(x, -0.126, z), Vector3(0.027, 0.25, 0.027), cap)
	_held(_hand_lamp, Vector3(0, -0.345, 0), Vector3(0.052, 0.134, 0.052), "ba3927")
	var light := OmniLight3D.new()
	light.position = Vector3(0, -0.1, 0.07)
	light.light_color = Color(glow)
	light.omni_range = 2.0
	light.light_energy = 1.65
	light.shadow_enabled = false
	_hand_lamp.add_child(light)


## Optional fine work in a dressed area. Keep the same body, pose, picking and effects
## on both sides of its boundary. A return visit only turns the extra batch back on.
func set_detail(enabled: bool) -> void:
	if enabled == (costume != null and costume.visible) or headless or not stone.is_empty() or rot > 0.0:
		return
	if costume == null:
		costume = Costume.new()
		torso.add_child(costume)
		costume.position.y = _y(1.2)
		costume.dress(look, coat, Vector3(_wide, _torso_k, _deep), _head_k, _gear != null)
		if _fold > 0.0:
			costume.crown.basis = neck.basis
	costume.visible = enabled
	# Real people are each the first child of their holder. Stagger even their blinks.
	_idle_offset = fposmod(get_parent().get_index()*1.73 + float(coat.hash()%211)*0.031, 7.2) if enabled else 0.0


## The head and what is on it: hair, beard, headwear.
func _head(skin: String) -> void:
	var hair: String = _hex("hair", "30323b")
	_box(neck, Vector3(0, 1.42, 0.035), Vector3(0.43, 0.43, 0.38), skin, true)
	_box(neck, Vector3(0, 1.37, 0.25), Vector3(0.08, 0.08, 0.09), "e5b77d" if not look.has("skin") else Color(skin).lightened(0.1).to_html(false), true)
	var style: String = _word("hair_style", "topknot")
	var headwear: String = _word("headwear", "straw_hat" if hat else "none")
	if style != "bald":
		_box(neck, Vector3(0, 1.59, -0.035), Vector3(0.48, 0.18, 0.43), hair, true)
		_box(neck, Vector3(0, 1.4, -0.19), Vector3(0.45, 0.37, 0.1), hair, true)
		_box(neck, Vector3(-0.17, 1.46, 0.17), Vector3(0.1, 0.2, 0.07), hair, true)
		_box(neck, Vector3(0.12, 1.53, 0.21), Vector3(0.14, 0.12, 0.05), hair, true)
	else:
		_box(neck, Vector3(0, 1.6, 0.0), Vector3(0.44, 0.06, 0.36), Color(skin).darkened(0.04).to_html(false), true)
	var covered: bool = headwear in ["cloth_cap", "official_cap", "straw_hat", "helmet"]
	match style:
		"topknot":
			if not covered:
				_box(neck, Vector3(0, 1.75, -0.08), Vector3(0.2, 0.19, 0.2), hair, true)
				_box(neck, Vector3(0, 1.67, -0.08), Vector3(0.22, 0.06, 0.22), _hex("hair_tie", _hex("accent", "b5573f")), true)
		"ponytail":
			# Tied high at the back of the crown, the tail down the back of the head.
			if not covered:
				_box(neck, Vector3(0, 1.7, -0.17), Vector3(0.16, 0.14, 0.16), hair, true)
				_box(neck, Vector3(0, 1.62, -0.2), Vector3(0.18, 0.05, 0.18), _hex("hair_tie", _hex("accent", "b5573f")), true)
				drawn.append("ponytail_tie")
			_box(neck, Vector3(0, 1.38, -0.27), Vector3(0.13, 0.46, 0.08), hair, true)
			drawn.append("ponytail")
		"double_bun":
			for x: float in [-0.17, 0.17]:
				_box(neck, Vector3(x, 1.72, -0.04), Vector3(0.17, 0.17, 0.17), hair, true)
				_box(neck, Vector3(x, 1.66, -0.04), Vector3(0.19, 0.05, 0.19), _hex("hair_tie", _hex("accent", "b5573f")), true)
			drawn.append("double_bun")
		"long":
			_box(neck, Vector3(0, 1.12, -0.21), Vector3(0.42, 0.5, 0.08), hair, true)
			drawn.append("long_hair")
		"short":
			drawn.append("short_hair")
	var beard: String = _word("beard", "none")
	if beard != "none":
		drawn.append("beard:" + beard)
	match beard:
		"moustache":
			_box(neck, Vector3(0, 1.315, 0.235), Vector3(0.2, 0.04, 0.04), hair, true)
		"chin_three":
			_box(neck, Vector3(0, 1.2, 0.21), Vector3(0.08, 0.16, 0.06), hair, true)
			for x: float in [-0.13, 0.13]:
				_box(neck, Vector3(x, 1.24, 0.2), Vector3(0.05, 0.12, 0.05), hair, true)
		"full":
			_box(neck, Vector3(0, 1.26, 0.2), Vector3(0.43, 0.14, 0.06), hair, true)
			for x: float in [-0.2, 0.2]:
				_box(neck, Vector3(x, 1.34, 0.12), Vector3(0.05, 0.16, 0.14), hair, true)
		"long":
			_box(neck, Vector3(0, 1.16, 0.22), Vector3(0.18, 0.26, 0.06), hair, true)
			_box(neck, Vector3(0, 1.315, 0.235), Vector3(0.22, 0.04, 0.04), hair, true)
	if headwear != "none":
		drawn.append("headwear:" + headwear)
	match headwear:
		"straw_hat":
			var straw: String = _hex("headwear_color", "")
			for layer: int in 4:
				var shade: String = ["ad8147", "b28d50", "bc985d", "caa76b"][layer] if straw.is_empty() else Color(straw).lightened(layer*0.06).to_html(false)
				_box(neck, Vector3(0, 1.7 + layer*0.08, 0), Vector3(1.0 - layer*0.2, 0.08, 0.9 - layer*0.18), shade, true)
		"cloth_cap":
			var cap: String = _hex("headwear_color", "2c2c30")
			_box(neck, Vector3(0, 1.69, -0.02), Vector3(0.5, 0.16, 0.45), cap, true)
			_box(neck, Vector3(0, 1.62, 0.19), Vector3(0.5, 0.06, 0.06), Color(cap).darkened(0.25).to_html(false), true)
		"headscarf":
			var cloth: String = _hex("headwear_color", _hex("accent", "6a5a8a"))
			_box(neck, Vector3(0, 1.6, -0.01), Vector3(0.5, 0.1, 0.45), cloth, true)
			_box(neck, Vector3(0, 1.66, -0.24), Vector3(0.14, 0.12, 0.08), cloth, true)
			_box(neck, Vector3(0.05, 1.5, -0.27), Vector3(0.06, 0.18, 0.04), cloth, true)
		"crown":
			_box(neck, Vector3(0, 1.75, -0.08), Vector3(0.2, 0.19, 0.2), hair, true)
			_box(neck, Vector3(0, 1.8, -0.08), Vector3(0.16, 0.12, 0.24), _hex("headwear_color", "7fb39a"), true)
			_box(neck, Vector3(0, 1.79, -0.08), Vector3(0.3, 0.03, 0.03), "d8c48a", true)
		"official_cap":
			var black: String = _hex("headwear_color", "1e1e24")
			_box(neck, Vector3(0, 1.71, -0.03), Vector3(0.5, 0.2, 0.46), black, true)
			_box(neck, Vector3(0, 1.79, -0.2), Vector3(0.3, 0.16, 0.12), black, true)
			for x: float in [-0.42, 0.42]:
				_box(neck, Vector3(x, 1.72, -0.12), Vector3(0.36, 0.04, 0.1), black, true)
		"helmet":
			# A soldier's bronze or iron helmet (军盔): the bowl over the hair, a rim at the brow,
			# the knob on top (缨钮) in the tassel's colour.
			var bronze: String = _hex("headwear_color", "8a6a3a")
			_box(neck, Vector3(0, 1.66, -0.02), Vector3(0.5, 0.14, 0.45), bronze, true)
			_box(neck, Vector3(0, 1.75, -0.02), Vector3(0.34, 0.05, 0.31), Color(bronze).lightened(0.08).to_html(false), true)
			_box(neck, Vector3(0, 1.6, 0.2), Vector3(0.5, 0.04, 0.06), Color(bronze).darkened(0.25).to_html(false), true)
			_box(neck, Vector3(0, 1.81, -0.02), Vector3(0.07, 0.08, 0.07), _hex("tassel_color", _hex("accent", "a8322a")), true)


## A sentry's parade harness. Keep the polearm in its original hand.
## The other rests on a short sabre hung across the hip.
func _lamellar(plate: String, trim: String) -> void:
	drawn.append("sentry")
	var dark := Color(plate).darkened(0.36).to_html(false)
	var light := Color(plate).lightened(0.15).to_html(false)
	_box(torso,Vector3(0,0.963,-0.18),Vector3(0.48,0.43,0.049),dark)
	_box(torso,Vector3(0,1.125,-0.204),Vector3(0.47,0.036,0.026),trim)
	for side: float in [-1.0,1.0]:
		var arm := arms[0 if side<0 else 1]
		for band: int in 2:
			var p := Vector3(side*0.022,(-0.066-band*0.076)*_torso_k,0)
			var width := 0.287-0.023*band
			_held(arm,p,Vector3(width,0.078,0.392*_deep),light if band==0 else dark)
			_held(arm,p-Vector3.UP*0.037,Vector3(width+0.007,0.027,0.397*_deep),trim)
		var fore := elbows[0 if side<0 else 1]
		_held(fore,Vector3(0,-0.28*_torso_k,0),Vector3(0.211,0.079,0.308*_deep),dark)
		_held(fore,Vector3(0,-0.306*_torso_k,0),Vector3(0.216,0.022,0.314*_deep),trim)
		# The skirt laps over the belt. Each plate has a narrow bright
		# lip over the binding, with a line of shadow beneath it.
		for row: int in 4:
			var width := 0.56 if row==0 else 0.50
			var at := Vector3(0,0.58 if row==0 else 0.751+row*0.097,side*0.211)
			_box(torso,at,Vector3(width,0.152 if row==0 else 0.09,0.037),dark)
			for i: int in 5:
				var x := (i-2)*width*0.20
				_box(torso,at+Vector3(x,0,side*0.025),Vector3(width*0.17,0.13 if row==0 else 0.075,0.034),light if (i+row)%3==0 else plate)
			if row<2:
				_box(torso,at+Vector3(0,-0.067 if row==0 else -0.037,side*0.029),Vector3(width,0.024,0.037),trim)
		_box(neck,Vector3(side*0.24,1.51,-0.062),Vector3(0.064,0.225,0.236),dark,true)
		_box(neck,Vector3(side*0.249,1.408,-0.062),Vector3(0.068,0.047,0.245),trim,true)
	_box(neck,Vector3(0,1.625,-0.008),Vector3(0.53,0.041,0.484),trim,true)
	_box(neck,Vector3(0,1.705,0.163),Vector3(0.077,0.13,0.121),trim,true)
	_box(neck,Vector3(0,1.797,-0.02),Vector3(0.137,0.082,0.145),trim,true)
	_plume = Node3D.new()
	_plume.name = "HelmetPlume"
	_plume.position = _at(Vector3(0,1.834,-0.02),true)
	neck.add_child(_plume)
	var red := _hex("tassel_color","b52d23")
	var tip := Color(red).lightened(0.19).to_html(false)
	for i: int in 6:
		var drop := 0.099-0.025*(i-1)*(i-1)
		var at := Vector3(0,drop,-i*0.079)
		_held(_plume,at*_head_k,Vector3(0.169-i*0.011,0.19,0.104)*_head_k,red)
		if i<5:
			_held(_plume,(at+Vector3(0,0.081,0))*_head_k,Vector3(0.072,0.068,0.118)*_head_k,tip)
	if _word("prop","")=="spear":
		_at_hip(0.30,0.70,0.11,trim,"492828","")


## Over the coat from the chest to the knees, its strings round the neck and the waist.
func _apron() -> void:
	var cloth: String = _hex("apron_color", "667d84")
	_box(torso, Vector3(0, 0.66, 0.225), Vector3(0.52, 0.56, 0.04), cloth)
	_box(torso, Vector3(0, 0.36, 0.235), Vector3(0.5, 0.06, 0.04), cloth)
	_box(torso, Vector3(0, 0.98, 0.19), Vector3(0.36, 0.14, 0.04), cloth)
	_box(torso, Vector3(0, 0.78, 0.0), Vector3(0.58, 0.05, 0.38), _hex("accent", Color(cloth).darkened(0.3).to_html(false)))
	drawn.append("apron")


## The one thing carried: in the right hand (arms[0], the figure's right), at the left hip or on
## the back.
func _prop() -> void:
	var prop := _word("prop", "none")
	if prop == "none" and _tool.is_empty() and look.has("incense_bundle"):
		_wrap_incense(_hex("incense_bundle", "e4aa49"))
	_draw_prop(prop)
	if not _tool.is_empty():
		_draw_prop(_tool)


## One thing carried (PROPS) on this body.
func _draw_prop(prop: String) -> void:
	if prop == "none":
		return
	drawn.append("prop:" + prop)
	var hand: Node3D = elbows[0]
	var grip := _grip()
	if OWN_ARMS.has(prop) and _word("prop", "none") == prop and not (prop == "hammer" and not irons.is_empty()):
		# On its own node at the grip: a fight turns it in the hand.
		_carried = Node3D.new()
		_carried.name = "Carried"
		_carried.position = grip
		hand.add_child(_carried)
		hand = _carried
		grip = Vector3.ZERO
	elif PUT_DOWN.has(prop) or prop == _tool:
		_laid = Node3D.new()
		_laid.name = "Laid"
		_laid.visible = not fighting
		(torso if prop == "barrow" else hand).add_child(_laid)
		hand = _laid
	var metal: String = _hex("metal", "b9a26a")
	var wood: String = _hex("wood", "6b4a30")
	var tassel: String = _hex("tassel_color", _hex("accent", "a8322a"))
	match prop:
		"needle":
			if pose == "sit" and stone.is_empty() and rot == 0.0:
				_needlework = Needlework.new(_s, grip, _hex("prop_color", "bb5663"))
				torso.add_child(_needlework)
		"sword_waist":
			if pose == "sit" and look.get("doze", false):
				_lap_sword = Node3D.new()
				_lap_sword.name = "LapSword"
				frame.add_child(_lap_sword)
				_lap_sword.position = Vector3(0, _y(0.76), 0.38 * _legs_k)
				_held(_lap_sword, Vector3(0.13, 0, 0), Vector3(0.98, 0.094, 0.084), _hex("prop_color", "2b222a"))
				_held(_lap_sword, Vector3(-0.37, 0, 0), Vector3(0.05, 0.16, 0.13), metal)
				_held(_lap_sword, Vector3(-0.52, 0, 0), Vector3(0.25, 0.074, 0.074), wood)
				_held(_lap_sword, Vector3(0.62, 0, 0), Vector3(0.065, 0.1, 0.09), metal)
			else:
				_at_hip(0.3, 0.82, 0.06, metal, wood, tassel)
		"blade_waist":
			# A broad, shorter sheath at the left hip (腰刀).
			_at_hip(0.3, 0.7, 0.11, metal, wood, "")
		"blade_sword_waist":
			# 左佩刀，右佩剑 (严廷殷): the sabre at the left hip, the sword at the right.
			_at_hip(0.3, 0.7, 0.11, metal, wood, "")
			_at_hip(-0.3, 0.82, 0.06, metal, wood, tassel)
		"bundle_back":
			# A long cloth-wrapped bundle across the back, tied near each end.
			var cloth: String = _hex("bundle_color", "8a7a5a")
			var centre := Vector3(0, 1.0, -0.23)
			var along := Vector3(-sin(0.72), cos(0.72), 0)
			_tilted(torso, centre, Vector3(0.13, 0.9, 0.1), cloth, Vector3(0, 0, 0.72))
			for end: float in [-0.3, 0.3]:
				_tilted(torso, centre + along*end, Vector3(0.15, 0.04, 0.12), Color(cloth).darkened(0.3).to_html(false), Vector3(0, 0, 0.72))
		"haw_pole":
			# A candied-haw seller's pole (糖葫芦草靶): held upright, a straw bundle at the top
			# bristling with red skewers.
			var straw: String = _hex("prop_color", "c9a35a")
			_held(hand, grip + Vector3(0, 0.45, 0), Vector3(0.05, 1.5, 0.05), wood)
			_held(hand, grip + Vector3(0, 1.12, 0), Vector3(0.2, 0.34, 0.2), straw)
			for spike: Vector3 in [Vector3(0.14, 1.2, 0), Vector3(-0.14, 1.06, 0.03), Vector3(0, 1.16, 0.14), Vector3(0.03, 1.02, -0.14), Vector3(0.1, 0.98, 0.1), Vector3(-0.1, 1.24, -0.08)]:
				_held(hand, grip + spike, Vector3(0.07, 0.07, 0.07), _hex("tassel_color", "c8282a"))
		"sword_back", "blade_back":
			# Across the back, the hilt over the right shoulder.
			var sheath: String = _hex("prop_color", "3a2a22")
			var long: float = 0.86 if prop == "sword_back" else 0.74
			var wide: float = 0.07 if prop == "sword_back" else 0.11
			var centre := Vector3(0, 1.02, -0.22)
			var along := Vector3(-sin(0.72), cos(0.72), 0)
			_tilted(torso, centre, Vector3(wide, long, 0.06), sheath, Vector3(0, 0, 0.72))
			_tilted(torso, centre + along*(long/2.0 + 0.02), Vector3(0.14, 0.04, 0.07), metal, Vector3(0, 0, 0.72))
			_tilted(torso, centre + along*(long/2.0 + 0.12), Vector3(0.05, 0.18, 0.05), wood, Vector3(0, 0, 0.72))
		"staff", "spear":
			_held(hand, grip + Vector3(0, 0.35, 0), Vector3(0.05, 1.7, 0.05), _hex("prop_color", wood))
			if prop == "spear":
				_held(hand, grip + Vector3(0, 1.28, 0), Vector3(0.07, 0.2, 0.04), _hex("metal", "c2c6c8"))
				_held(hand, grip + Vector3(0, 1.16, 0), Vector3(0.09, 0.05, 0.09), tassel)
		"fan":
			_held(hand, grip + Vector3(0, 0.02, 0.1), Vector3(0.05, 0.22, 0.04), _hex("prop_color", "e8dcc0"))
		"teapot":
			if look.get("pour_tea", false) and gesture == "wipe" and stone.is_empty() and rot <= 0.0:
				_tea = TeaService.new(_s, torso, arms, grip, _hex("prop_color", "464b51"))
				return
			var copper: String = _hex("prop_color", "b8663a")
			_held(hand, grip + Vector3(0, -0.13, 0.05), Vector3(0.22, 0.16, 0.2), copper)
			_held(hand, grip + Vector3(0, -0.04, 0.05), Vector3(0.12, 0.04, 0.12), Color(copper).darkened(0.2).to_html(false))
			_held_tilted(hand, grip + Vector3(0, -0.1, 0.19), Vector3(0.04, 0.04, 0.12), copper, Vector3(-0.6, 0, 0))
			_held(hand, grip + Vector3(0, 0.0, 0.05), Vector3(0.03, 0.08, 0.14), Color(copper).darkened(0.35).to_html(false))
		"basket_back":
			_box(torso, Vector3(0, 0.98, -0.3), Vector3(0.42, 0.46, 0.24), _hex("prop_color", "a8834e"))
			_box(torso, Vector3(0, 1.22, -0.3), Vector3(0.44, 0.04, 0.26), Color(_hex("prop_color", "a8834e")).darkened(0.2).to_html(false))
			if not look.get("gathered_herbs",[]).is_empty():
				_gathered_herbs(hand, grip, look["gathered_herbs"])
		"umbrella":
			_held(hand, grip + Vector3(0, 0.3, 0.02), Vector3(0.04, 0.7, 0.04), wood)
			_held(hand, grip + Vector3(0, 0.7, 0.02), Vector3(0.12, 0.2, 0.12), _hex("prop_color", "b8a070"))
		"gourd":
			_box(torso, Vector3(-0.32, 0.6, 0.04), Vector3(0.12, 0.14, 0.12), _hex("prop_color", "c89a4a"))
			_box(torso, Vector3(-0.32, 0.72, 0.04), Vector3(0.08, 0.09, 0.08), _hex("prop_color", "c89a4a"))
		"book":
			if look.get("turn_pages", false):
				_open_ledger(hand, grip)
			else:
				_held(hand, grip + Vector3(0, 0.0, 0.08), Vector3(0.05, 0.2, 0.15), _hex("prop_color", "4a5a7a"))
		"lute":
			var centre := Vector3(0.02, 0.98, -0.25)
			_tilted(torso, centre, Vector3(0.32, 0.4, 0.06), _hex("prop_color", "8a5a32"), Vector3(0, 0, -0.5))
			_tilted(torso, centre + Vector3(sin(0.5), cos(0.5), 0)*0.38, Vector3(0.05, 0.36, 0.05), wood, Vector3(0, 0, -0.5))
		"hammer":
			if not irons.is_empty():
				_sledge = Node3D.new()
				hand.add_child(_sledge)
				_sledge.position = grip
				_carried = _sledge
				_held(_sledge, Vector3(0, -0.4, 0), Vector3(0.066, 1.31, 0.066), wood)
				_held(_sledge, Vector3(0, -1.04, 0), Vector3(0.16, 0.18, 0.36), "343240")
				_held(_sledge, Vector3(0, -1.04, -0.18), Vector3(0.16, 0.16, 0.056), "bcb0a0")
				return
			# Carried at the side, the head hanging below the hand.
			_held(hand, grip + Vector3(0, -0.14, 0.04), Vector3(0.05, 0.34, 0.05), wood)
			_held(hand, grip + Vector3(0, -0.32, 0.04), Vector3(0.1, 0.1, 0.22), _hex("prop_color", "4a4a50"))
		"glaive":
			# A long-hafted broad blade (常老大's 泼风刀): the pole stood beside him, the blade high.
			_held(hand, grip + Vector3(0, 0.35, 0), Vector3(0.05, 1.7, 0.05), _hex("wood", wood))
			_held(hand, grip + Vector3(0, 1.26, 0.06), Vector3(0.05, 0.36, 0.17), _hex("prop_color", "c2c6c8"))
			_held(hand, grip + Vector3(0, 1.06, 0), Vector3(0.09, 0.05, 0.09), tassel)
		"whisk":
			# A Taoist's horsetail whisk (拂尘): a short handle, the white tail hanging.
			_held(hand, grip + Vector3(0, 0.06, 0.06), Vector3(0.04, 0.2, 0.04), wood)
			_held(hand, grip + Vector3(0, -0.14, 0.1), Vector3(0.08, 0.26, 0.08), _hex("prop_color", "eeeae0"))
		"axe":
			# A woodcutter's axe at the side, the blade below the hand, its edge forward.
			_held(hand, grip + Vector3(0, -0.16, 0.04), Vector3(0.05, 0.4, 0.05), wood)
			_held(hand, grip + Vector3(0, -0.32, 0.13), Vector3(0.04, 0.15, 0.16), _hex("prop_color", "8a8f94"))
		"flower_basket":
			_basket = Node3D.new()
			_basket.name = "FlowerBasket"
			arms[1].add_child(_basket)
			_basket.position = grip + Vector3(0.085, 0.015, 0.03)
			var twigs: Array = look.get("basket_twigs", [])
			_wicker_basket(_basket)
			if not twigs.is_empty() and stone.is_empty() and rot == 0.0:
				_twigs = TwigGathering.new(_s, _basket, grip, twigs)
				frame.add_child(_twigs)
				return
			_fill_flowers(_basket)
			_sprig = Node3D.new()
			hand.add_child(_sprig)
			_sprig.position = grip
			_held(_sprig, Vector3(0, 0.068, 0), Vector3(0.03, 0.32, 0.03), "457237")
			_held_tilted(_sprig, Vector3(-0.055, 0.085, 0), Vector3(0.13, 0.041, 0.06), "79a542", Vector3(0, 0, -0.46))
			_bloom(_sprig, Vector3(0, 0.231, 0), "bc72eb")
		"dipper":
			_dipper = Dipper.new()
			hand.add_child(_dipper)
			_dipper.position = grip
			# A bamboo handle lashed to a hollow half-gourd.
			var shell := _hex("prop_color", "d79643")
			_held(_dipper, Vector3(0, 0, 0.09), Vector3(0.046, 0.053, 0.39), "c19150")
			_held(_dipper, Vector3(0, 0, 0.17), Vector3(0.058, 0.064, 0.052), "833823")
			_held(_dipper, Vector3(0, -0.071, 0.367), Vector3(0.207, 0.063, 0.236), "9b5826")
			_held(_dipper, Vector3(0, -0.011, 0.368), Vector3(0.266, 0.092, 0.306), shell)
			_held(_dipper, Vector3(0, 0.041, 0.369), Vector3(0.288, 0.037, 0.327), "f2c577")
			_held(_dipper, Vector3(0, 0.058, 0.37), Vector3(0.226, 0.016, 0.272), "83bac4")
			frame.add_child(_dipper.drops)
			_dipper.drops.material_override = _s.material("8ec6d5:glow")
		"hoe", "pick", "broom":
			var leaves: Array = look.get("sweep_leaves", [])
			if prop == "broom" and not leaves.is_empty():
				_broom = TwigBroom.new()
				hand.add_child(_broom)
				_broom.position = grip
				_broom.bind_twigs(_s, frame, leaves, wood, _hex("prop_color", "bd893a"), look.get("pine_sweep", false))
				return
			# A long-handled tool hanging from the hand to the ground: its head forward (锄头, 镐)
			# or a brush of twigs across (扫帚).
			var reach: float = 0.95*_legs_k
			_held(hand, grip + Vector3(0, -reach/2.0, 0.04), Vector3(0.05, reach, 0.05), wood)
			var head: Vector3 = grip + Vector3(0, -reach, 0.04)
			match prop:
				"hoe":
					_held(hand, head + Vector3(0, 0.04, 0.12), Vector3(0.16, 0.05, 0.22), _hex("prop_color", "7a7e82"))
				"pick":
					_held(hand, head + Vector3(0, 0.02, 0.0), Vector3(0.06, 0.07, 0.5), _hex("prop_color", "6a6e72"))
				"broom":
					_held(hand, head + Vector3(0, -0.06, 0.02), Vector3(0.3, 0.16, 0.08), _hex("prop_color", "b89a5a"))
		"rod":
			# A bamboo fishing rod held out forward and a little down, its line hanging from the tip.
			var bamboo: String = _hex("prop_color", "b8a868")
			var lean := Vector3(0, -0.29, 0.96)
			_held_tilted(hand, grip + lean*0.7, Vector3(0.03, 1.4, 0.03), bamboo, Vector3(1.865, 0, 0))
			_held(hand, grip + lean*1.4 + Vector3(0, -0.3, 0), Vector3(0.01, 0.6, 0.01), "d8d4c8")
		"cleaver":
			# A butcher's broad knife (郑屠夫's 解牛刀) hanging from the hand, the wide blade forward.
			_held(hand, grip + Vector3(0, -0.06, 0.04), Vector3(0.05, 0.14, 0.05), wood)
			_held(hand, grip + Vector3(0, -0.22, 0.09), Vector3(0.03, 0.2, 0.18), _hex("prop_color", "c2c6c8"))
		"barrow":
			# A one-wheeled escort barrow (独轮镖车, 势力线第二批 振远 A) pushed before the body: the two
			# shafts from the hands, the bed with two lacquered chests roped on, the wheel at the front
			# and the company's pennant (镖旗) on a short pole over it.
			var chest: String = _hex("prop_color", "8a2a1e")
			var cloth: String = _hex("tassel_color", "c8382a")
			for x: float in [-0.2, 0.2]:
				_box(_laid, Vector3(x, 0.56, 0.62), Vector3(0.05, 0.05, 0.66), wood)
				_box(_laid, Vector3(x, 0.24, 0.84), Vector3(0.05, 0.4, 0.05), Color(wood).darkened(0.2).to_html(false))
			_box(_laid, Vector3(0, 0.5, 1.06), Vector3(0.5, 0.06, 0.56), wood)
			_box(_laid, Vector3(0, 0.68, 0.94), Vector3(0.42, 0.3, 0.28), chest)
			_box(_laid, Vector3(0, 0.66, 1.22), Vector3(0.38, 0.26, 0.24), Color(chest).darkened(0.12).to_html(false))
			_box(_laid, Vector3(0, 0.84, 0.94), Vector3(0.44, 0.03, 0.3), _hex("metal", "c8a44a"))
			_box(_laid, Vector3(0, 0.8, 1.08), Vector3(0.03, 0.04, 0.56), "6a5a3a")
			_box(_laid, Vector3(0, 0.2, 1.36), Vector3(0.07, 0.4, 0.4), Color(wood).darkened(0.35).to_html(false))
			_box(_laid, Vector3(0, 0.2, 1.36), Vector3(0.1, 0.1, 0.1), _hex("metal", "8a7a5a"))
			_box(_laid, Vector3(0.18, 0.98, 1.3), Vector3(0.03, 0.9, 0.03), wood)
			_box(_laid, Vector3(0.18, 1.3, 1.46), Vector3(0.02, 0.24, 0.3), cloth)
			_box(_laid, Vector3(0.18, 1.18, 1.46), Vector3(0.025, 0.03, 0.31), _hex("accent", "e2c25c"))


func _cangue(wood: String) -> void:
	# The planks sit on the shoulders. Keep their centre clear of the face.
	drawn.append("cangue")
	var rank := get_parent().get_index() + get_index()
	_burden = (-1.0 if rank % 2 else 1.0) * (0.65 + 0.05 * ((rank * 3) % 8))
	wood = Color(wood).darkened((rank % 3) * 0.115).to_html(false)
	var dark := Color(wood).darkened(0.29).to_html(false)
	var light := Color(wood).lightened(0.19).to_html(false)
	for side: float in [-1.0, 1.0]:
		_box(torso, Vector3(side * 0.418, 1.177, 0.016), Vector3(0.32, 0.084, 0.854), wood)
		_box(torso, Vector3(0, 1.177, 0.016 + side * 0.353), Vector3(0.516, 0.084, 0.148), dark)
		_box(torso, Vector3(side * 0.48, 1.223, 0.016), Vector3(0.075, 0.024, 0.85), "403934")
		_box(torso, Vector3(side * 0.275, 1.222, 0.33), Vector3(0.385, 0.018, 0.058), light)
		for z: float in [-0.29, 0.33]:
			_box(torso, Vector3(side * 0.48, 1.243, z), Vector3(0.05, 0.033, 0.052), "a39984")
		_box(torso, Vector3(side * 0.076, 1.135, 0.46), Vector3(0.035, 0.19, 0.044), "514940")
	_box(torso, Vector3(0, 1.056, 0.46), Vector3(0.163, 0.036, 0.044), "958574")
	_box(torso, Vector3(0, 1.188, 0.422), Vector3(0.216, 0.086, 0.13), "5d5850")
	for arm: Node3D in arms:
		arm.position.y -= 0.083 * _torso_k
	_held(arms[0 if _burden > 0 else 1], Vector3(0, -0.21, 0.131), Vector3(0.101, 0.078, 0.025), dark)


func _open_ledger(hand_node: Node3D, grip: Vector3) -> void:
	_ledger = Node3D.new()
	hand_node.add_child(_ledger)
	_ledger.position = grip + Vector3(0.29, 0, 0.055)
	_ledger.rotation.x = 0.92
	_held(_ledger, Vector3.ZERO, Vector3(0.765, 0.08, 0.48), "543729")
	_held(_ledger, Vector3(0, 0.057, 0), Vector3(0.724, 0.065, 0.436), _hex("prop_color", "c3ab85"))
	_page = Node3D.new()
	_page.name = "TurningPage"
	_ledger.add_child(_page)
	_page.position.y = 0.104
	_held(_page, Vector3(0.169, 0, 0), Vector3(0.338, 0.012, 0.409), "e7d7ab")
	# Short columns of names, a red seal, the darkened corner under the thumb.
	for i: int in 4:
		var x := 0.059 + 0.072 * i
		_held(_page, Vector3(x, 0, -0.048), Vector3(0.018, 0.02, 0.18 + 0.024 * (i % 3)), "6c4931")
		for side: float in [-1.0, 1.0]:
			_held(_ledger, Vector3(side * x, 0.091, -0.12), Vector3(0.021, 0.005, 0.066), "553828")
			_held(_ledger, Vector3(side * x, 0.091, 0.001), Vector3(0.024, 0.005, 0.128 - 0.035 * (i % 3)), "755136")
	_held(_ledger, Vector3(0.235, 0.091, 0.133), Vector3(0.09, 0.005, 0.077), "af3121")
	_held(_ledger, Vector3(-0.317, 0.075, 0.197), Vector3(0.102, 0.042, 0.055), "825a3c")
	_held(_page, Vector3(0.243, 0, 0.143), Vector3(0.068, 0.023, 0.058), "b13e25")
	# A small abacus tucked through the belt.
	_box(torso, Vector3(0.13, 0.724, 0.225), Vector3(0.32, 0.217, 0.055), "452a20")
	for i: int in 5:
		_box(torso, Vector3(0.011 + 0.059 * i, 0.682 + (i % 3) * 0.024, 0.262), Vector3(0.039, 0.098, 0.036), "c18b45")


## A pose (POSE_LEGS): the legs reach forward from the hips and the body sinks until the feet
## touch the ground; on a stool ("sit") a low one is drawn under the hips.
func _pose() -> void:
	if not POSE_LEGS.has(pose):
		return
	var hip: float = 0.57*_legs_k
	_sink = hip*(1.0 - cos(absf(POSE_LEGS[pose]))) if pose == "sit" else hip - 0.12
	drawn.append("pose:" + pose)
	if pose == "sit":
		_seat = Node3D.new()
		frame.add_child(_seat)
		var height: float = hip - _sink
		_s.box(_seat, Vector3(0, height/2.0 - 0.02, -0.06), Vector3(0.42, height - 0.04, 0.36), _hex("seat_color", "7a5a3a"))


## A sheathed weapon hung from the belt at the hip `x` (0.3 the left, -0.3 the right): the hilt
## forward and up, the tip back and down; `wide` 0.06 a sword, 0.11 a sabre; a tassel if given.
func _at_hip(x: float, long: float, wide: float, metal: String, wood: String, tassel: String) -> void:
	var sheath: String = _hex("prop_color", "3a2a22")
	var centre := Vector3(x, 0.56, 0.1)
	var along := Vector3(0, cos(0.5), sin(0.5))
	_tilted(torso, centre, Vector3(wide, long, 0.07), sheath, Vector3(0.5, 0, 0))
	_tilted(torso, centre + along*(long/2.0 + 0.02), Vector3(0.14, 0.04, 0.08), metal, Vector3(0.5, 0, 0))
	_tilted(torso, centre + along*(long/2.0 + 0.14), Vector3(0.05, 0.18, 0.05), wood, Vector3(0.5, 0, 0))
	if not tassel.is_empty():
		_box(torso, centre + along*(long/2.0 + 0.19) + Vector3(0, -0.1, 0.03), Vector3(0.04, 0.14, 0.04), tassel)


## A box of the body at its plain-figure place `at` (torso and head heights follow the height),
## sized `size` (widths follow the build; a head part follows the head only).
func _box(parent: Node3D, at: Vector3, size: Vector3, hex: String, head: bool = false) -> void:
	_s.box(parent, _at(at, head), _size(at, size, head), _tone(hex))


func _tilted(parent: Node3D, at: Vector3, size: Vector3, hex: String, angles: Vector3) -> void:
	_s.tilted_box(parent, _at(at), _size(at, size, false), _tone(hex), angles)


func _bloom(parent: Node3D, at: Vector3, petals: String) -> void:
	_held(parent, at, Vector3(0.18, 0.097, 0.084), petals)
	_held(parent, at, Vector3(0.095, 0.12, 0.159), petals)
	_held(parent, at + Vector3(0, 0.048, 0.033), Vector3(0.061, 0.05, 0.1), "ffcf48")


## Unlit sticks, their bare tips fanned out above a folded paper sleeve.
func _wrap_incense(paper: String) -> void:
	_incense = Node3D.new()
	_incense.name = "IncenseBundle"
	arms[0].add_child(_incense)
	_incense.position = Vector3(0, -0.46*_torso_k, 0.06)
	for i: int in range(-2, 3):
		var tip := Vector3(i*0.038, 0.303+0.018*(i%2), (i%2)*0.028)
		_held_tilted(_incense, tip, Vector3(0.025, 0.43, 0.026), "b44c2b" if i%2 else "98412b", Vector3(0, 0, -0.053*i))
		_held(_incense, Vector3(i*0.024, -0.144, 0), Vector3(0.021, 0.188, 0.028), "96602f")
	_held(_incense, Vector3(0, 0.043, 0), Vector3(0.15, 0.272, 0.114), paper)
	for y: float in [-0.073, 0.123]:
		_held(_incense, Vector3(0, y, 0), Vector3(0.158, 0.032, 0.125), "9c3222")
	_held(_incense, Vector3(0.076, 0.09, 0.061), Vector3(0.055, 0.117, 0.037), "c6452c")
	_kerchief = Node3D.new()
	arms[1].add_child(_kerchief)
	_kerchief.position = Vector3(0, -0.45*_torso_k, 0.044)
	_held(_kerchief, Vector3.ZERO, Vector3(0.198, 0.125, 0.182), "f3e7c8")
	_held(_kerchief, Vector3(0.059, -0.084, 0.048), Vector3(0.097, 0.104, 0.135), "b0b8ae")


## A wicker back basket, several roots, and one cutting held up to the light.
func _gathered_herbs(hand: Node3D, grip: Vector3, herbs: Array) -> void:
	var rim := _hex("prop_color", "996537")
	for i: int in 5:
		_box(torso, Vector3(0, 0.8 + i * 0.093, -0.316), Vector3(0.45, 0.046, 0.247), "c69a5e" if i%2 else "a77b46")
	for side: int in [-1, 1]:
		_box(torso, Vector3(side*0.134, 0.994, -0.45), Vector3(0.032, 0.46, 0.027), rim)
		_box(torso, Vector3(side*0.14, 1.19, -0.18), Vector3(0.049, 0.058, 0.39), "cfac71")
	for i: int in 6:
		var at := Vector3(-0.19 + 0.074*i, 1.26 + (i%3)*0.06, -0.4 + 0.072*(i%2))
		var lean := Vector3(-0.22, 0, 0.65-0.25*i)
		_tilted(torso, at, Vector3(0.047, 0.32, 0.044), "857436", lean)
		_tilted(torso, at+Vector3(-0.043+0.018*i, 0.104, -0.02), Vector3(0.093, 0.16, 0.067), String(herbs[i%herbs.size()]), lean)
	_cutting = Node3D.new()
	_cutting.name = "Cutting"
	hand.add_child(_cutting)
	_cutting.position = grip
	_held(_cutting, Vector3(0, 0.025, 0.053), Vector3(0.031, 0.26, 0.033), "ab8634")
	for side: int in [-1, 1]:
		_held_tilted(_cutting, Vector3(side*0.055, 0.1, 0.053), Vector3(0.115, 0.042, 0.068), String(herbs[0]), Vector3(0, 0, side*0.53))
		_held(_cutting, Vector3(side*0.031, -0.132, 0.053), Vector3(0.043, 0.102, 0.052), "d19a55")
	_held(_cutting, Vector3(0, 0.176, 0.053), Vector3(0.102, 0.064, 0.09), "cf3930")


func _wicker_basket(basket: Node3D) -> void:
	for side: int in [-1, 1]:
		_held(basket, Vector3(0, -0.098, side * 0.154), Vector3(0.04, 0.24, 0.039), "b16e33")
	_held(basket, Vector3.ZERO, Vector3(0.044, 0.043, 0.34), "f2ba6b")
	for i: int in 5:
		_held(basket, Vector3(0, -0.38 + 0.044 * i, 0), Vector3(0.33 + i * 0.039, 0.049, 0.29 + i * 0.031),
			"a46229" if i % 2 else "dea958")


func _fill_flowers(basket: Node3D) -> void:
	for i: int in 5:
		var at := Vector3(cos(i * TAU / 5.0) * 0.167, -0.117 - 0.032 * (i % 2), sin(i * TAU / 5.0) * 0.137)
		_held(basket, at + Vector3.DOWN * 0.058, Vector3(0.19, 0.071, 0.14), "5f823b")
		_bloom(basket, at, ["9446c6", "f65e56", "ffcc59", "767bf7", "ffecd0"][i])


## A box of something held, in the arm's own space (the grip is already where the hand is).
func _held(hand: Node3D, at: Vector3, size: Vector3, hex: String) -> void:
	_s.box(hand, at, size, _tone(hex))


func _held_tilted(hand: Node3D, at: Vector3, size: Vector3, hex: String, angles: Vector3) -> void:
	_s.tilted_box(hand, at, size, _tone(hex), angles)


## Where a plain-figure point goes on this body: the torso's heights stretched between the hips
## and the shoulders, the head moved up with them and sized by its own factor.
func _at(at: Vector3, head: bool = false) -> Vector3:
	if head or at.y > 1.2:
		var neck: float = _y(1.2)
		return Vector3(at.x*_head_k, neck + (at.y - 1.2)*_head_k, (at.z - 0.035)*_head_k + 0.035)
	return Vector3(at.x*_wide, _y(at.y), at.z*_deep)


func _size(at: Vector3, size: Vector3, head: bool) -> Vector3:
	if head or at.y > 1.2:
		return size*_head_k
	return Vector3(size.x*_wide, size.y*(_torso_k if at.y > 0.57 else _legs_k), size.z*_deep)


## A plain-figure height on this body: the legs up to the hip, then the torso.
func _y(y: float) -> float:
	if y <= 0.57:
		return y*_legs_k
	return 0.57*_legs_k + (minf(y, 1.2) - 0.57)*_torso_k + maxf(y - 1.2, 0.0)*_head_k


## The shoes: the trousers a shade darker, or straw or white.
func _shoes(pants: String) -> String:
	match _word("shoes", "dark"):
		"straw":
			return "c9b27a"
		"white":
			return "e6e0d2"
	return _hex("shoe_color", "524737" if not look.has("pants") else Color(pants).darkened(0.35).to_html(false))


func _word(key: String, fallback: String) -> String:
	return String(look.get(key, fallback))


## A colour of the look ("rrggbb", no #), else `fallback`.
func _hex(key: String, fallback: String) -> String:
	var value: String = String(look.get(key, ""))
	return value if value.is_valid_html_color() else fallback


## A part's colour, or for a statue the stone's shade nearest its lightness.
func _tone(hex: String) -> String:
	if stone.is_empty():
		if rot <= 0.0 or not hex.get_slice(":", 0).is_valid_html_color():
			return hex
		return Color(hex.get_slice(":", 0)).lerp(Color("5e6248"), 0.6*rot).darkened(0.3*rot).to_html(false)
	var base := Color(stone)
	var shade: float = Color(hex).get_luminance()-0.45
	return (base.lightened(shade*0.5) if shade>0 else base.darkened(-shade*0.6)).to_html(false)

func can_peek() -> bool:
	return at_ease and not walking and not fighting and _guard == 0.0 and limp == 0.0 \
		and not sitting and _sit == 0.0 and staged_amount == 0.0 and showing.is_empty() \
		and pose == "stand" and gesture.is_empty()


## 胜景静坐 shares sitting's exclusions with training. Only release our own seat.
func meditate(active: bool) -> void:
	if active or _meditating:
		_meditating = active
		sitting = active


func _process(delta: float) -> void:
	if not stone.is_empty():
		return
	clock += delta
	if _broom != null:
		_broom.advance(delta, working and not walking and at_ease and not fighting and limp <= 0.0 and not sitting)
	if _sledge != null:
		_sledge.rotation.x = -1.17
		_sledge.position.y = -0.45 * _torso_k
		if not working or not at_ease or walking or fighting:
			_downswing = false
	if (_meditating or _fold > 0.0) and (walking or fighting or limp > 0.0 or saddle > 0.0 or staged_amount > 0.0):
		# Movement and forced poses never have to wait for the camera to pull back.
		meditate(false)
		_sit = 0.0
		_unbend()
	var was_striding: bool = _run > 0.0 or _glide > 0.0
	if not fighting and limp == 0.0 and saddle == 0.0 and staged_amount == 0.0 and not sitting and _sit == 0.0:
		_run = move_toward(_run, 1.0 if running else 0.0, delta*8.0) if walking else 0.0
		if gliding and walking:
			if _glide == 0.0:
				glide_steps = 0.0
			glide_steps += run_speed_px*delta/FootstepPlayer.GLIDE_STRIDE_PX
			_glide = minf(1.0, _glide + delta/0.065)
		elif _glide > 0.0:
			# Releasing the key at the apex lands in place, without another step.
			_glide = maxf(0.0, _glide - delta/0.12)
	else:
		_run = 0.0
		_glide = 0.0
	if was_striding and _run == 0.0 and _glide == 0.0:
		_unbend()
	var glide := glide_blend
	glide_lift = 0.0
	var gait := smoothstep(0.0, 1.0, _run)
	var cadence := lerpf(10.5, PI*run_speed_px/FootstepPlayer.RUN_STRIDE_PX, gait)
	pace += delta * (cadence if walking else 1.0)
	_weary = move_toward(_weary, weary, delta*1.5)
	# The frame's pose first, then only what differs from the one shown is written: a part
	# set to the place it has is still sent to the renderer with everything on it, every
	# frame, and redraws the shadows of the lamps about it. One standing still costs nothing.
	var stride: float = sin(pace)*0.55 if walking else 0.0
	var posed: bool = not walking and at_ease and POSE_LEGS.has(pose)
	var sink: float = _sink if posed else 0.0
	if _seat != null:
		_seat.visible = posed
	# 战斗肢体: on guard (or fallen) the fight's pose is the whole body's.
	_guard = move_toward(_guard, 1.0 if fighting else 0.0, delta/_guard_seconds if _guard_seconds > 0.0 else 1.0)
	_show_equipment()
	if _weapon != null:
		_flown = maxf(0.0, _flown - delta)
		var out: bool = _guard > 0.5 and limp < 0.5 and _flown <= 0.0
		if _weapon.visible != out:
			_weapon.visible = out
	var stance: float = 0.0 if walking or posed else _guard
	if _ledger != null or _lap_sword != null or _needlework != null:
		var resting := at_ease and not fighting and _guard == 0.0 and limp == 0.0 and not sitting and _sit == 0.0 \
			and staged_amount == 0.0 and showing.is_empty()
		if _ledger != null:
			_ledger.visible = resting
			if not resting or not working or walking:
				_page.rotation.z = 0
				_page.hide()
		if _lap_sword != null:
			_lap_sword.visible = resting and posed
		if _needlework != null:
			_needlework.visible = resting and posed and gesture.is_empty()
	# One that lies at rest (LIE) is laid down as one fallen is, while it is up and about.
	var flat: float = maxf(limp, 1.0 if pose == LIE and not walking and at_ease else 0.0)
	if _hand_lamp != null:
		_hand_lamp.visible = flat == 0.0 and at_ease and not fighting and _guard == 0.0
	var lying := Vector3(-PI/2.0*flat, 0.0, 0.0)
	if not frame.rotation.is_equal_approx(lying):
		frame.rotation = lying
		# (Off its horse to the side of it.)
		frame.position = Vector3(OFF_THE_HORSE*flat if saddle > 0.0 else 0.0, lerpf(saddle, LIE_LIFT, flat), 0.0)
	var serving: bool = false
	if costume != null and costume.visible:
		costume.flutter(clock, delta, walking, flat, gait, pace, glide)
		if costume.tray != null:
			serving = (
				working and at_ease and not walking and not fighting and stance == 0.0
				and flat == 0.0 and not sitting and _sit == 0.0 and staged_amount == 0.0
				and pose == "stand" and gesture.is_empty() and showing.is_empty()
			)
			if costume.tray.visible != serving:
				costume.tray.visible = serving
	if _towel != null or _tea != null:
		# A visitor interrupts the work. Raise the pot in the free hand.
		var available := (
			costume != null and costume.visible and at_ease and not walking and not fighting
			and flat == 0.0 and not sitting and _sit == 0.0 and staged_amount == 0.0 and showing.is_empty()
		)
		if _tea != null:
			_tea.advance(delta, available and _guard == 0.0 and pose == "stand", working)
		else:
			var greeting := available and not working
			_welcome = move_toward(_welcome,1.0 if greeting else 0.0,delta*4.0)
		if _towel != null:
			_towel.visible = available and working and (_tea == null or not _tea.bowl.visible)
	if _basket != null:
		var free := at_ease and not fighting and stance == 0.0 and flat == 0.0 and not sitting and _sit == 0.0 \
			and staged_amount == 0.0 and pose == "stand" and showing.is_empty() and gesture.is_empty()
		_basket.visible = free
		if _twigs != null:
			if not free:
				_twigs.interrupt(torso)
		else:
			_sprig.visible = free
			_welcome = move_toward(_welcome, 1.0 if free and not walking and not working else 0.0, delta * 2.6)
	if _incense != null:
		_incense.visible = at_ease and not fighting and stance == 0.0 and flat == 0.0 and not sitting and _sit == 0.0 \
			and staged_amount == 0.0 and pose == "stand" and gesture.is_empty() and showing.is_empty()
		_kerchief.visible = _incense.visible
	if _sample != null:
		_sample.grip.visible = at_ease and not walking and not fighting and stance == 0.0 and flat == 0.0 \
			and not sitting and _sit == 0.0 and staged_amount == 0.0 and pose in ["stand", "sit_ground"] \
			and gesture in ["", "count"] and showing.is_empty()
	if _cutting != null:
		if walking:
			_turn(_cutting, Vector3.ZERO)
		_cutting.visible = at_ease and not fighting and stance == 0.0 and flat == 0.0 and not sitting and _sit == 0.0 \
			and staged_amount == 0.0 and pose == "stand" and gesture.is_empty() and showing.is_empty()
	if _dipper != null:
		_dipper.advance(delta, gesture == "hoe" and working and at_ease and not walking and not fighting
			and stance == 0.0 and flat == 0.0 and pose == "stand" and not sitting and _sit == 0.0
			and staged_amount == 0.0 and showing.is_empty())
	var sentry := _plume != null and at_ease and not walking and not fighting and stance == 0.0 \
		and flat == 0.0 and pose == "stand" and not sitting and _sit == 0.0 \
		and staged_amount == 0.0 and showing.is_empty() and gesture.is_empty()
	if _plume != null and not sentry:
		_attention = 0.0
		_turn(_plume,Vector3.ZERO)
	if fight_pose != null and not fighting and _guard == 0.0:
		_drop_pose()
	if stance > 0.0 or limp > 0.0:
		_seated = false
		_ease_pose(delta)
		show_pose(stance)
		_blink()
		return
	if saddle > 0.0:
		if not _seated:
			_seated = true
			show_pose(0.0)
		_blink()
		return
	if _bent:
		if _off_hand != null:
			_off_hand.lower()
		_unbend()
	_sit = move_toward(_sit, 1.0 if sitting and not walking else 0.0, delta/SIT_SECONDS)
	if _fold > 0.0 and (_sit == 0.0 or (sitting and not _meditating)):
		_unbend()
	if _sit > 0.0:
		if _meditating or _fold > 0.0:
			_meditation_pose()
		else:
			_sit_pose()
		_tremble()
		_blink(_fold >= 0.6)
		return
	# 过场动作: a scene's pose is the whole body's while it stands there.
	if staged_amount > 0.0 and (not walking or STAGED_MOVED.has(staged)) and STAGED.has(staged):
		_staged_pose()
		_tremble()
		_blink()
		return
	if gait > 0.0 or glide > 0.0:
		_stride_pose(gait, glide)
		_tremble()
		_blink()
		return
	var leg_y: float = 0.57*_legs_k - sink
	_place(legs[0], Vector3(POSE_LEGS[pose] if posed else stride, 0.0, 0.0), leg_y)
	_place(legs[1], Vector3(POSE_LEGS[pose] if posed else -stride, 0.0, 0.0), leg_y)
	var act: String = showing if GESTURE_SECONDS.has(showing) else gesture
	var gesturing: bool = not walking and (working or act == showing) and at_ease and GESTURE_SECONDS.has(act)
	if sentry:
		_stand_watch(delta)
	elif peek != null and peek.active and can_peek():
		_turn(torso, _stoop() + peek.lean)
		_turn(arms[0], peek.right)
		_turn(arms[1], peek.left)
	elif _sample != null and _sample.grip.visible:
		_sample.present(torso, arms, delta, clock + _idle_offset, working)
		gesturing = false # The sample already poses both hands, including the counting gesture.
	elif _tea != null and _tea.bowl.visible:
		_tea.offer(torso, arms)
		gesturing = false
	elif _palms and at_ease and not walking and pose=="stand" and act.is_empty():
		_fold_palms(delta)
	elif _incense != null and _incense.visible:
		_catch_breath(delta, stride)
	elif _cutting != null and _cutting.visible and not walking:
		var beat := fmod(clock + _idle_offset, 6.7 + 0.42 * _idle_offset)
		var inspect := smoothstep(0.0, 0.9, beat) - smoothstep(2.48, 3.33, beat)
		_attention = move_toward(_attention, inspect if working else 0.0, delta*2.6)
		var roll := _attention * sin(beat*3.7)
		_turn(arms[0], Vector3(-0.35 - 1.55*_attention, 0.35*_attention, roll*0.17))
		_turn(arms[1], Vector3(-0.16 - 0.95*_attention, -0.37*_attention, -0.08))
		_turn(_cutting, Vector3(1.57*_attention, roll*0.61, 0.12))
		_turn(torso, _stoop() + Vector3(0.08, 0.07, -0.045)*_attention)
	elif _shade_eyes and at_ease and not walking and pose == "stand" and act.is_empty():
		_wipe_brow(delta)
	elif _burden != 0.0 and at_ease and not walking and act.is_empty() and pose == "stand":
		_ease_shoulders()
	elif _lap_sword != null and _lap_sword.visible and act.is_empty():
		_doze()
	elif _needlework != null and _needlework.visible:
		_needlework.stitch(torso, arms, clock, delta, working)
	elif _ledger != null and _ledger.visible and not gesturing:
		# Pause with the book still in the crook of the arm.
		_turn(torso, _stoop())
		_turn(arms[0], Vector3(-1.05, 0, 0))
		_turn(arms[1], Vector3(stride * 0.75, 0, 0))
	elif serving:
		var angle: float = costume.offer(clock + _idle_offset, _torso_k)
		for arm: Node3D in arms:
			_turn(arm, Vector3(angle, 0, 0))
		_turn(torso, _stoop())
	elif _twigs != null and _basket.visible:
		_twigs.gather(torso, arms, delta, stride, working and not walking)
	elif _basket != null and _basket.visible:
		# Keep the handle upright. Offer a bloom when a passer-by has our attention.
		var offer := smoothstep(0.0, 1.0, _welcome)
		_turn(arms[0], Vector3(-0.52 - offer * 1.28 - stride * 0.44, 0.25, 0.09))
		_turn(arms[1], Vector3(-0.72 + stride * 0.19, 0, 0.17))
		_basket.rotation.x = -arms[1].rotation.x
		_sprig.rotation.x = -arms[0].rotation.x + 0.32
		_turn(torso, Vector3(offer * 0.12, -offer * 0.25, 0))
	elif gesturing:
		# The gesture writes the arms and the lean itself, from this rest.
		arms[0].rotation = Vector3(-stride*0.75, 0.0, 0.0)
		arms[1].rotation = Vector3(stride*0.75, 0.0, 0.0)
		torso.rotation = Vector3.ZERO
	else:
		var idle: float = fmod(clock + _idle_offset, 7.2)
		var lift: float = -sin((idle-5.8)/1.4*PI)*0.8 if not walking and pose != LIE and idle>5.8 else stride*0.75
		_turn(arms[0], Vector3(-stride*0.75 - _welcome, 0.0, 0.0))
		_turn(arms[1], Vector3(lift, 0.0, 0.0))
		var lean: Vector3 = Vector3.ZERO if posed or pose == LIE else _stoop()
		if walking and costume != null and costume.visible:
			lean += Vector3(0.038, 0.15*stride, 0.047*stride)
		_turn(torso, lean)
	var rise: float = absf(sin(pace))*0.045 if walking else _breath()
	if not is_equal_approx(torso.position.y, rise - sink):
		torso.position.y = rise - sink
	_tremble()
	_blink()
	if _dipper != null and _dipper.elapsed > 0.0:
		_dipper.water(torso, arms)
	elif gesturing:
		_gesture(act, fmod(clock, GESTURE_SECONDS[act])/GESTURE_SECONDS[act])
	if _hand_lamp != null and _hand_lamp.visible:
		# Carry the lamp ahead of the scabbard through the entire stride.
		_turn(arms[1], Vector3(-0.94 + stride * 0.18, 0.0, 0.19))
		# Keep the suspension vertical with a small swing at each step.
		var swing := sin(pace - 0.45) * 0.16 if walking else sin(clock * 3.5) * 0.035
		_hand_lamp.basis = (torso.basis * arms[1].basis).inverse() * Basis(Vector3.RIGHT, swing)


## Keep the walk's phase through acceleration. At full stride the hips rise between
## footfalls and the trailing foot folds up before passing the planted leg.
func _stride_pose(gait: float, glide: float) -> void:
	var swing := sin(pace) if walking else 0.0
	var hip := 0.57*_legs_k
	var reach := hip - FOOT
	var drop := reach*(0.20 - 0.18*swing*swing)
	var lean := Vector3(0.29 + 0.03*cos(2.0*pace), 0.18*swing, 0.04*swing)*gait
	var rise := lerpf(absf(swing)*0.045, -drop, gait)
	var hip_y := hip - drop*gait
	var head_turn := Vector3(-0.22, -0.15*swing, -0.03*swing)*gait
	var flex := lerpf(gait, 1.0, glide)
	var sweep := sin((glide_steps - 0.07)*PI)
	var air := 0.0
	if glide > 0.0:
		# A brief gather over the toe, then a ballistic arc to the next foot.
		var t := clampf((fmod(glide_steps, 1.0) - 0.14)/0.86, 0.0, 1.0)
		air = 4.0*t*(1.0 - t)
		glide_lift = 0.46*air*glide
		# Sink over the planted foot and open out along the flight, shoulder
		# leading opposite the raised knee. Keep looking ahead of the turn.
		var gather := reach*(0.24 - 0.21*air)
		rise = lerpf(rise, -gather, glide) + glide_lift
		hip_y = lerpf(hip_y, hip - gather, glide) + glide_lift
		lean = lean.lerp(Vector3(0.39 - 0.17*air, 0.36*sweep, 0.085*sweep), glide)
		head_turn = head_turn.lerp(Vector3(-0.28 + 0.13*air, -0.32*sweep, -0.06*sweep), glide)
	var bow := Basis.from_euler(lean + _stoop())
	torso.transform = Transform3D(bow, Vector3.UP*rise + (Vector3.UP - bow.y)*hip*flex)
	# Counter the shoulders at the neck so that the gaze stays on the road.
	var head := Basis.from_euler(head_turn)
	_bend(neck, head, _y(1.2))
	if costume != null:
		costume.crown.basis = head
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		var back := side*swing
		var recovery := maxf(0.0, -side*cos(pace))
		var heel := 0.38*maxf(back, 0.0) + 0.55*recovery
		var ankle_drop := reach - drop - 0.12*heel - 0.22*reach*recovery*(1.0 + back)
		var ankle_back := 0.80*reach*back
		var arm := Vector3(lerpf(-0.55*0.75*back, 0.15 - 0.84*back, gait), 0, -side*0.12*gait)
		var elbow := (-1.08 - 0.25*back)*gait
		if glide > 0.0:
			# One leg extends long behind, the leading knee stays folded until
			# the last instant. The hands sweep out to balance the next landing.
			var trail := side*sweep
			var tucked := maxf(0.0, -side*cos((glide_steps - 0.07)*PI))
			var toe := 0.28 + 0.60*maxf(trail, 0.0) + 0.32*tucked
			heel = lerpf(heel, toe, glide)
			ankle_back = lerpf(ankle_back, reach*trail*(0.75 + 0.22*trail), glide)
			ankle_drop = lerpf(ankle_drop, reach*(0.76 - 0.13*tucked - (0.15 + 0.16*trail)*air) - 0.12*toe, glide)
			arm = arm.lerp(Vector3(0.26 - 0.96*trail, 0, -side*(0.33 + 0.61*air)), glide)
			elbow = lerpf(elbow, -0.45 - 0.37*trail, glide)
		# Aim both equal-length halves at the ankle, knee forward. Beyond full
		# extension the shoe leaves the ground instead of stretching the leg.
		var target := Vector2(ankle_back, ankle_drop)
		var bend := acos(minf(1.0, target.length()/reach))
		var thigh := atan2(target.x, target.y) - bend
		_place(legs[i], Vector3(lerpf(0.55*back, thigh, flex), 0, 0), hip_y)
		_bend(knees[i], Basis(Vector3.RIGHT, 2.0*bend*flex), -reach/2.0)
		_bend(ankles[i], Basis(Vector3.RIGHT, (heel - thigh - 2.0*bend)*flex), -reach)
		_turn(arms[i], arm)
		_bend(elbows[i], Basis(Vector3.RIGHT, elbow), -UPPER_ARM*_torso_k)


## Pause to dab the brow between breaths. Keep the bundle upright while
## walking, and straighten when a passer-by has the pilgrim's attention.
func _catch_breath(delta: float, stride: float) -> void:
	var t := clock + _idle_offset
	var cycle := fmod(t, 6.8 + 0.36*_idle_offset)
	var wipe := smoothstep(0.86, 1.52, cycle) - smoothstep(2.45, 3.08, cycle)
	_attention = move_toward(_attention, wipe if working and not walking else 0.0, delta*3.2)
	_incline = move_toward(_incline, 1.0 if working else 0.0, delta*1.9)
	var breath := sin(t*4.85 + 0.56*sin(t*1.73))
	var lean := _stoop() + Vector3(_incline*(0.19 + 0.062*breath) - 0.066*_attention, 0.0, stride*0.043)
	var carry := -0.96 - lean.x - 0.18*stride
	_turn(torso, lean)
	_turn(arms[0], Vector3(carry, 0.12, 0.055))
	_turn(_incense, Vector3(-carry - lean.x + 0.095, 0.0, -0.12))
	var across := smoothstep(1.58, 2.38, cycle)
	var rest := Vector3(-0.41 + stride*0.82, -0.1, -0.11)
	_turn(arms[1], rest.lerp(Vector3(-2.35, -0.69 + 0.48*across, 0.0), _attention))


## The tool stays low. Brush the free hand under the brim while resting,
## lowering it again when someone stops to talk.
func _wipe_brow(delta: float) -> void:
	var beat := fmod(clock + _idle_offset, 7.6 + 0.43 * _idle_offset)
	var wipe := smoothstep(0.0, 0.66, beat) - smoothstep(1.55, 2.24, beat)
	_attention = move_toward(_attention, wipe if working else 0.0, 2.8 * delta)
	var sweep := smoothstep(0.65, 1.54, beat)
	_turn(arms[0], Vector3(-0.21, 0.0, -0.08))
	_turn(arms[1], Vector3(-2.28, -0.71 + 0.62 * sweep, 0.0) * _attention)
	_turn(torso, _stoop() + Vector3(0.08, 0.14 - 0.19 * sweep, -0.045) * _attention)


## Rest with the hands together. Incline once when the walker turns to
## attend to a visitor. A departing visitor releases the pose without a second bow.
func _fold_palms(delta: float) -> void:
	_attention = move_toward(_attention,0.0 if working else 1.0,delta*(1.5 if working else 0.74+0.05*_idle_offset))
	var lift := smoothstep(0.02,0.36,_attention)
	var dip := 0.0 if working else smoothstep(0.25,0.57,_attention)-smoothstep(0.63,1.0,_attention)
	_incline = move_toward(_incline,dip,delta*4.0)
	var pitch := -0.78-0.57*lift-0.055*sin(clock*1.76+_idle_offset)
	_turn(arms[0],Vector3(pitch,0.82*lift,0.63*(1.0-lift)))
	_turn(arms[1],Vector3(pitch,-0.82*lift,-0.63*(1.0-lift)))
	_turn(torso,_stoop()+Vector3(0.06*lift+0.24*_incline,0,0))


## Attending to a passer-by is already signalled by the walker's work
## pause. Straighten and settle a hand on the grip as it turns to face them.
func _stand_watch(delta: float) -> void:
	_attention = move_toward(_attention,0.0 if working else 1.0,delta*(1.2 if working else 3.4))
	var t := clock+_idle_offset
	var alert := smoothstep(0.0,1.0,_attention)
	var beat := fmod(t,6.25+_idle_offset*0.42)
	var settle := (smoothstep(2.1,2.7,beat)-smoothstep(3.2,4.05,beat))*(1.0-alert)
	var pitch := snappedf(0.043-0.094*alert+0.031*settle,0.008)
	_turn(torso,_stoop()+Vector3(pitch,0,0))
	_turn(arms[0],Vector3(-pitch,0,0))
	_turn(arms[1],Vector3(snappedf(-0.94-0.136*alert+0.11*settle,0.014),0,-0.17))
	var flick := sin(t*3.1+sin(t*1.3))*0.076+sin(t*6.7)*0.04
	_turn(_plume,Vector3(snappedf(flick,0.035),snappedf(0.13*sin(t*1.8),0.04),0))


## First a hand finds the plank, then the bearer shifts the weight to the other shoulder.
func _ease_shoulders() -> void:
	var cycle := fmod(clock + _idle_offset, 5.2 + 3.4 * absf(_burden))
	var brace := smoothstep(0.0, 0.84, cycle) - smoothstep(2.4, 3.62, cycle) if working else 0.0
	var shift := smoothstep(0.64, 1.31, cycle) - smoothstep(1.89, 2.96, cycle) if working else 0.0
	var lean := (0.12 + 0.15 * absf(_burden) - 0.14 * shift) if working else 0.05
	_turn(torso, Vector3(lean, shift * _burden * 0.29, _burden * (0.064 - 0.185 * shift)))
	var side := 0 if _burden > 0 else 1
	_turn(arms[side], Vector3(-0.21 - brace * 1.08, 0.0, -0.062 * _burden))
	_turn(arms[1 - side], Vector3(-0.22 - 0.36 * shift, 0.0, 0.12 * _burden))


func _doze() -> void:
	var cycle := fmod(clock + _idle_offset, 5.78 + 0.25 * _idle_offset)
	var nod := smoothstep(0.28, 3.88, cycle) - smoothstep(3.98, 4.32, cycle) if working else 0.0
	_turn(torso, Vector3(0.05 + 0.255 * nod, 0, 0.043 * nod))
	_lap_sword.position = Vector3(0, _y(0.76 - 0.086 * nod) - _sink, 0.37 * _legs_k + 0.067 * nod)
	for arm: Node3D in arms:
		_turn(arm, Vector3(-0.91 + 0.34 * nod, 0, 0))


## A lazy side stroke, then a quick return above the ground. Loose leaves
## hop off the leading edge and settle separately. Only the working pose
## can start a stroke, so greeting a visitor never stirs a fresh handful.
class TwigBroom extends Node3D:
	const NeedleSweep := preload("res://presentation/voxel/actors/voxel_needle_sweep.gd")
	var needles: NeedleSweep
	var scatter := Node3D.new()
	var elapsed := 0.0
	var caught := false

	func bind_twigs(s: Shapes, body: Node3D, colors: Array, handle: String, straw: String, pine: bool) -> void:
		s.box(self, Vector3(0, -0.16, 0), Vector3(0.054, 1.03, 0.054), handle)
		for i: int in range(-3, 4):
			# A well-used bamboo broom has worn through at the edges.
			var wear := 0.011 * i * i if pine else 0.0
			s.tilted_box(self, Vector3(i * 0.049, -0.78 + wear * 0.5, 0), Vector3(0.061, 0.35 - wear, 0.088),
				straw if i % 2 else "b58240", Vector3(0, 0, i * 0.099))
		for y: float in [-0.625, -0.7]:
			s.box(self, Vector3(0, y, 0), Vector3(0.29, 0.043, 0.105), "703c25")
		scatter.name = "SweptLeaves"
		body.add_child(scatter)
		scatter.hide()
		if pine:
			for joint: float in [-0.42, 0.21]:
				s.box(self, Vector3(0, joint, 0), Vector3(0.07, 0.037, 0.07), straw)
			needles = NeedleSweep.new(s, scatter, colors)
			return
		for i: int in 8:
			var leaf := Node3D.new()
			scatter.add_child(leaf)
			s.box(leaf, Vector3.ZERO, Vector3(0.108, 0.024, 0.071), colors[i % colors.size()])

	func advance(delta: float, active: bool) -> void:
		if not active:
			caught = false
			rotation = Vector3(-0.84, 0, 0)
			scatter.hide()
			return
		if needles != null or not scatter.visible:
			return
		elapsed += delta
		if elapsed >= 1.12:
			scatter.hide()
			return
		for i: int in scatter.get_child_count():
			var leaf := scatter.get_child(i) as Node3D
			var t := clampf((elapsed - 0.017 * i) / (0.34 + 0.07 * (i % 4)), 0, 1)
			var loft := 4.0 * t * (1.0 - t)
			leaf.position = Vector3(-t * (0.26 + 0.08 * i), 0.044 + loft * (0.14 + i * 0.023), sin(i * 4.0) * (0.16 + 0.26 * t))
			leaf.rotation = Vector3(loft * 1.38, i + t * 3.0, loft)
			leaf.scale = Vector3.ONE * (1.0 - smoothstep(0.72, 1.12, elapsed))

	func sweep(body: Node3D, hand: Node3D, t: float) -> void:
		# Set the pitch from the current hand height. The brush skims
		# the floor through the stroke, lifting clear on the way back.
		var grip := body.transform * hand.transform * position
		var pull := smoothstep(0.18, 0.56, t)
		var lift := smoothstep(0.54, 0.69, t) - smoothstep(0.91, 1.0, t)
		var drop := clampf((grip.y - 0.045 - 0.18 * lift) / 0.95, 0.0, 1.0)
		var yaw := 0.59 - 1.15 * pull + 1.15 * smoothstep(0.68, 0.99, t)
		var angle := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -acos(drop))
		basis = (body.basis * hand.basis).inverse() * angle
		if needles != null:
			# Resume on a fresh stroke after a visitor has gone.
			if scatter.visible or t < 0.23:
				scatter.show()
				needles.stroke(t, grip + angle * Vector3(0, -0.95, 0))
			return
		if t < 0.31:
			caught = true
		elif caught and t < 0.49:
			caught = false
			scatter.position = grip + angle * Vector3(0, -0.95, 0)
			scatter.position.y = 0.0
			elapsed = 0.0
			scatter.show()
			advance(0.0, true)


## A gardener with a dipper tends the plants at each stop. Travel and attention
## interrupt the pour, so the next stop always starts with an upright bowl.
class Dipper extends Node3D:
	var drops := MultiMeshInstance3D.new()
	var elapsed := 0.0

	func _init() -> void:
		drops.name = "WaterDrops"
		drops.visible = false
		drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		var bead := BoxMesh.new()
		bead.size = Vector3(0.05, 0.074, 0.05)
		batch.mesh = bead
		batch.instance_count = 5
		drops.multimesh = batch

	func advance(delta: float, tending: bool) -> void:
		if tending:
			elapsed += delta
		elif elapsed > 0.0:
			elapsed = 0.0
			rotation.x = 0.0
			drops.visible = false

	func water(body: Node3D, hands: Array[Node3D]) -> void:
		var t := fmod(elapsed, 2.86)
		var lean := smoothstep(0.0, 0.81, t) * (1.0 - smoothstep(1.68, 2.43, t))
		var tip := smoothstep(0.62, 0.94, t) * (1.0 - smoothstep(1.57, 1.89, t))
		# Swing the bowl across the body to pour beside the water source.
		body.rotation = Vector3(0.22, 0.84 + 0.16 * sin(elapsed * 2.2), 0) * lean
		hands[0].rotation = Vector3(-1.16, 0.74, 0) * lean
		hands[1].rotation = Vector3(-0.43, 0, 0.2) * lean
		# Counter the forearm's lift, then tip the bowl over the roots.
		rotation.x = 0.94 * lean + 0.49 * tip
		var lip := body.transform * hands[0].transform * transform * Vector3(0, 0.059, 0.537)
		var count := 0
		for i: int in 12:
			var age := (t - 0.87 - i * 0.066) / 0.31
			if age < 0.0 or age >= 1.0:
				continue
			var at := lip + body.basis.z * (0.159 * age) + body.basis.x * (0.063 * sin(i * 4.1) * age)
			at.y = lerpf(lip.y, 0.052, age * age)
			drops.multimesh.set_instance_transform(count, Transform3D(Basis.IDENTITY, at))
			count += 1
		drops.multimesh.visible_instance_count = count
		drops.visible = count > 0


## Where a plain-figure point of the head is on this body, in the torso's space (what is bound
## round the head sits there on a child and on a tall one alike), and the head's size beside
## the plain figure's.
func head_point(at: Vector3) -> Vector3:
	return _at(at, true)


func head_scale() -> float:
	return _head_k


## The body's bend at rest: forward as it is worn, rocking from side to side as it sways; in
## steps (a part turned is work for the renderer). One fresh and steady stands straight.
func _stoop() -> Vector3:
	if _weary <= 0.0 and sway <= 0.0:
		return Vector3.ZERO
	return Vector3(snappedf(_weary*_worn[0], 0.01), 0.0, snappedf(sin(clock*1.6)*sway, 0.01))


## Seated on the ground (`sitting`), `_sit` of the way down: the legs out before it with the knees
## apart, the hips on the ground, the hands in the lap, the breath slow and deep.
func _sit_pose() -> void:
	var k: float = smoothstep(0.0, 1.0, _sit)
	var hip: float = 0.57*_legs_k
	var sink: float = (hip - 0.12)*k
	_place(legs[0], Vector3(POSE_LEGS["sit_ground"]*k, -SIT_KNEES*k, 0.0), hip - sink)
	_place(legs[1], Vector3(POSE_LEGS["sit_ground"]*k, SIT_KNEES*k, 0.0), hip - sink)
	_turn(arms[0], Vector3(SIT_ARMS.x*k, 0.0, SIT_ARMS.y*k))
	_turn(arms[1], Vector3(SIT_ARMS.x*k, 0.0, -SIT_ARMS.y*k))
	_turn(torso, Vector3.ZERO)
	var rise: float = snappedf(sin(clock*1.3)*0.02*k, BREATH_STEP) - sink
	if not is_equal_approx(torso.position.y, rise):
		torso.position.y = rise


## Open the knees outwards, raising the right foot before the ankles cross.
## Once settled, move just the upper body with the breath.
func _meditation_pose() -> void:
	var k := smoothstep(0.0, 1.0, _sit)
	var hip := 0.57*_legs_k
	var sink := (hip - FOOT)*(1.0 - cos(k*PI/2.0))
	var rise := snappedf(sin(clock*1.15)*0.016*k, BREATH_STEP) - sink
	_turn(torso, Vector3.ZERO)
	if not is_equal_approx(torso.position.y, rise):
		torso.position.y = rise
	if _fold == k:
		return
	_fold = k
	var nod := Basis(Vector3.RIGHT, 0.14*k)
	_bend(neck, nod, _y(1.2))
	if costume != null:
		costume.crown.basis = nod
	var bone := _shank()
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var lift := -2.13*(k + 0.235*sin(PI*k)) if i == 0 else -1.32*k
		var thigh := Basis.from_euler(Vector3(-1.83, side*0.57, 0.0)*k)
		var shin := Basis.from_euler(Vector3(lift, -side*1.16*k*k, 0.0))
		legs[i].position.y = hip - sink
		legs[i].basis = thigh
		_bend(knees[i], thigh.inverse()*shin, -bone)
		_bend(ankles[i], shin.inverse()*Basis(Vector3.UP, -side*1.4*k*k), -2.0*bone)
		# Shoulders drop, forearms turn in, hands resting just above the knees.
		var arm := Basis.from_euler(Vector3(-0.22, 0.0, side*0.09)*k)
		var fore := Basis.from_euler(Vector3(-1.0, -side*0.71, 0.0)*k)
		arms[i].basis = arm
		_bend(elbows[i], arm.inverse()*fore, -UPPER_ARM*_torso_k)


## A scene's pose (STAGED), `staged_amount` of the way into it: the arms, the lean, the legs
## trailing behind with the hips sunk onto them.
func _staged_pose() -> void:
	var pose: Array = STAGED[staged]
	var k: float = smoothstep(0.0, 1.0, clampf(staged_amount, 0.0, 1.0))
	var feel: float = snappedf(sin(clock*1.7)*float(pose[7])*k, 0.01)
	_turn(arms[0], Vector3(float(pose[0])*k + feel, 0.0, -float(pose[1])*k))
	_turn(arms[1], Vector3(float(pose[2])*k - feel, 0.0, float(pose[3])*k))
	_turn(torso, Vector3(float(pose[4])*k, 0.0, 0.0))
	var hip: float = 0.57*_legs_k
	var back: float = float(pose[5])*k
	var sink: float = hip*(1.0 - cos(back))*float(pose[6])
	_place(legs[0], Vector3(back, 0.0, 0.0), hip - sink)
	_place(legs[1], Vector3(back, 0.0, 0.0), hip - sink)
	var rise: float = _breath() - sink
	if not is_equal_approx(torso.position.y, rise):
		torso.position.y = rise


## Where the hand of the arm `index` (0 the figure's right) is now, in the world's space.
func hand(index: int) -> Vector3:
	if arms.size() < 2:
		return global_position + Vector3.UP
	return elbows[clampi(index, 0, 1)].global_transform * Vector3(0, -0.45*_torso_k, 0.04)


## The breath's rise now: a hundredth of the figure's height, in steps, a few a second; one
## worn pants (faster and deeper).
func _breath() -> float:
	var pant: float = _weary*_worn[2]
	return snappedf(sin((clock + _idle_offset)*(2.1 + 3.6*pant))*(0.012 + 0.016*pant), BREATH_STEP)


## One that shivers trembles from side to side, in steps.
func _tremble() -> void:
	var shake: float = maxf(shiver, staged_shiver)
	var off: float = snappedf(sin(clock*41.0)*shake, 0.004) if shake > 0.0 else 0.0
	if not is_equal_approx(torso.position.x, off):
		torso.position.x = off


func _blink(closed: bool = false) -> void:
	var lids: float = 0.12 if closed or fmod(clock + _idle_offset,4.3)<0.13 else 1.0
	if _lap_sword != null and _lap_sword.visible and torso.rotation.x > 0.15:
		lids = 0.12
	if not is_equal_approx(eyes.scale.y, lids):
		eyes.scale.y = lids


## A part turned to `angles`, written only when it is not there already.
static func _turn(part: Node3D, angles: Vector3) -> void:
	if not part.rotation.is_equal_approx(angles):
		part.rotation = angles


## A leg turned to `angles` at the height `y`, written only when it is not there already.
static func _place(part: Node3D, angles: Vector3, y: float) -> void:
	_turn(part, angles)
	if not is_equal_approx(part.position.y, y):
		part.position.y = y


## Work only within the reach of the long hammer. A customer interrupts
## the stroke. No hit is owed afterwards, even partway through a cycle.
func _forge(t: float) -> void:
	for iron: HotIron in irons:
		if not is_instance_valid(iron) or not iron.is_visible_in_tree():
			continue
		var target := to_local(iron.global_position)
		if target.z < 0.65 or absf(target.x) > 0.92 or target.z > 2.0:
			continue
		var progress := smoothstep(0.51, 0.68, t) - smoothstep(0.72, 1.0, t)
		torso.rotation.x = 0.045 + 0.12 * progress
		# The bottom face, not the middle of the head, meets the iron.
		# Choke up on the handle a little if the smith steps closer.
		var aim := torso.to_local(iron.global_position + Vector3.UP * 0.19) - arms[0].position
		_sledge.position.y = clampf(1.04 - aim.length(), -0.65, -0.18)
		var yaw := atan2(aim.x, aim.z)
		var pitch := -acos(clampf(-aim.normalized().y, -1.0, 1.0))
		arms[0].rotation = Vector3(pitch - 1.18 * (1.0 - progress), yaw, 0)
		arms[1].rotation.x = -0.92 - 0.32 * progress
		_sledge.rotation.x = 0.0
		if t < 0.6:
			_downswing = true
		elif t >= 0.67 and _downswing:
			_downswing = false
			var face := _sledge.to_global(Vector3(0, -1.04, -0.21))
			if t < 0.82 and face.distance_to(iron.global_position) < 0.165:
				iron.strike()
		return
	_downswing = false


## One moment `t` (0..1) of the gesture's round: arms (0 holds the tool) and the lean of the body.
## Arms turn forward and up with a negative x.
func _gesture(act: String, t: float) -> void:
	match act:
		"hoe", "pick", "chop":
			# Up slowly over the head, down hard, a rest with the tool in the ground.
			var swing: float = -0.35
			if t < 0.55:
				swing = lerpf(-0.35, -2.5, smoothstep(0.0, 1.0, t/0.55))
			elif t < 0.68:
				swing = lerpf(-2.5, -0.35, (t - 0.55)/0.13)
			arms[0].rotation.x = swing
			arms[1].rotation.x = swing*0.9
			torso.rotation.x = 0.14 if t >= 0.6 else 0.03
		"hammer":
			if _sledge != null:
				# Two quick blows, a slower one, then a pause to inspect the shoe.
				var cycle := fmod(clock + _idle_offset, 3.85)
				if cycle < 0.87:
					_forge(cycle / 0.87)
				elif cycle < 1.6:
					_forge((cycle - 0.87) / 0.73)
				elif cycle < 2.8:
					_forge((cycle - 1.6) / 1.2)
				else:
					_downswing = false
					arms[0].rotation.x = -0.19
				return
			# One arm up and down on the anvil, the other steadying the work.
			var strike: float = lerpf(-2.0, -0.5, smoothstep(0.55, 0.7, t)) if t < 0.7 else lerpf(-0.5, -2.0, smoothstep(0.7, 1.0, t))
			arms[0].rotation.x = strike
			arms[1].rotation.x = -0.75
		"sweep":
			if _broom != null:
				var turn := smoothstep(0.18, 0.56, t) - smoothstep(0.68, 0.99, t)
				torso.rotation = Vector3(0.06 + turn * 0.054, 0.14 - turn * 0.36, 0)
				arms[0].rotation = Vector3(-0.64, 0, 0.42 - turn * 0.71)
				arms[1].rotation = Vector3(-0.32, 0, -0.11)
				_broom.sweep(torso, arms[0], t)
				return
			# Both hands low on the broom, swept side to side.
			var side: float = sin(t*TAU)*0.35
			arms[0].rotation.x = -0.45
			arms[1].rotation.x = -0.55
			arms[0].rotation.z = side
			arms[1].rotation.z = side
			torso.rotation.y = side*0.4
		"fish":
			# The rod held out; now and then a small jerk of the line.
			var jerk: float = sin(clampf((t - 0.8)/0.08, 0.0, 1.0)*PI)*0.25
			arms[0].rotation.x = -0.95 - jerk
			arms[1].rotation.x = -0.8 - jerk
		"drill":
			# Punches, one hand and the other, with a pause to breathe.
			var left: float = sin(clampf(t/0.2, 0.0, 1.0)*PI)
			var right: float = sin(clampf((t - 0.3)/0.2, 0.0, 1.0)*PI)
			arms[0].rotation.x = -0.3 - 1.25*left
			arms[1].rotation.x = -0.3 - 1.25*right
			torso.rotation.y = (left - right)*0.18
		"wipe":
			# A cloth round and round on the table in front.
			arms[1].rotation.x = -1.1 + sin(t*TAU)*0.15
			arms[1].rotation.z = cos(t*TAU)*0.3
			if _towel != null and _towel.visible:
				# Pause occasionally to mop the brow (d/snow/npc/waiter.c).
				var beat := fmod(clock+_idle_offset,9.7)
				var lift := smoothstep(0.0,0.44,beat)*(1.0-smoothstep(1.12,1.60,beat))
				arms[1].rotation = arms[1].rotation.lerp(Vector3(-2.12,0,-0.84+0.19*sin(beat*13.0)),lift)
				torso.rotation.x = 0.12*lift
		"teach":
			# One hand raised, turning as the words go.
			arms[1].rotation.x = -1.2 + sin(t*TAU)*0.25
			arms[1].rotation.z = sin(t*TAU*2.0)*0.15
		"count":
			if _ledger != null and _ledger.visible:
				# Follow a column with a finger. Lift the corner and turn from the spine.
				var cycle := fmod(clock + _idle_offset, 5.47)
				var lift := smoothstep(2.76, 3.09, cycle) - smoothstep(3.51, 4.12, cycle)
				var turn := smoothstep(3.08, 3.76, cycle)
				torso.rotation.x = 0.185 - 0.16 * smoothstep(3.77, 4.21, cycle) + 0.16 * smoothstep(4.93, 5.47, cycle)
				arms[0].rotation.x = -1.22 - 0.12 * lift
				arms[1].rotation = Vector3(-1.42 - lift * 0.41, -0.33 - lift * 0.52 + sin(t * TAU) * 0.078, 0)
				_page.rotation.z = PI * turn
				_page.visible = turn > 0.0 and turn < 1.0
				return
			# Both hands before the chest, the fingers at the beads.
			arms[0].rotation.x = -0.9 + sin(t*TAU)*0.06
			arms[1].rotation.x = -0.9 - sin(t*TAU)*0.06


# --- 战斗肢体 -----------------------------------------------------------------------------------


## The fight begins for this one: on guard within `seconds` (0: at once), the weapon of `weapon`'s
## skill (ARMS; "" bare-handed) in its hand. A look that carries a weapon in its hand already
## (OWN_ARMS) fights with that; a hand full of something else leaves the weapon to the other.
func take_guard(weapon: String, seconds: float = 0.0) -> void:
	if not fighting:
		_drop_pose()
	fighting = true
	_guard_seconds = seconds
	var held: String = _word("prop", "none")
	var own: bool = OWN_ARMS.has(held)
	_lead = 0 if own or _right_hand_free() else 1
	if _laid != null:
		_laid.visible = false
	_arm("" if own or not ARMS.has(weapon) else weapon)
	hold_pose(guard_pose(), seconds)


func _show_equipment() -> void:
	if _gear == null:
		return
	if _gear.primary != null:
		_gear.primary.visible = _guard <= 0.5 or _weapon == null
	if _gear.secondary != null:
		_gear.secondary.visible = _guard <= 0.5
		_off_hand.weapon.visible = _guard > 0.5 and limp < 0.5


## What meets a blow on the player's other arm. A shield takes precedence
## over the blade carried on the same side.
func off_guard() -> StringName:
	if _off_hand == null:
		return &""
	return &"shield" if _off_hand.shield != null else &"second"


func _arm(wanted: String) -> void:
	if wanted == armed and (_weapon != null or wanted.is_empty()):
		return
	armed = wanted
	_flown = 0.0
	if _weapon != null:
		# Out of the arm at once: the next one takes its name.
		_weapon.get_parent().remove_child(_weapon)
		_weapon.queue_free()
		_weapon = null
		_lash = null
	if wanted.is_empty() or arms.size() < 2:
		return
	_weapon = Node3D.new()
	_weapon.name = "Weapon"
	_weapon.position = _grip()
	_weapon.visible = false
	_hand_of(_lead).add_child(_weapon)
	_draw_weapon(wanted)


## Up on `horse`, whose back is `high`: it moves and turns with its rider.
func mount(horse: Node3D, high: float) -> void:
	frame.scale = Vector3.ONE*RIDER_SIZE
	saddle = high - 0.57*_legs_k*frame.scale.y
	add_child(horse)
	frame.position.y = saddle


## The fight is over for this one: at ease within `seconds`, the weapon put away.
func stand_down(seconds: float = 0.0) -> void:
	fighting = false
	if _laid != null:
		_laid.visible = true
	aim = Vector3.INF
	hands_up = 0.0
	poised = false
	_guard_seconds = seconds


## 战斗特效: the stretch of its weapon a blow's light follows, as [node, near end, far end] in
## that node's own space — the weapon drawn in its hand, or the look's own; [] when it strikes
## with nothing (a bare hand, something thrown).
func strike_edge() -> Array:
	if _lash != null and fight_pose != null:
		return [_lash.end, Vector3(0, -0.05, 0), Vector3(0, 0.05, 0)]
	if _weapon != null and WEAPON_EDGE.has(armed):
		return [_weapon, Vector3(0, 0, _edge.x), Vector3(0, 0, _edge.y)]
	var held: String = _word("prop", "none")
	if armed.is_empty() and OWN_EDGE.has(held) and _carried != null:
		if _sledge != null:
			return [_sledge, Vector3(0, -0.78, 0), Vector3(0, -1.13, 0)]
		return [_carried, OWN_EDGE[held][0], OWN_EDGE[held][1]]
	return []


## What it fights with: the weapon drawn in its hand, what its look carries, or its bare hands (&"hand").
func fights_with() -> String:
	if not armed.is_empty():
		if _gear != null and armed == _gear.skill and _gear.weapon.get("kind") == "fan":
			return "fan"
		return armed
	var held: String = _word("prop", "none")
	if not OWN_ARMS.has(held) or _carried == null:
		return "hand"
	return "sledge" if _sledge != null else "own " + held if held in ["hammer", "axe"] else held


## Where its striking hand is now (the world's space): what it throws leaves from here.
func striking_hand() -> Vector3:
	if arms.size() < 2:
		return global_position + Vector3.UP
	return lead_hand()


# --- 打斗动作: a pose by where the hands, the feet and the blade are ------------------------------


## The thigh, and the shin: each half of the leg over the ankle.
func _shank() -> float:
	return (0.57*_legs_k - FOOT)*0.5


## The node the hand `index` is part of (the forearm), and where the grip is in it.
func _hand_of(index: int) -> Node3D:
	return elbows[index]


func _grip() -> Vector3:
	return Vector3(0, -ARM*_torso_k, 0.04)


## The weapon in its hand, or null.
func weapon_node() -> Node3D:
	return _weapon


## A point of its blade, `share` along it, in the world (its breast when it holds none).
func blade_point(share: float) -> Vector3:
	var edge: Array = strike_edge()
	if edge.is_empty():
		return breast()
	return (edge[0] as Node3D).global_transform * (edge[1] as Vector3).lerp(edge[2], share)


## What it held to throw is gone from its hand; another is there a moment later.
func let_fly() -> void:
	_flown = 0.45
	if _weapon != null:
		_weapon.visible = false


## How long its arms are, by a grown one's.
func grown() -> float:
	return _torso_k


## The hand it leads with: 0 the right, 1 the left (its right is full).
func leads() -> int:
	return _lead


## Which way what it parries `with` runs, in the world: its blade, or that forearm.
func held_along(with: StringName) -> Vector3:
	if with == &"shield" and off_guard() == with:
		return _off_hand.shield.global_basis.y.normalized()
	if with == &"second" and off_guard() == with:
		return _off_hand.weapon.global_basis.z
	if with == &"blade":
		return blade_point(1.0) - blade_point(0.0)
	var index: int = 1 - _lead if with == &"off" else _lead
	return fist(index) - elbows[index].global_transform*Vector3(0, -UPPER_ARM*_torso_k, 0)


## Its leading hand, in the world.
func lead_hand() -> Vector3:
	return _hand_of(_lead).global_transform * _grip()


## The end of a limb, in the world: the fist of the hand `index`, the sole of the foot on that side.
func fist(index: int) -> Vector3:
	return elbows[index].global_transform*Vector3(0, -ARM*_torso_k, 0)


func sole(index: int) -> Vector3:
	return ankles[index].global_transform*(Vector3(0, FOOT - 0.57*_legs_k, 0) + SOLE)


## What a blow is struck (or met) `with` (aim_with), in the world, as it stands now: where that limb
## hangs from, and its end. A blade: from the hand, to the point `share` along its edge (`units`: that
## far from the hand instead).
func limb(with: StringName, share: float = 1.0, units: bool = false) -> Array[Vector3]:
	match with:
		&"shield", &"second":
			return [fist(1 - _lead), _off_hand.contact() if _off_hand != null else fist(1 - _lead)]
		&"hand":
			return [arms[_lead].global_position, fist(_lead)]
		&"off":
			return [arms[1 - _lead].global_position, fist(1 - _lead)]
		&"both":
			return [(arms[0].global_position + arms[1].global_position)*0.5, (fist(0) + fist(1))*0.5]
		&"foot":
			return [legs[_lead].global_position, sole(_lead)]
		&"lash":
			return [lead_hand(), _lash.tip() if _lash != null else lead_hand()]
	if units:
		var edge: Array = strike_edge()
		if edge.is_empty():
			return [lead_hand(), lead_hand()]
		var place: Transform3D = (edge[0] as Node3D).global_transform
		return [lead_hand(), lead_hand() + (place*(edge[2] as Vector3) - place*(edge[1] as Vector3)).normalized()*share]
	return [lead_hand(), blade_point(share)]


## The guard of what it fights with (fight_poses.json `arms`).
func guard_pose() -> VoxelFightPose:
	return VoxelFightPose.named(StringName(String(VoxelFightPose.arms(fights_with()).get("guard", "guard"))))


## The pose called `name`, or its weapon's own: "guard", "gather" (how it opens a 绝招).
func stance_of(name: String) -> VoxelFightPose:
	match name:
		"guard":
			return guard_pose()
		"gather":
			name = String(VoxelFightPose.arms(fights_with()).get("gather", "guard"))
	return VoxelFightPose.named(StringName(name))


## How it lies when it is down (`lies`): by its coat, so that what is left of it lies as it fell.
func lies_as() -> VoxelFightPose:
	if _lying == null:
		var ways: Array = VoxelFightPose.block("lies").get("ways", ["fallen"])
		var which: int = absi(hash(coat))
		_lying = VoxelFightPose.named(StringName(String(ways[which % ways.size()])))
		if (which / ways.size()) % 2 == 1:
			_lying = _lying.swapped()
	return _lying


## `pose` going slack, `slack` of the way (0..1): its knees give, and it lies where it falls.
func _going_down(pose: VoxelFightPose, slack: float) -> VoxelFightPose:
	var buckles: VoxelFightPose = VoxelFightPose.named(StringName(String(VoxelFightPose.block("lies").get("falls", "buckle"))))
	if slack < BUCKLES_BY:
		return VoxelFightPose.mix(pose, buckles, slack/BUCKLES_BY)
	return VoxelFightPose.mix(buckles, lies_as(), (slack - BUCKLES_BY)/(1.0 - BUCKLES_BY))


## The front of its breast, in the world.
func breast(at: Vector3 = Vector3(0, 0.98, 0.17)) -> Vector3:
	return torso.global_transform * _at(at)


## Into `to` within `seconds`, from however it stands now (at once when it is not on guard yet: the guard's own
## easing brings it there).
func hold_pose(to: VoxelFightPose, seconds: float) -> void:
	if fight_pose == null:
		_drawn_out = 1.0
	if fight_pose == null or seconds <= 0.0:
		fight_pose = to
		_pose_to = null
		return
	if (_pose_to if _pose_to != null else fight_pose) == to:
		return
	_pose_from = fight_pose
	_drawn_from = _drawn_out
	_pose_to = to
	_pose_at = 0.0
	_pose_seconds = seconds


## The fight's show moves the figure itself from here on (BattleDuelTake): no pose on its way.
func seize_pose(pose: VoxelFightPose) -> void:
	_drawn_out = 1.0 if fight_pose == null else move_toward(_drawn_out, 1.0, 0.1)
	_pose_to = null
	fight_pose = pose


## Whether it is still in `pose`, as it was given it: nothing else has it on its way to another.
func holds(pose: VoxelFightPose) -> bool:
	return fight_pose == pose and _pose_to == null


func _drop_pose() -> void:
	seize_pose(null)
	_drawn_out = 0.0
	shown_pose = null
	poised = false
	aim = Vector3.INF


func _ease_pose(delta: float) -> void:
	if _pose_to == null:
		return
	_pose_at += delta
	var share: float = smoothstep(0.0, 1.0, _pose_at/_pose_seconds)
	fight_pose = VoxelFightPose.mix(_pose_from, _pose_to, share)
	_drawn_out = lerpf(_drawn_from, 1.0, share)
	if _pose_at >= _pose_seconds:
		fight_pose = _pose_to
		_pose_to = null


## The pose shown now, `stance` of the way from standing at ease: at once, so that the two in a
## blow are seen at the same moment of it.
func show_pose(stance: float = 1.0) -> void:
	if arms.size() < 2 or legs.size() < 2:
		return
	_bent = true
	shown_pose = fight_pose if fight_pose != null else guard_pose()
	var carried := shown_pose
	if _off_hand != null:
		carried = _off_hand.pose(shown_pose)
	var p: VoxelFightPose = VoxelFightPose.mix(VoxelFightPose.named(&"rest"), carried, smoothstep(0.0, 1.0, stance))
	var slack: float = clampf(limp, 0.0, 1.0)
	if slack > 0.0:
		p = _going_down(p, slack)
	if saddle > 0.0 and slack < 0.5:
		p = p.astride()
	var awake: float = stance*(1.0 - slack)
	if not poised:
		_rock = sin(clock*1.6)*sway
		_puff = sin((clock + _idle_offset)*(2.1 + 3.6*_weary*_worn[2]))*(0.007 + 0.012*_weary*_worn[2])
	var worn: float = _weary*awake
	var breath: float = _puff*awake
	# One worn stoops over its guard, its arms and its blade sunk.
	var sunk := Basis(Vector3.RIGHT, worn*_worn[1]*0.6)
	var flip: float = 1.0 if _lead == 0 else -1.0
	var mirror := Vector3(flip, 1, 1)
	var aimed: float = clampf(aim_share, 0.0, 1.0) if aim.is_finite() else 0.0
	var target: Vector3 = frame.to_local(aim) if aimed > 0.0 else Vector3.ZERO
	var top: float = 0.57*_legs_k
	var width: float = 0.17*maxf(_wide, 0.9)
	var spread := Vector3(_wide, _legs_k, _legs_k)
	var heels: Array[float] = [0.0, 0.0]
	heels[_lead] = p.heel_lead
	heels[1 - _lead] = p.heel_off
	var ankles_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	ankles_at[_lead] = _ankle_over(p.foot_lead*mirror*spread, p.heel_lead)
	ankles_at[1 - _lead] = _ankle_over(p.foot_off*mirror*spread, p.heel_off)
	var soles: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
	for i: int in 2:
		soles[i] = Basis.from_euler(Vector3(heels[i], (-0.2 if i == 0 else 0.2)*awake, 0))
	if aim_with == &"foot" and aimed > 0.0:
		ankles_at[_lead] = ankles_at[_lead].lerp(target - soles[_lead]*SOLE, aimed)
	var hip: Vector3 = p.hip*mirror*_legs_k
	hip.y -= absf(breath)
	var bone: float = _shank()
	var hips := Basis(Vector3.UP, p.turn*flip*0.4)
	# As low as both feet can be reached from.
	for i: int in 2:
		var from: Vector3 = Vector3(0, top, 0) + hip + hips*Vector3((-width if i == 0 else width), 0, 0)
		var flat := Vector2(from.x - ankles_at[i].x, from.z - ankles_at[i].z).length()
		var most: float = bone*2.0*0.9995
		hip.y = minf(hip.y, ankles_at[i].y + sqrt(maxf(most*most - flat*flat, 0.0004)) - top)
	var seat: Vector3 = Vector3(0, top, 0) + hip
	for i: int in 2:
		var joint: Vector3 = seat + hips*Vector3((-width if i == 0 else width), 0, 0)
		var bend: Array[Basis] = _two_bones(joint, ankles_at[i], bone, bone, Vector3((-0.22 if i == 0 else 0.22), 0.0, 1.0) if saddle <= 0.0 or slack > 0.5 else Vector3((-1.0 if i == 0 else 1.0), 0.3, 0.8), -1.0)
		legs[i].transform = Transform3D(bend[0], joint)
		_bend(knees[i], bend[0].inverse()*bend[1], -bone)
		_bend(ankles[i], bend[1].inverse()*soles[i], -2.0*bone)
	var bow := Basis.from_euler(Vector3(p.lean + breath*0.8 + worn*_worn[0], p.turn*flip, p.side*flip + _rock*awake))
	var shake: float = snappedf(sin(clock*41.0)*shiver, 0.004)*awake if shiver > 0.0 else 0.0
	torso.transform = Transform3D(bow, seat - bow*Vector3(0, top, 0) + Vector3(shake, breath*0.6, 0))
	_face(p, bow, flip)
	# The leading arm, what it holds, and then the other arm (it may hold that too).
	var arm: float = ARM*_torso_k
	var upper: float = UPPER_ARM*_torso_k
	var shoulder: Vector3 = torso.transform*arms[_lead].position
	var raised := Vector3(0, hands_up*clampf(aim_share, 0.0, 1.0)*stance, 0)
	var to: Vector3 = shoulder + sunk*(p.lead*mirror)*arm + raised
	if aimed > 0.0 and (aim_with == &"hand" or aim_with == &"both"):
		to = to.lerp(target + (Vector3(-PALMS*flip, 0, 0) if aim_with == &"both" else Vector3.ZERO), aimed)
	var turned: Quaternion = sunk.get_rotation_quaternion()*Quaternion(p.blade.x, p.blade.y*flip, p.blade.z*flip, p.blade.w)
	var tip: Vector3 = _points_along() if aimed > 0.0 and aim_with == &"blade" else Vector3(0, 0, 1)
	if aimed > 0.0 and aim_with == &"blade" and aim_far >= 0.0:
		var out_to: Vector3 = target - (shoulder + (to - shoulder).limit_length(arm))
		if out_to.length_squared() > 0.0025 and (turned*tip).dot(out_to.normalized()) > -0.98:
			to = to.lerp(target - out_to.normalized()*aim_far, aimed)
	var holds: Basis = _set_arm(_lead, bow, shoulder, to, upper, arm - upper, p.lead_elbow*mirror)
	var held: Vector3 = torso.transform*(arms[_lead].transform*(elbows[_lead].transform*_grip()))
	if aimed > 0.0 and aim_with == &"blade":
		var want: Vector3 = target - held
		var now: Vector3 = turned*tip
		if want.length_squared() > 0.0025 and now.dot(want.normalized()) > -0.98:
			turned = Quaternion.IDENTITY.slerp(Quaternion(now, want.normalized()), aimed)*turned
	turned = _off_the_ground(turned, held)
	shoulder = torso.transform*arms[1 - _lead].position
	to = shoulder + sunk*(p.off*mirror)*arm + raised
	if p.pin > 0.0 and off_hand_free():
		to = to.lerp(_along_shaft(held, turned*Vector3(0, 0, 1), clampf(p.pin_at, _shaft().x, _shaft().y), shoulder, arm*0.985), p.pin)
	if aimed > 0.0 and (aim_with == &"off" or aim_with == &"both"):
		to = to.lerp(target + (Vector3(PALMS*flip, 0, 0) if aim_with == &"both" else Vector3.ZERO), aimed)
	var other := _set_arm(1 - _lead, bow, shoulder, to, upper, arm - upper, p.off_elbow*mirror)
	if _off_hand != null:
		_off_hand.turn(other, p.support, awake)
	if _weapon != null:
		_weapon.basis = holds.inverse()*Basis(turned)
		if _lash != null:
			_lash.lay(_weapon.global_transform.affine_inverse()*frame.global_transform, held, turned*Vector3(0, 0, 1), p, mirror, target, aimed if aim_with == &"lash" else 0.0, frame.global_basis.inverse()*aim_round)
	elif _carried != null and armed.is_empty():
		var out: Quaternion = (holds.inverse()*Basis(turned)*_lies()).get_rotation_quaternion()
		_carried.basis = Basis(_carried_rest().slerp(out, _drawn_out*smoothstep(0.0, 1.0, stance)*(1.0 - slack)))


## `turned` with the end of what it holds (from `held`) no lower than the ground.
func _off_the_ground(turned: Quaternion, held: Vector3) -> Quaternion:
	var long: float = _long()
	var way: Vector3 = turned*Vector3(0, 0, 1)
	if long <= 0.0 or held.y + way.y*long >= 0.03:
		return turned
	var flat := Vector2(way.x, way.z)
	if flat.length_squared() < 0.0004:
		flat = Vector2(0, 1)
	var down: float = clampf((0.03 - held.y)/long, -0.999, 0.999)
	flat = flat.normalized()*sqrt(1.0 - down*down)
	return Quaternion(way, Vector3(flat.x, down, flat.y).normalized())*turned


## How far what it holds reaches from the hand (0: nothing stiff).
func _long() -> float:
	if _lash != null:
		return 0.0
	if _weapon != null and WEAPON_EDGE.has(armed):
		return _edge.y
	return LONG.get(_word("prop", "none"), 0.0) if armed.is_empty() and _carried != null else 0.0


## How what it carries is turned so that it runs along +z, as a weapon in its hand does.
func _lies() -> Basis:
	return Basis(Vector3.RIGHT, PI/2.0) if OWN_UP.has(_word("prop", "none")) else Basis(Vector3.BACK, PI)*Basis(Vector3.RIGHT, -PI/2.0)


## Which way what strikes of it is from the hand, in that same space (a cleaver's edge is beside its handle).
func _points_along() -> Vector3:
	if _carried == null or not armed.is_empty():
		return Vector3(0, 0, 1)
	var edge: Array = strike_edge()
	return (_lies()*(edge[1] as Vector3).lerp(edge[2], 0.75)).normalized()


## The head over the turned body: it keeps facing the other (`p`.look), and nods as the pose has it.
func _face(p: VoxelFightPose, bow: Basis, flip: float) -> void:
	var back: Quaternion = Quaternion.IDENTITY.slerp(bow.inverse().get_rotation_quaternion(), 0.88*p.look)
	var far: float = back.get_angle()
	if far > NECK_TURN:
		back = Quaternion.IDENTITY.slerp(back, NECK_TURN/far)
	var turn := Basis(back)*Basis.from_euler(Vector3(p.head.x, p.head.y*flip, 0.0))
	_bend(neck, turn, _y(1.2))
	if costume != null:
		costume.crown.basis = turn


## An arm (`index`) from its shoulder to `to` (the frame's space); the turn of its forearm.
func _set_arm(index: int, bow: Basis, shoulder: Vector3, to: Vector3, upper: float, fore: float, pole: Vector3) -> Basis:
	var bend: Array[Basis] = _two_bones(shoulder, to, upper, fore, pole, 1.0)
	arms[index].basis = bow.inverse()*bend[0]
	_bend(elbows[index], bend[0].inverse()*bend[1], -upper)
	return bend[1]


## Where the other hand takes a shaft that runs `way` from `held`: `at` along it, or as near to that as
## an arm `most` long comes from `shoulder`.
static func _along_shaft(held: Vector3, way: Vector3, at: float, shoulder: Vector3, most: float) -> Vector3:
	var middle: float = (shoulder - held).dot(way)
	var off: float = (held + way*middle).distance_squared_to(shoulder)
	var half: float = sqrt(maxf(most*most - off, 0.0))
	return held + way*clampf(at, middle - half, middle + half)


## Whether its other hand holds nothing of its look's (a book, a pot, a lamp).
func off_hand_free() -> bool:
	if _off_hand != null:
		return false
	return _right_hand_free() if _lead == 1 else not (look.get("extras", []) as Array).has("lantern")


## Whether its right hand holds nothing in a fight (what it put down for it is out of the hand).
func _right_hand_free() -> bool:
	var held: String = _word("prop", "none")
	return not IN_HAND.has(held) or PUT_DOWN.has(held)


## The stretch of the haft another hand can take, from the leading one.
func _shaft() -> Vector2:
	return SHAFTS.get(armed if not armed.is_empty() else "own " + fights_with().trim_prefix("own "), Vector2(-0.06, 0.0))


## How what it carries lies in the hand when no fight turns it.
func _carried_rest() -> Quaternion:
	return Quaternion(Vector3.RIGHT, -1.17) if _sledge != null else Quaternion.IDENTITY


## What is below a joint turned by `turn` about it: the joint is `down` its limb.
static func _bend(part: Node3D, turn: Basis, down: float) -> void:
	var pivot := Vector3(0, down, 0)
	part.transform = Transform3D(turn, pivot - turn*pivot)


## The ankle over a foot whose heel is up by `heel` (below 0: the toes).
func _ankle_over(foot: Vector3, heel: float) -> Vector3:
	return foot + Vector3(0, FOOT + maxf(heel, 0.0)*0.12 + maxf(-heel, 0.0)*0.05, maxf(heel, 0.0)*0.05)


## A limb of two bones (`a`, `b` long) from `from` toward `to`, its joint out toward `pole`: the
## turn of each bone (it hangs along its -y, `hinge`'s sign the side its x lies on).
static func _two_bones(from: Vector3, to: Vector3, a: float, b: float, pole: Vector3, hinge: float) -> Array[Basis]:
	var way: Vector3 = to - from
	var far: float = clampf(way.length(), absf(a - b) + 0.02, a + b - 0.00001)
	var n: Vector3 = way.normalized() if way.length_squared() > 0.000001 else Vector3.DOWN
	var out: Vector3 = pole - n*pole.dot(n)
	out = out.normalized() if out.length_squared() > 0.0001 else n.cross(Vector3.RIGHT).normalized()
	var along: float = (a*a + far*far - b*b)/(2.0*a*far)
	var joint: Vector3 = n*a*along + out*a*sqrt(maxf(0.0, 1.0 - along*along))
	var x: Vector3 = n.cross(out).normalized()*hinge
	var first: Vector3 = -joint.normalized()
	var second: Vector3 = -(n*far - joint).normalized()
	return [Basis(x, first, x.cross(first)), Basis(x, second, x.cross(second))]


## Out of the fight's poses: every part back where the everyday ones expect it.
func _unbend() -> void:
	_bent = false
	_fold = 0.0
	for i: int in 2:
		arms[i].basis = Basis.IDENTITY
		legs[i].transform = Transform3D(Basis.IDENTITY, Vector3((-1.0 if i == 0 else 1.0)*0.17*maxf(_wide, 0.9), 0.57*_legs_k, 0))
	for joint: Node3D in elbows + knees + ankles + [neck]:
		joint.transform = Transform3D.IDENTITY
	torso.transform = Transform3D.IDENTITY
	if costume != null:
		costume.crown.basis = Basis.IDENTITY
	if _carried != null:
		_carried.basis = Basis(_carried_rest())
	if _lash != null:
		_lash.rest()


## The weapon in the hand, in its own node at the grip: it lies along +z from the hand (the
## pose turns it), `kind` one of ARMS.
func _draw_weapon(kind: String) -> void:
	var along: Array = WEAPON_EDGE.get(kind, [0.0, 0.0])
	_edge = Vector2(along[0], along[1])
	if kind == "whip" and _lash == null:
		_lash = Lash.new()
		_weapon.add_child(_lash)
	if _gear != null and not _gear.weapon.is_empty() and kind == _gear.skill:
		_edge = _gear.wield(_weapon, _edge, _lash)
		return
	# A scripted pose, or a fighter without a specific item.
	var s := Shapes.new()
	var steel: String = _hex("blade_color", "c9ced2")
	var edge: String = Color(steel.get_slice(":", 0)).darkened(0.25).to_html(false)
	var metal: String = _hex("metal", "b9a26a")
	var wood: String = _hex("wood", "6b4a30")
	var tassel: String = _hex("tassel_color", _hex("accent", "a8322a"))
	match kind:
		"sword":
			s.box(_weapon, Vector3(0, 0, -0.03), Vector3(0.05, 0.05, 0.2), wood)
			s.box(_weapon, Vector3(0, 0, 0.08), Vector3(0.17, 0.05, 0.04), metal)
			s.box(_weapon, Vector3(0, 0, 0.52), Vector3(0.05, 0.025, 0.84), steel)
			s.box(_weapon, Vector3(0, 0, 0.96), Vector3(0.03, 0.02, 0.06), steel)
			s.box(_weapon, Vector3(0, -0.08, -0.14), Vector3(0.04, 0.14, 0.04), tassel)
		"blade":
			s.box(_weapon, Vector3(0, 0, -0.03), Vector3(0.05, 0.05, 0.2), wood)
			s.box(_weapon, Vector3(0, 0, 0.08), Vector3(0.1, 0.12, 0.04), metal)
			s.box(_weapon, Vector3(0, -0.02, 0.46), Vector3(0.03, 0.12, 0.72), steel)
			s.box(_weapon, Vector3(0, 0.045, 0.46), Vector3(0.035, 0.03, 0.72), edge)
			s.box(_weapon, Vector3(0, -0.045, 0.85), Vector3(0.03, 0.07, 0.08), steel)
		"dagger":
			s.box(_weapon, Vector3(0, 0, -0.02), Vector3(0.05, 0.05, 0.14), wood)
			s.box(_weapon, Vector3(0, 0, 0.06), Vector3(0.11, 0.04, 0.03), metal)
			s.box(_weapon, Vector3(0, 0, 0.24), Vector3(0.04, 0.02, 0.34), steel)
		"axe":
			s.box(_weapon, Vector3(0, 0, 0.22), Vector3(0.05, 0.05, 0.7), wood)
			s.box(_weapon, Vector3(0, -0.08, 0.5), Vector3(0.04, 0.24, 0.17), steel)
			s.box(_weapon, Vector3(0, -0.2, 0.5), Vector3(0.03, 0.03, 0.2), edge)
		"hammer":
			s.box(_weapon, Vector3(0, 0, 0.22), Vector3(0.05, 0.05, 0.7), wood)
			var head: String = _hex("prop_color", "4a4a50")
			s.box(_weapon, Vector3(0, 0, 0.56), Vector3(0.17, 0.26, 0.17), head)
		"staff":
			s.box(_weapon, Vector3(0, 0, 0.25), Vector3(0.05, 0.05, 1.7), wood)
			for end: float in [-0.56, 1.06]:
				s.box(_weapon, Vector3(0, 0, end), Vector3(0.065, 0.065, 0.08), metal)
		"fork":
			s.box(_weapon, Vector3(0, 0, 0.2), Vector3(0.05, 0.05, 1.6), wood)
			s.box(_weapon, Vector3(0, 0, 1.02), Vector3(0.24, 0.035, 0.04), steel)
			for prong: float in [-0.1, 0.0, 0.1]:
				s.box(_weapon, Vector3(prong, 0, 1.15), Vector3(0.03, 0.03, 0.24 if is_zero_approx(prong) else 0.2), steel)
			s.box(_weapon, Vector3(0, 0, 0.96), Vector3(0.08, 0.08, 0.05), tassel)
		"whip":
			# A handle, and the lash that trails from it.
			s.box(_weapon, Vector3(0, 0, 0.0), Vector3(0.05, 0.05, 0.2), wood)
			_lash.plait(_tone(_hex("prop_color", "3a2a22")))
		"throwing":
			s.box(_weapon, Vector3(0, 0, 0.07), Vector3(0.025, 0.025, 0.16), steel)
			s.box(_weapon, Vector3(0, 0, -0.03), Vector3(0.05, 0.05, 0.04), tassel)
	s.flush()
