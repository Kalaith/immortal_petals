extends RefCounted
## One surface per rank. The two UV coordinates name the joint and side in
## soldier.gdshader. Build the simpler version directly for distant formations.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const CompanyLook = preload("res://scripts/presentation/world/company_look.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
enum {BODY, HEAD, COAT, THIGH, SHIN, BOOT, SLEEVE, CUFF, HAND, SPEAR, BOW, SHIELD, STICK, PLUME}
const CLOTH := Color(1, 0, 0)
const TRIM := Color(0, 1, 0)
const PLATES := Color(0, 0, 1)
const IRON := Color("414353")
const EDGE := Color("85879a")
const GOLD := Color("c9a472")
const HAIR := Color("262130")
const BOOTS := Color("352935")
const SILK := Color("a53735")
const WOOD := Color("684032")

var parts := PartMesh.new()
var kind: int
var ours: bool
var far: bool
var folk: bool
var archer: bool
var skin: Color
var dark: Color
## Our soldiers' training, as it shows (company_look.gd).
var look: int
var worn: Dictionary


static func build(rank: int, ally: bool, plain: bool, taught: int = 1) -> ArrayMesh:
	var model := new()
	model.kind = rank
	model.ours = ally
	model.far = plain
	model.look = taught
	model.worn = CompanyLook.LOOKS[taught]
	model.folk = rank == Trooper.VILLAGER
	model.archer = rank == Trooper.ARCHER
	model.skin = Color("dcd6d6") if model.folk else Color("daaa89")
	model.dark = Color("746e7d") if model.folk else HAIR
	model.parts.fine = 0.34 if plain else 0.67
	model._coat()
	model._gear()
	model._head()
	for side: float in [-1.0, 1.0]:
		model._leg(side)
		model._arm(side)
	return model.parts.commit(false)


## Horizontal sections from top to bottom, each giving height, half width,
## half depth and optionally a forward offset.
func _shape(rows: Array, colour: Color, x: float = 0.0) -> void:
	var path: Array[Vector3] = []
	var sizes: Array[Vector2] = []
	for row: Array in rows:
		path.append(Vector3(x, row[0], row[3] if row.size() > 3 else 0.0))
		sizes.append(Vector2(row[1], row[2]))
	parts.tube(path, sizes, colour)


func _coat() -> void:
	var armoured: bool = not (ours or folk or archer)
	var jacket: Color = PLATES if armoured else (TRIM if ours else CLOTH)
	parts.mark = Vector2(BODY, 0)
	_shape([[1.405, .123, .104], [1.34, .236, .142], [1.21, .225, .155], [.946, .165, .12]], jacket)
	_shape([[1.025, .192, .146], [.916, .206, .16]], TRIM if not ours else BOOTS)
	if not far:
		_shape([[1.47, .066, .064], [1.36, .084, .075]], skin)
		_shape([[1.43, .094, .084], [1.37, .148, .12]], CLOTH if armoured else TRIM)
		# Crossing lapels sit over the top course of lamellar.
		for side: float in ([] if ours and worn.has("plate") else [-1.0, 1.0]):
			var lapel := Vector3(side * .094, 1.402, .055)
			parts.tube([lapel, Vector3(side * .075, 1.349, .128), Vector3(-side * .016, 1.257, .157)],
				[Vector2(.025, .015), Vector2(.028, .018), Vector2(.023, .011)],
				CLOTH if armoured or ours else TRIM)
		_shape([[1.002, .2, .155], [.96, .203, .16]], SILK if armoured else Color(worn.sash) if ours else CLOTH)
		parts.block(Vector3(0, .98, .157), Vector3(.091, .067, .018), GOLD)
		parts.block(Vector3(0, .98, .168), Vector3(.059, .041, .009), BOOTS)
		if ours and not worn.has("plate"):
			# A white blossom between the shoulder blades.
			for i in 5:
				var a: float = i * TAU / 5
				parts.ball(Vector3(sin(a) * .044, 1.215 + cos(a) * .044, -.155),
					Vector3(.022, .042, .009), CLOTH, 0, Vector3(0, 0, -a))
	if ours and worn.has("plate"):
		_breastplate()
	parts.mark = Vector2(COAT, 0)
	if armoured and not far:
		_shape([[.947, .187, .141], [.81, .234, .178], [.68, .274, .216, -.019]], PLATES)
		_shape([[.718, .238, .177, -.01], [.595, .283, .216, -.028]], CLOTH)
	else:
		_shape([[.962, .175, .127], [.77, .235, .175], [.595 if armoured else .525, .283, .216, -.028]], TRIM if ours else CLOTH)
	if not far:
		var hem: float = .595 if armoured else .525
		_shape([[hem + .03, .282, .215, -.027], [hem, .288, .22, -.028]], TRIM if not ours else CLOTH)
		parts.tube([Vector3(.12, .963, .12), Vector3(.168, .79, .15), Vector3(.22, .55, .15)],
			[Vector2(.03, .012), Vector2(.039, .014), Vector2(.047, .009)], SILK if armoured else TRIM)


