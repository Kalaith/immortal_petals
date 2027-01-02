extends RefCounted
## How a figure holds itself: each pose turns some bones, in degrees, and the
## rest hang straight. Figures face +Z, so a negative X turn lifts an arm or
## leg forward, and a positive Y turn on a raised arm sweeps it to her left.
## Attacks are a wind-up and a strike; figure.gd blends between them.

const IDLE: Dictionary = {
	"axe": {"leg_l": Vector3(-6,0,10), "leg_r": Vector3(6,0,-10), "torso": Vector3(3,-8,0)},
	"jian": {"arm_r": Vector3(10, 0, -12), "fore_r": Vector3(-18, 0, 0), "hand_r": Vector3(140, 0, 0), "arm_l": Vector3(-28, -30, 8), "fore_l": Vector3(-70, -30, 0)},
	"glaive": {"arm_r": Vector3(-22, -20, -14), "fore_r": Vector3(-62, 0, 0), "hand_r": Vector3(-4, 0, 0), "arm_l": Vector3(8, 0, 14), "fore_l": Vector3(-25, 0, 0)},
	"fans": {"arm_r": Vector3(-30, 0, -14), "fore_r": Vector3(-95, 35, 0), "hand_r": Vector3(30, 0, 0), "arm_l": Vector3(6, 0, 14), "fore_l": Vector3(-30, 0, 0), "hand_l": Vector3(100, 0, 0)},
	# Laid back over her shoulder, edge to the sky.
	"greatsabre": {"arm_r": Vector3(-28, 0, -20), "fore_r": Vector3(-112, 0, 0), "hand_r": Vector3(0, 0, 0), "arm_l": Vector3(6, 0, 16), "fore_l": Vector3(-24, 0, 0)},
	"sabre": {"arm_r": Vector3(5, 0, -22), "fore_r": Vector3(-35, 0, 0), "hand_r": Vector3(50, 0, 0), "arm_l": Vector3(5, 0, 22), "fore_l": Vector3(-35, 0, 0)},
	"abacus": {"arm_r": Vector3(5, 0, -22), "fore_r": Vector3(-35, 0, 0), "hand_r": Vector3(50, 0, 0), "arm_l": Vector3(5, 0, 22), "fore_l": Vector3(-35, 0, 0)},
	"bell": {"arm_r": Vector3(-22, -10, -14), "fore_r": Vector3(-62, 0, 0), "hand_r": Vector3(-4, 0, 0), "arm_l": Vector3(-20, 0, 10), "fore_l": Vector3(-90, -40, 0)},
	"bow": {"arm_r": Vector3(6, 0, -10), "fore_r": Vector3(-22, 0, 0), "arm_l": Vector3(-14, 0, 16), "fore_l": Vector3(-40, 0, 0), "hand_l": Vector3(0, 0, 0)},
	"none": {"arm_r": Vector3(-20, 20, -6), "fore_r": Vector3(-75, 50, 0), "arm_l": Vector3(-20, -20, 6), "fore_l": Vector3(-75, -50, 0)},
}
const RUN: Dictionary = {
	"bow": {"arm_r": Vector3(30, 0, -14), "fore_r": Vector3(-60, 0, 0), "arm_l": Vector3(10, 0, 18), "fore_l": Vector3(-50, 0, 0)},
	"jian": {"arm_r": Vector3(42, 0, -18), "fore_r": Vector3(-10, 0, 0), "hand_r": Vector3(120, 0, 0), "arm_l": Vector3(0, 0, 16), "fore_l": Vector3(-72, 0, 0)},
	"glaive": {"arm_r": Vector3(30, 0, -22), "fore_r": Vector3(-25, 0, 0), "hand_r": Vector3(165, 0, 0), "arm_l": Vector3(-25, 0, 14), "fore_l": Vector3(-60, 0, 0)},
	"greatsabre": {"arm_r": Vector3(36, 0, -24), "fore_r": Vector3(-14, 0, 0), "hand_r": Vector3(128, 0, 0), "arm_l": Vector3(-30, 0, 16), "fore_l": Vector3(-64, 0, 0)},
	"fans": {"arm_r": Vector3(46, 0, -26), "fore_r": Vector3(-8, 0, 0), "hand_r": Vector3(90, 0, 0), "arm_l": Vector3(46, 0, 26), "fore_l": Vector3(-8, 0, 0), "hand_l": Vector3(90, 0, 0)},
}
## Laid forward over the ground, sleeves and weapon streaming behind.
const LIGHT: Dictionary = {"torso": Vector3(26, 0, 0), "head": Vector3(-16, 0, 0), "arm_r": Vector3(62, 0, -20), "fore_r": Vector3(-6, 0, 0), "hand_r": Vector3(112, 0, 0), "arm_l": Vector3(62, 0, 20), "fore_l": Vector3(-6, 0, 0)}
const WINDUP: Dictionary = {
	"draw": {"torso": Vector3(0, -55, 0), "head": Vector3(0, 50, 0), "arm_l": Vector3(-88, 50, 0), "fore_l": Vector3(0, 0, 0), "arm_r": Vector3(-82, -40, 0), "fore_r": Vector3(-132, 20, 0), "leg_l": Vector3(-16, 0, 0), "leg_r": Vector3(14, 0, 0)},
	"slash_r": {"torso": Vector3(0, -38, 0), "arm_r": Vector3(-75, -95, 0), "fore_r": Vector3(-35, 0, 0), "hand_r": Vector3(50, 0, 0), "arm_l": Vector3(-40, 0, 20), "fore_l": Vector3(-50, 0, 0)},
	"slash_l": {"torso": Vector3(0, 42, 0), "arm_r": Vector3(-80, 75, 0), "fore_r": Vector3(-50, 40, 0), "hand_r": Vector3(50, 0, 0), "arm_l": Vector3(20, 0, 35), "fore_l": Vector3(-30, 0, 0)},
	"thrust": {"torso": Vector3(5, -45, 0), "arm_r": Vector3(38, 0, -10), "fore_r": Vector3(-115, 0, 0), "hand_r": Vector3(75, 0, 0), "arm_l": Vector3(-85, 20, 0), "leg_r": Vector3(15, 0, 0), "leg_l": Vector3(-25, 0, 0)},
	"spin": {"torso": Vector3(0, -35, 0), "arm_r": Vector3(-70, -80, 0), "fore_r": Vector3(-20, 0, 0), "hand_r": Vector3(85, 0, 0), "arm_l": Vector3(-60, 60, 0), "fore_l": Vector3(-20, 0, 0), "hand_l": Vector3(85, 0, 0)},
	"rise": {"torso": Vector3(20, -25, 0), "arm_r": Vector3(25, -30, -10), "fore_r": Vector3(-10, 0, 0), "hand_r": Vector3(80, 0, 0), "arm_l": Vector3(20, 0, 25)},
	"overhead": {"torso": Vector3(-16, 0, 0), "arm_r": Vector3(-185, 0, -8), "fore_r": Vector3(-35, 0, 0), "hand_r": Vector3(60, 0, 0), "arm_l": Vector3(-180, 0, 8), "fore_l": Vector3(-35, 0, 0)},
	"cast": {"torso": Vector3(10, 0, 0), "arm_r": Vector3(-65, 25, 0), "fore_r": Vector3(-95, 20, 0), "hand_r": Vector3(0, 0, 0), "arm_l": Vector3(-65, -25, 0), "fore_l": Vector3(-95, -20, 0)},
	"fans": {"torso": Vector3(8, 0, 0), "arm_r": Vector3(-70, 55, 0), "fore_r": Vector3(-60, 0, 0), "hand_r": Vector3(60, 0, 0), "arm_l": Vector3(-70, -55, 0), "fore_l": Vector3(-60, 0, 0), "hand_l": Vector3(60, 0, 0)},
}
const STRIKE: Dictionary = {
	"draw": {"torso": Vector3(0, -62, 0), "head": Vector3(0, 56, 0), "arm_l": Vector3(-88, 56, 0), "fore_l": Vector3(0, 0, 0), "arm_r": Vector3(-78, -85, 0), "fore_r": Vector3(-60, 0, 0), "leg_l": Vector3(-16, 0, 0), "leg_r": Vector3(14, 0, 0)},
	"slash_r": {"torso": Vector3(8, 42, 0), "arm_r": Vector3(-78, 55, 0), "fore_r": Vector3(-8, 0, 0), "hand_r": Vector3(88, 0, 0), "arm_l": Vector3(30, 0, 35), "fore_l": Vector3(-30, 0, 0), "leg_l": Vector3(-25, 0, 0), "leg_r": Vector3(20, 0, 0)},
	"slash_l": {"torso": Vector3(8, -40, 0), "arm_r": Vector3(-78, -75, 0), "fore_r": Vector3(-5, 0, 0), "hand_r": Vector3(88, 0, 0), "arm_l": Vector3(-35, 0, 25), "fore_l": Vector3(-60, 0, 0), "leg_r": Vector3(-25, 0, 0), "leg_l": Vector3(20, 0, 0)},
	"thrust": {"torso": Vector3(16, 40, 0), "arm_r": Vector3(-92, 0, 0), "fore_r": Vector3(0, 0, 0), "hand_r": Vector3(90, 0, 0), "arm_l": Vector3(45, 0, 30), "leg_r": Vector3(-42, 0, 0), "shin_r": Vector3(35, 0, 0), "leg_l": Vector3(38, 0, 0)},
	"spin": {"torso": Vector3(5, 20, 0), "arm_r": Vector3(-82, -60, 0), "fore_r": Vector3(0, 0, 0), "hand_r": Vector3(90, 0, 0), "arm_l": Vector3(-82, 60, 0), "fore_l": Vector3(0, 0, 0), "hand_l": Vector3(90, 0, 0), "leg_l": Vector3(-30, 0, 0), "shin_l": Vector3(50, 0, 0)},
	"rise": {"torso": Vector3(-14, 20, 0), "arm_r": Vector3(-158, 10, 0), "fore_r": Vector3(0, 0, 0), "hand_r": Vector3(90, 0, 0), "arm_l": Vector3(25, 0, 35), "leg_l": Vector3(-35, 0, 0), "shin_l": Vector3(60, 0, 0)},
	"overhead": {"torso": Vector3(32, 0, 0), "arm_r": Vector3(-62, 8, 0), "fore_r": Vector3(0, 0, 0), "hand_r": Vector3(85, 0, 0), "arm_l": Vector3(-62, -8, 0), "fore_l": Vector3(0, 0, 0), "leg_r": Vector3(-35, 0, 0), "shin_r": Vector3(35, 0, 0), "leg_l": Vector3(25, 0, 0)},
	"cast": {"torso": Vector3(-10, 0, 0), "head": Vector3(-12, 0, 0), "arm_r": Vector3(-150, -35, 0), "fore_r": Vector3(-10, 0, 0), "hand_r": Vector3(80, 0, 0), "arm_l": Vector3(-150, 35, 0), "fore_l": Vector3(-10, 0, 0), "leg_l": Vector3(-30, 0, 0), "shin_l": Vector3(55, 0, 0)},
	"fans": {"torso": Vector3(-6, 0, 0), "arm_r": Vector3(-82, -62, 0), "fore_r": Vector3(0, 0, 0), "hand_r": Vector3(80, 0, 0), "arm_l": Vector3(-82, 62, 0), "fore_l": Vector3(0, 0, 0), "hand_l": Vector3(80, 0, 0)},
}
const DODGE: Dictionary = {"torso": Vector3(38, 0, 0), "arm_r": Vector3(55, 0, -30), "hand_r": Vector3(110, 0, 0), "arm_l": Vector3(55, 0, 30), "leg_r": Vector3(-45, 0, 0), "shin_r": Vector3(80, 0, 0), "leg_l": Vector3(35, 0, 0)}
const HURT: Dictionary = {"torso": Vector3(-22, 15, 0), "head": Vector3(-15, 0, 0), "arm_r": Vector3(-35, 0, -45), "hand_r": Vector3(60, 0, 0), "arm_l": Vector3(-35, 0, 45), "fore_l": Vector3(-40, 0, 0), "leg_l": Vector3(20, 0, 0)}
const STUNNED: Dictionary = {"torso": Vector3(34, 0, 0), "head": Vector3(24, 0, 0), "arm_r": Vector3(-30, 0, -6), "hand_r": Vector3(70, 0, 0), "arm_l": Vector3(-30, 0, 6), "leg_r": Vector3(-18, 0, 0), "shin_r": Vector3(40, 0, 0)}
const KNEEL: Dictionary = {"torso": Vector3(18, 0, 0), "head": Vector3(22, 0, 0), "arm_r": Vector3(-35, 10, 0), "hand_r": Vector3(75, 0, 0), "arm_l": Vector3(-45, -10, 0), "fore_l": Vector3(-50, 0, 0), "leg_r": Vector3(-85, 0, 0), "shin_r": Vector3(90, 0, 0), "leg_l": Vector3(5, 0, 0), "shin_l": Vector3(85, 0, 0)}
const SIT: Dictionary = {"arm_r": Vector3(-28, 0, -14), "fore_r": Vector3(-42, 20, 0), "hand_r": Vector3(90, 0, 0), "arm_l": Vector3(-28, 0, 14), "fore_l": Vector3(-42, -20, 0), "leg_r": Vector3(-82, -48, 0), "shin_r": Vector3(118, 0, 0), "leg_l": Vector3(-82, 48, 0), "shin_l": Vector3(118, 0, 0)}
const CHAIR: Dictionary = {"arm_r": Vector3(-22, 0, -8), "fore_r": Vector3(-52, 22, 0), "arm_l": Vector3(-22, 0, 8), "fore_l": Vector3(-52, -22, 0), "leg_r": Vector3(-86, -5, 0), "shin_r": Vector3(86, 0, 0), "leg_l": Vector3(-86, 5, 0), "shin_l": Vector3(86, 0, 0)}
const TALK: Dictionary = {"arm_r": Vector3(-25, 20, -6), "fore_r": Vector3(-95, 35, 0), "hand_r": Vector3(120, 0, 0), "arm_l": Vector3(-25, -20, 6), "fore_l": Vector3(-80, -45, 0)}


