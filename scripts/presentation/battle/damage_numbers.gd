extends RefCounted
## What her blows did, floating over whoever they struck. A sweep can strike
## dozens at once, so the crowd's numbers are small, faint and brief, never
## land on one another and stop at a limit; an officer's are larger, and a
## quick chain on one officer fans out instead of piling up.
const FloatText = preload("res://addons/hatchery/fx/float_text.gd")

const CROWD_LIMIT: int = 12
## Screen room a soldier's number keeps to itself.
const CROWD_ROOM := Vector2(58, 26)
const CROWD_COLOUR := Color(1.0, 0.96, 0.9, 0.78)
const OFFICER_COLOUR := Color("fff6e6")
const MEND_COLOUR := Color("a8e6b0")
const BIG_COLOUR := Color("ffe08a")
## Metres to the side of each number in a chain on one officer.
const FAN: Array[float] = [0.0, 0.7, -0.7]

## Turning them off also clears those in the air.
var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			crowd.clear()
			officers.clear()
var crowd := FloatText.new()
var officers := FloatText.new()
var _chain: int = 0


## `to_screen` maps a spot on the field to just above a head there.
func _init(font: Font, to_screen: Callable) -> void:
	for one: FloatText in [crowd, officers]:
		one.font = font
		one.to_screen = to_screen
		one.outline_color = Color(0.05, 0.04, 0.08, 0.8)
	crowd.font_size = 21
	crowd.outline_size = 5
	crowd.life = 0.55
	crowd.fade = 0.3
	crowd.rise = 48.0
	officers.font_size = 30
	officers.outline_size = 8
	officers.life = 0.8
	officers.fade = 0.4
	officers.rise = 70.0


func strike_soldier(at: Vector2, amount: float) -> void:
	if not enabled or roundi(amount) <= 0 or crowd.items.size() >= CROWD_LIMIT:
		return
	var spot: Vector2 = crowd.to_screen.call(at)
	for item in crowd.items:
		var gap: Vector2 = (crowd.to_screen.call(item.at) - Vector2(0, item.age * crowd.rise) - spot).abs()
		if gap.x < CROWD_ROOM.x and gap.y < CROWD_ROOM.y:
			return
	crowd.add(at, str(roundi(amount)), CROWD_COLOUR)


## `aside` is the camera's right along the field.
func strike_officer(at: Vector2, amount: float, big: bool, aside: Vector2) -> void:
	if not enabled or roundi(amount) <= 0:
		return
	_chain = 0 if officers.is_empty() else (_chain + 1) % FAN.size()
	officers.add(at + aside * FAN[_chain], str(roundi(amount)), BIG_COLOUR if big else OFFICER_COLOUR)


## Health she got back from a jar of medicine.
func mend(at: Vector2, amount: float) -> void:
	if enabled and roundi(amount) > 0:
		officers.add(at, "+%d" % roundi(amount), MEND_COLOUR)


func step(delta: float) -> void:
	crowd.step(delta)
	officers.step(delta)


func draw(canvas: CanvasItem) -> void:
	crowd.draw(canvas)
	officers.draw(canvas)