## Worn over the coat from the third look on, rimmed above and below.
func _breastplate() -> void:
	var plate := Color(worn.plate)
	_shape([[1.385, .196, .134], [1.34, .25, .158], [1.28, .25, .17], [1.2, .237, .172], [1.04, .2, .153]], plate)
	if far:
		return
	var edge := Color(worn.edge)
	_shape([[1.064, .208, .161], [1.03, .206, .16]], edge)
	for i in 5:
		var a: float = i * TAU / 5
		parts.ball(Vector3(sin(a) * .044, 1.215 + cos(a) * .044, -.174), Vector3(.022, .042, .009), TRIM, 0, Vector3(0, 0, -a))


## A band about the brow, and for the finished soldier a tall white crest.
func _headband() -> void:
	if not far:
		_shape([[1.614, .131, .147, -.021], [1.58, .133, .152, -.021]], Color(worn.edge))
	if look < 3:
		return
	parts.mark = Vector2(PLUME, 0)
	parts.tube([Vector3(0, 1.74, -.05), Vector3(0, 1.93, -.1), Vector3(.02, 1.92, -.24), Vector3(.05, 1.76, -.36)],
		[.025, .055, .05, .005], Color(worn.cloth))


func _head() -> void:
	parts.mark = Vector2(HEAD, 0)
	if far:
		_shape([[1.635, .12, .12], [1.438, .079, .087, .023]], skin)
	else:
		parts.fine = .84
		_shape([[1.629, .096, .102], [1.548, .108, .118], [1.486, .091, .101, .015],
			[1.433, .051, .06, .049]], skin)
		for s: float in [-1.0, 1.0]:
			parts.ball(Vector3(s * .102, 1.514, -.002), Vector3(.019, .034, .021), skin)
			parts.block(Vector3(s * .043, 1.533, .112), Vector3(.042, .012, .009), Color("fff1df"), 0, Vector3(0, s * .39, s * .1))
			parts.block(Vector3(s * .042, 1.534, .117), Vector3(.016, .014, .008), HAIR, 0, Vector3(0, s * .39, 0))
			parts.block(Vector3(s * .043, 1.54, .116), Vector3(.047, .006, .009), HAIR, 0, Vector3(0, s * .39, s * .1))
			parts.block(Vector3(s * .045, 1.553, .112), Vector3(.059, .008, .01), dark, 0, Vector3(0, s * .4, s * .23))
			parts.rod(Vector3(s * .094, 1.582, .059), Vector3(s * .092, 1.479, .059), .022, dark, 0, .006)
		parts.rod(Vector3(0, 1.499, .12), Vector3(0, 1.539, .111), .014, skin.darkened(.1), 0, .006)
		parts.block(Vector3(0, 1.473, .115), Vector3(.044, .006, .006), Color("784638"))
		parts.fine = .67
	if ours or folk or archer:
		_shape([[1.696, .052, .056, -.034], [1.628, .121, .126, -.012], [1.571, .123, .13, -.009]], dark)
		if not far:
			parts.ball(Vector3(0, 1.545, -.068), Vector3(.116, .14, .082), dark)
		if archer and not ours:
			_shape([[1.767, .04, .04], [1.66, .164, .164], [1.592, .275, .275]], Color("b88a51"))
			_shape([[1.604, .268, .268], [1.585, .276, .276]], WOOD)
		else:
			parts.ball(Vector3(0, 1.726, -.055), Vector3(.065, .07, .067), dark)
			parts.rod(Vector3(0, 1.675, -.051), Vector3(0, 1.703, -.051), .058, GOLD)
		if ours and look >= 2:
			_headband()
		return
	# A flared neck guard beneath a domed iron cap.
	_shape([[1.61, .124, .094, -.051], [1.43, .152, .098, -.076]], IRON)
	_shape([[1.719, .046, .054], [1.673, .112, .117], [1.585, .138, .146]], IRON)
	_shape([[1.601, .14, .145], [1.574, .153, .165, .009]], EDGE)
	if not far:
		for s: float in [-1.0, 1.0]:
			parts.tube([Vector3(s * .115, 1.585, .038), Vector3(s * .122, 1.469, .014)],
				[Vector2(.022, .052), Vector2(.019, .041)], IRON)
		parts.block(Vector3(0, 1.596, .17), Vector3(.041, .041, .012), GOLD, 0, Vector3(0, 0, PI / 4))
		parts.rod(Vector3(0, 1.71, 0), Vector3(0, 1.765, 0), .039, GOLD, 0, .027)
	parts.mark = Vector2(PLUME, 0)
	parts.tube([Vector3(0, 1.722, 0), Vector3(0, 1.817, -.077), Vector3(.037, 1.79, -.208),
		Vector3(.079, 1.677, -.312)], [.022, .052, .041, .004], SILK)


