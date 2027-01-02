extends RefCounted
## How legs carry a figure over the ground. Each gait is one full stride in
## sixteen moments, from the right foot's landing to its next: the thigh's swing
## forward, the knee's fold and the foot's tip toe-down, in degrees from a leg
## hanging straight. While a foot is down it moves back exactly as fast as she
## moves on, so it stays where it was put; change LENGTH and the landing angles
## together. The left leg is half a stride behind.

## Metres covered in one stride.
const LENGTH: Dictionary = {"walk": 1.4, "run": 2.8, "light": 3.8}
## Metres a second from which she runs.
const RUNS: float = 3.2

const THIGH: Dictionary = {
	"walk": [25.4, 20.0, 24.6, 24.6, 16.2, 7.5, -2.6, -14.7, -20.4, -26.7, -23.6, -3.9, 11.9, 21.9, 29.5, 30.7],
	"run": [31.4, 31.2, 18.5, 0.5, -25.9, -29.2, -14.4, -1.6, 10.0, 23.4, 37.7, 49.1, 55.0, 55.3, 50.2, 39.4],
	"light": [33.3, 31.7, 12.2, -24.9, -39.0, -24.1, -14.8, -7.6, 5.4, 25.4, 45.8, 60.4, 67.0, 65.5, 56.3, 40.5],
}
const KNEE: Dictionary = {
	"walk": [3.6, 6.0, 22.1, 34.6, 30.6, 25.9, 18.0, 5.1, 3.7, 3.0, 14.1, 52.2, 66.4, 54.5, 34.0, 15.8],
	"run": [31.0, 54.7, 56.3, 42.6, 8.0, 14.0, 53.7, 83.6, 100.5, 109.1, 110.2, 102.6, 86.2, 64.7, 42.8, 26.4],
	"light": [30.9, 61.5, 56.4, 8.0, 10.0, 47.6, 80.0, 95.0, 104.6, 112.4, 113.4, 103.0, 83.9, 62.3, 41.6, 21.7],
}
const FOOT: Dictionary = {
	"walk": [-14.0, -2.2, 1.3, 0.6, 1.3, 1.4, 2.4, 7.4, 16.7, 28.1, 41.8, 50.5, 38.5, 15.6, -2.6, -13.8],
	"run": [-4.0, 1.7, 6.0, 20.4, 46.0, 68.1, 83.1, 92.5, 93.8, 84.4, 66.6, 45.4, 25.4, 9.5, -0.2, -4.9],
	"light": [0.0, 6.0, 21.4, 50.0, 69.3, 80.4, 94.1, 103.6, 100.4, 83.4, 59.8, 36.7, 17.5, 3.8, -3.1, -3.2],
}
## How far the lower foot is off the ground, over half a stride: a run leaves it
## between one foot and the other.
const AIR: Dictionary = {
	"run": [0.0, 0.0, 0.0, 0.0, 0.0, 0.073, 0.139, 0.072],
	"light": [0.0, 0.0, 0.0, 0.0, 0.109, 0.25, 0.199, 0.093],
}
## Half a leg, the ankle's height and the hip's when standing, in metres.
const HALF_LEG: float = 0.406
const ANKLE: float = 0.085
const STANDING: float = 0.895


static func of(pace: float, light: bool = false) -> String:
	return "light" if light else "run" if pace > RUNS else "walk"


## Where a leg is in its own stride; the right foot is furthest forward at 0.25.
static func moment(side: String, at: float) -> float:
	return fposmod(at - 0.25 if side == "r" else at + 0.25, 1.0)


## Thigh, knee and foot of one leg, `at` a share of the stride.
static func leg(gait: String, side: String, at: float) -> Vector3:
	var when: float = moment(side, at)
	return Vector3(_read(THIGH[gait], when), maxf(_read(KNEE[gait], when), 0.0), _read(FOOT[gait], when))


static func air(gait: String, at: float) -> float:
	return maxf(_read(AIR[gait], fposmod(moment("r", at) * 2.0, 1.0)), 0.0) if AIR.has(gait) else 0.0


## How far the hips sit above (or, below zero, under) their height when standing.
static func rise(gait: String, at: float) -> float:
	var reach: float = 0.0
	for side: String in ["r", "l"]:
		var turn: Vector3 = leg(gait, side, at) * PI / 180.0
		var ankle: float = HALF_LEG * (cos(turn.x) + cos(turn.x - turn.y))
		for along: float in [-0.038, 0.13]:
			reach = maxf(reach, ankle + ANKLE * cos(turn.z) + along * sin(turn.z))
	return reach - STANDING + air(gait, at)


## A curve through evenly spaced moments that closes on itself.
static func _read(marks: Array, when: float) -> float:
	var count: int = marks.size()
	var place: float = when * count
	var index: int = int(place)
	return cubic_interpolate(marks[index % count], marks[(index + 1) % count], marks[posmod(index - 1, count)], marks[(index + 2) % count], place - index)