static func idle(weapon: String) -> Dictionary:
	weapon = "glaive" if weapon in ["staff", "brush"] else "greatsabre" if weapon == "hammer" else weapon
	return IDLE.get(weapon, IDLE.none)


static func run(weapon: String) -> Dictionary:
	weapon = "glaive" if weapon in ["staff", "brush"] else "greatsabre" if weapon == "hammer" else weapon
	return RUN.get(weapon, RUN.jian)


## Work, as two poses gone between every `beat` seconds; the second is held
## from `at` (a share of the beat) on. `rate` is how fast each is taken up.
const TASK: Dictionary = {
	"sweep": {"beat": 1.6, "at": 0.5, "rate": [5.0, 5.0],
		"a": {"torso": Vector3(18, -24, 0), "arm_r": Vector3(-30, -10, -8), "fore_r": Vector3(-45, 10, 0), "hand_r": Vector3(125, 0, 0), "arm_l": Vector3(-45, -25, 0), "fore_l": Vector3(-45, -20, 0)},
		"b": {"torso": Vector3(18, 26, 0), "arm_r": Vector3(-38, 5, -8), "fore_r": Vector3(-40, 10, 0), "hand_r": Vector3(128, 0, 0), "arm_l": Vector3(-38, -25, 0), "fore_l": Vector3(-50, -20, 0)}},
	"rake": {"beat": 2.6, "at": 0.4, "rate": [5.0, 2.6],
		"a": {"torso": Vector3(20, 8, 0), "arm_r": Vector3(-62, 0, -6), "fore_r": Vector3(-15, 0, 0), "hand_r": Vector3(98, 0, 0), "arm_l": Vector3(-50, -25, 0), "fore_l": Vector3(-35, -20, 0), "leg_l": Vector3(-16, 0, 0)},
		"b": {"torso": Vector3(8, -12, 0), "arm_r": Vector3(-14, 0, -8), "fore_r": Vector3(-70, 0, 0), "hand_r": Vector3(118, 0, 0), "arm_l": Vector3(-20, -25, 0), "fore_l": Vector3(-70, -20, 0), "leg_l": Vector3(-16, 0, 0)}},
	"hammer": {"beat": 1.15, "at": 0.62, "rate": [7.0, 30.0],
		"a": {"torso": Vector3(-4, -14, 0), "arm_r": Vector3(-135, 0, -10), "fore_r": Vector3(-60, 0, 0), "hand_r": Vector3(40, 0, 0), "arm_l": Vector3(-35, -10, 0), "fore_l": Vector3(-40, -10, 0), "leg_l": Vector3(-14, 0, 0)},
		"b": {"torso": Vector3(24, 10, 0), "arm_r": Vector3(-52, 0, -6), "fore_r": Vector3(-22, 0, 0), "hand_r": Vector3(66, 0, 0), "arm_l": Vector3(-50, -10, 0), "fore_l": Vector3(-35, -10, 0), "leg_l": Vector3(-14, 0, 0)}},
	"stir": {"beat": 2.4, "at": 0.5, "rate": [2.6, 2.6],
		"a": {"torso": Vector3(10, -14, 0), "arm_r": Vector3(-98, -14, 0), "fore_r": Vector3(-22, 0, 0), "hand_r": Vector3(135, 0, 0), "arm_l": Vector3(-88, -14, 0), "fore_l": Vector3(-40, -20, 0)},
		"b": {"torso": Vector3(14, 14, 0), "arm_r": Vector3(-90, 20, 0), "fore_r": Vector3(-34, 0, 0), "hand_r": Vector3(135, 0, 0), "arm_l": Vector3(-94, 6, 0), "fore_l": Vector3(-25, -20, 0)}},
	"offer": {"beat": 4.0, "at": 0.55, "rate": [3.5, 3.5],
		"a": {"arm_r": Vector3(-48, 20, 0), "fore_r": Vector3(-72, 34, 0), "hand_r": Vector3(35, 0, 0), "arm_l": Vector3(-48, -20, 0), "fore_l": Vector3(-72, -34, 0)},
		"b": {"torso": Vector3(30, 0, 0), "head": Vector3(12, 0, 0), "arm_r": Vector3(-54, 20, 0), "fore_r": Vector3(-72, 34, 0), "hand_r": Vector3(25, 0, 0), "arm_l": Vector3(-54, -20, 0), "fore_l": Vector3(-72, -34, 0)}},
	"feed": {"beat": 2.8, "at": 0.62, "rate": [5.0, 12.0],
		"a": {"head": Vector3(10, 0, 0), "arm_r": Vector3(-30, 10, 0), "fore_r": Vector3(-75, 40, 0), "arm_l": Vector3(-22, -12, 4), "fore_l": Vector3(-72, -25, 0)},
		"b": {"torso": Vector3(8, 16, 0), "head": Vector3(12, 0, 0), "arm_r": Vector3(-72, -22, 0), "fore_r": Vector3(-8, 0, 0), "arm_l": Vector3(-22, -12, 4), "fore_l": Vector3(-72, -25, 0)}},
	"light": {"beat": 3.2, "at": 0.5, "rate": [3.0, 3.0],
		"a": {"torso": Vector3(-5, 0, 0), "head": Vector3(-22, 0, 0), "arm_r": Vector3(-72, 8, 0), "fore_r": Vector3(-30, 0, 0), "hand_r": Vector3(38, 0, 0), "arm_l": Vector3(-88, -18, 0), "fore_l": Vector3(-40, -15, 0)},
		"b": {"torso": Vector3(-8, 0, 0), "head": Vector3(-25, 0, 0), "arm_r": Vector3(-88, 8, 0), "fore_r": Vector3(-20, 0, 0), "hand_r": Vector3(40, 0, 0), "arm_l": Vector3(-102, -18, 0), "fore_l": Vector3(-30, -15, 0)}},
	"read": {"beat": 6.0, "at": 0.6, "rate": [2.5, 2.5],
		"a": {"head": Vector3(20, 8, 0), "arm_r": Vector3(-28, -4, -4), "fore_r": Vector3(-72, 14, 0), "arm_l": Vector3(-28, 4, 4), "fore_l": Vector3(-72, -14, 0)},
		"b": {"head": Vector3(20, -10, 0), "arm_r": Vector3(-28, -4, -4), "fore_r": Vector3(-72, 14, 0), "arm_l": Vector3(-28, 4, 4), "fore_l": Vector3(-72, -14, 0)}},
	"serve": {"beat": 4.5, "at": 0.65, "rate": [3.5, 3.5],
		"a": {"arm_r": Vector3(-20, -6, -6), "fore_r": Vector3(-68, 10, 0), "arm_l": Vector3(-20, 6, 6), "fore_l": Vector3(-68, -10, 0)},
		"b": {"torso": Vector3(16, 0, 0), "head": Vector3(6, 0, 0), "arm_r": Vector3(-30, -6, -6), "fore_r": Vector3(-68, 10, 0), "arm_l": Vector3(-30, 6, 6), "fore_l": Vector3(-68, -10, 0)}},
}
## Bowing over a fist before and after a bout, and turning a blow aside.
const BOW: Dictionary = {"torso": Vector3(28, 0, 0), "head": Vector3(10, 0, 0), "arm_r": Vector3(-50, 24, 0), "fore_r": Vector3(-70, 42, 0), "hand_r": Vector3(150, 0, 0), "arm_l": Vector3(-50, -24, 0), "fore_l": Vector3(-70, -42, 0)}
const PARRY: Dictionary = {"torso": Vector3(-8, 24, 0), "arm_r": Vector3(-88, 30, 0), "fore_r": Vector3(-50, 30, 0), "hand_r": Vector3(40, 0, 0), "arm_l": Vector3(20, 0, 30), "fore_l": Vector3(-40, 0, 0), "leg_r": Vector3(18, 0, 0), "leg_l": Vector3(-18, 0, 0), "shin_r": Vector3(14, 0, 0)}


## How a tool is carried on the way to work.
static func carry(task: String) -> Dictionary:
	return IDLE.glaive if task in ["sweep", "rake", "light"] else TASK[task].a if task in ["read", "serve", "feed", "offer"] else IDLE.none