func _leg(side: float) -> void:
	var x: float = side * .137
	parts.mark = Vector2(THIGH, side)
	if far:
		parts.rod(Vector3(side * .105, .78, 0), Vector3(x, .403, 0), .111, dark, 0, .081)
		parts.mark = Vector2(SHIN, side)
		parts.rod(Vector3(x, .501, 0), Vector3(x, .055, 0), .086, BOOTS, 0, .052)
		parts.mark = Vector2(BOOT, side)
		parts.block(Vector3(x, .063, .049), Vector3(.132, .12, .241), BOOTS)
		return
	parts.tube([Vector3(side * .098, .862, 0), Vector3(x, .56, 0), Vector3(x, .417, 0)],
		[.084, Vector2(.103, .115), .073], dark if folk else Color("413848"))
	parts.mark = Vector2(SHIN, side)
	_shape([[.502, .074, .076], [.369, .08, .084], [.066, .051, .059]], BOOTS, x)
	_shape([[.421, .083, .087], [.377, .087, .091]], TRIM, x)
	_shape([[.176, .064, .074], [.148, .062, .07]], WOOD, x)
	parts.mark = Vector2(BOOT, side)
	_shape([[.123, .052, .078, .014], [.063, .072, .141, .05], [.003, .074, .143, .052]], BOOTS, x)


func _arm(side: float) -> void:
	var x: float = .29 * side
	parts.mark = Vector2(SLEEVE, side)
	parts.tube([Vector3(side * .196, 1.347, 0), Vector3(x, 1.171, 0), Vector3(x, 1.022, 0)],
		[.085, .09, .071], CLOTH if not ours else HAIR)
	if not (folk or (archer and not ours) or (ours and look == 0)):
		parts.tube([Vector3(.168 * side, 1.377, 0), Vector3(.231 * side, 1.338, 0),
			Vector3(.286 * side, 1.234, 0)], [Vector2(.04, .087), Vector2(.094, .136), Vector2(.099, .128)],
			(Color(worn.plate) if worn.has("plate") else TRIM) if ours else Color("535469"))
		if not far:
			parts.tube([Vector3(.282 * side, 1.251, 0), Vector3(.291 * side, 1.227, 0)],
				[Vector2(.103, .135), Vector2(.102, .132)], Color(worn.get("edge", worn.cloth)) if ours else EDGE)
	parts.mark = Vector2(CUFF, side)
	if far:
		parts.rod(Vector3(x, 1.116, 0), Vector3(x, .814, 0), .067, BOOTS, 0, .044)
	else:
		_shape([[1.124, .063, .064], [.812, .039, .042]], HAIR if ours else (CLOTH if folk else skin), x)
		_shape([[1.008, .062, .066], [.84, .045, .049]], BOOTS, x)
		_shape([[.885, .052, .055], [.862, .05, .054]], GOLD, x)
	parts.mark = Vector2(HAND, side)
	if far:
		parts.block(Vector3(x, .8, 0), Vector3(.09, .11, .1), skin)
	else:
		_shape([[.854, .04, .039], [.797, .052, .061], [.746, .039, .046]], skin, x)
		parts.ball(Vector3(x - side * .038, .814, .027), Vector3(.023, .037, .026), skin)
	if kind == Trooper.DRUMMER:
		parts.mark = Vector2(STICK, side)
		parts.rod(Vector3(x, .8, -.067), Vector3(x, .8, .34), .018, WOOD)
		parts.ball(Vector3(x, .8, .355), Vector3.ONE * .052, SILK)
	elif side < 0 and not archer and not folk:
		parts.mark = Vector2(SPEAR, side)
		parts.rod(Vector3(x, .8, -.62), Vector3(x, .8, 1.08), .017, WOOD)
		parts.rod(Vector3(x, .8, 1.015), Vector3(x, .8, 1.11), .024, GOLD)
		parts.tube([Vector3(x, .8, 1.1), Vector3(x, .8, 1.184), Vector3(x, .8, 1.42)],
			[.016, Vector2(.02, .055), .002], Color("d1deed"))
		if not far:
			parts.rod(Vector3(x, .8, 1.043), Vector3(x, .776, .89), .024, SILK, 0, .047)
	elif side > 0 and archer:
		parts.mark = Vector2(BOW, side)
		var arc: Array[Vector3] = []
		var radii: Array[float] = []
		for i in 9:
			var t: float = (i - 4) * .25
			arc.append(Vector3(x, .8 + .62 * t, -.22 * t * t))
			radii.append(.022 - absf(t) * .012)
		parts.tube(arc, radii, WOOD)
		if not far:
			parts.rod(arc.front(), arc.back(), .003, GOLD)


