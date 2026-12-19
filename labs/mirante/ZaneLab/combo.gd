extends RefCounted
## Tempos em segundos. O próximo golpe pode ser pedido durante o atual.
## O último quadro de cada corte também é a primeira pose do seguinte.
const DURATION = [0., .47, .49, .56]
const CHAIN = [0., .27, .29, 0.]
const START = [0., .093, .067, .12]
const END = [0., .255, .251, .327]
const DISTANCE = [0., .17, .15, .30]
const DAMAGE = [0, 1, 1, 3]

var stage := 0
var elapsed := 0.
var pending := false
var connected := false
var airborne := false
var pause := 0.
var advance_x := 0.
var weight := 0.
var reach := 0.
var upper := 0.
var angle := 0.
var lean := 0.
var twist := 0.
var depth := 0.
var shift := 0.
var trailing := 0.

func press(in_air: bool):
	if stage == 0:
		airborne = in_air
		_begin(3 if in_air else 1)
	elif stage < 3 and elapsed >= .05 and elapsed <= CHAIN[stage]+.09:
		pending = true

func _begin(next: int):
	stage = next
	pending = false
	connected = false
	elapsed = 0.
	pause = 0.
	advance_x = 0.

func cancel():
	_begin(0)
	weight = 0.
	reach = 0.

func active() -> bool:
	return stage > 0 and elapsed >= START[stage] and elapsed <= END[stage]

func register_hit() -> int:
	connected = true
	pause = .061 if stage == 3 else .032
	return DAMAGE[stage]

func tick(dt: float):
	advance_x = 0.
	if stage == 0: return
	if pause > 0.:
		pause = maxf(0.,pause-dt)
		return
	var previous := elapsed
	elapsed += dt
	if pending and elapsed >= CHAIN[stage]:
		_begin(stage+1)
		previous = 0.
	elif elapsed >= DURATION[stage]:
		cancel()
		return
	var start: float = START[stage]-.037
	var finish: float = END[stage]-.037
	if not airborne:
		advance_x = DISTANCE[stage]*(smoothstep(start,finish,elapsed)-smoothstep(start,finish,previous))
	_sample()

func _sample():
	var t := elapsed
	var release := 1.-smoothstep(DURATION[stage]-.16,DURATION[stage],t)
	weight = release
	reach = 1.-smoothstep(DURATION[stage]-.18,DURATION[stage]-.052,t)
	# Ângulo do braço medido a partir da vertical, gume a partir do horizonte.
	match stage:
		1:
			var swing := smoothstep(.078,.247,t)
			weight *= smoothstep(0.,.08,t)
			reach *= smoothstep(.023,.103,t)
			upper = lerpf(1.78,1.18,swing)
			angle = lerpf(1.25,-.32,swing)
			twist = lerpf(-.28,.36,swing)
			depth = lerpf(.02,.111,swing)
			lean = lerpf(-.084,.214,swing)
			shift = lerpf(-.07,.086,swing)
			trailing = lerpf(.32,-1.24,swing)
		2:
			var swing := smoothstep(.048,.266,t)
			upper = lerpf(1.18,1.91,swing)
			angle = lerpf(-.32,1.06,swing)
			twist = lerpf(.36,-.25,swing)
			depth = lerpf(.111,.018,swing)
			lean = lerpf(.214,-.058,swing)
			shift = lerpf(.086,-.025,swing)
			trailing = lerpf(-1.24,-.53,swing)
		3:
			var wind := smoothstep(0.,.106,t)
			var drive := smoothstep(.106,.197,t)
			if airborne:
				weight *= wind
				reach *= smoothstep(.05,.15,t)
			upper = lerpf(lerpf(1.91,-.4,wind),1.59,drive)
			angle = lerpf(lerpf(1.06,.22,wind),.0,drive)
			twist = lerpf(lerpf(-.25,-.47,wind),.46,drive)
			depth = lerpf(lerpf(.018,.075,wind),.133,drive)
			lean = lerpf(lerpf(-.058,-.14,wind),.26,drive)
			shift = lerpf(lerpf(-.025,-.12,wind),.155,drive)
			trailing = lerpf(lerpf(-.53,.5,wind),-1.37,drive)
			reach *= 1.-.46*wind*(1.-drive)