func _gear() -> void:
	parts.mark = Vector2(BODY, 0)
	if kind == Trooper.SHIELD:
		parts.mark = Vector2(SHIELD, 1)
		# A door of a shield, held square before the body.
		# Ours is blue with a pale rim and the sect's blossom, held clear of the hand.
		var clear: float = 0.06 if ours else 0.0
		parts.block(Vector3(0.1, 0.84, 0.36 + clear), Vector3(0.74, 1.36, 0.06), CLOTH if ours else TRIM)
		parts.block(Vector3(0.1, 0.84, 0.385 + clear), Vector3(0.62, 1.24, 0.05), TRIM if ours else CLOTH)
		if ours:
			for i in 5:
				var a: float = i * TAU / 5
				parts.ball(Vector3(0.1 + sin(a) * 0.13, 0.9 + cos(a) * 0.13, 0.415 + clear), Vector3(0.065, 0.12, 0.02), CLOTH, 0, Vector3(0, 0, -a))
			return
		parts.ball(Vector3(0.1, 0.92, 0.42), Vector3(0.13, 0.13, 0.06), Color("d8dfe6"))
		for high: float in [0.42, 1.3]:
			parts.block(Vector3(0.1, high, 0.41), Vector3(0.62, 0.07, 0.03), Color("d8dfe6"))
	elif archer and ours:
		# A quiver across the back, pale feathers over the shoulder.
		parts.rod(Vector3(-0.13, 1.0, -0.2), Vector3(0.15, 1.42, -0.2), 0.06, WOOD)
		for step in 3:
			parts.rod(Vector3(0.12 + step * 0.03, 1.4, -0.2), Vector3(0.19 + step * 0.035, 1.58, -0.2 + step * 0.02), 0.022, CLOTH)
	elif kind == Trooper.DRUMMER:
		# A tall drum on a frame at the back, over the head.
		for side: float in [-0.34, 0.34]:
			parts.rod(Vector3(side, 0.7, -0.3), Vector3(side, 2.75, -0.3), 0.035, dark)
		parts.rod(Vector3(-0.42, 2.75, -0.3), Vector3(0.42, 2.75, -0.3), 0.045, TRIM)
		for layer: Array in [[0.5, 0.56, Color("8f2a22")], [0.42, 0.62, Color("e2cd9f")]]:
			var barrel := CylinderMesh.new()
			barrel.top_radius = layer[0]
			barrel.bottom_radius = layer[0]
			barrel.height = layer[1]
			barrel.radial_segments = 8 if far else 14
			barrel.rings = 0
			parts.add(barrel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.22, -0.3)), layer[2])
