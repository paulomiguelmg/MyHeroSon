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
var bend := 0.
var bank := 0.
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
	if airborne:
		_air_thrust(t)
		return
	# O ombro puxa antes do punho. O gume continua girando depois do passo.
	# Os extremos das curvas coincidem nas duas janelas de encadeamento.
	var body: float
	var arm: float
	var wrist: float
	match stage:
		1:
			weight *= smoothstep(0.,.078,t)
			reach *= smoothstep(.023,.103,t)
			body = smoothstep(.046,.222,t)
			arm = smoothstep(.077,.267,t)
			wrist = smoothstep(.091,.264,t)
			upper = .94 + .69*sin(PI*arm) - .59*arm
			bend = lerpf(1.31,.74,arm) - .61*sin(PI*arm)
			angle = lerpf(2.04,-.46,wrist)
			bank = lerpf(.73,.91,wrist)
			twist = lerpf(-.46,.51,body)
			depth = lerpf(.065,.17,body)
			lean = lerpf(-.10,.30,body)
			shift = lerpf(-.09,.12,body)
			trailing = lerpf(.37,-1.41,body)
		2:
			body = smoothstep(.008,.261,t)
			arm = smoothstep(.021,.278,t)
			wrist = smoothstep(.046,.288,t)
			upper = .35 + .74*sin(PI*arm) + .85*arm
			bend = lerpf(.74,1.12,arm) - .58*sin(PI*arm)
			angle = lerpf(-.46,1.89,wrist)
			bank = lerpf(.91,.75,wrist)
			twist = lerpf(.51,-.36,body)
			depth = lerpf(.17,.012,body)
			lean = lerpf(.30,-.08,body)
			shift = lerpf(.12,-.058,body)
			trailing = lerpf(-1.41,-.26,body)
		3:
			var wind := smoothstep(0.,.096,t)
			body = smoothstep(.047,.246,t)
			arm = smoothstep(.092,.302,t)
			wrist = smoothstep(.118,.302,t)
			upper = 1.20 + .48*wind - 1.37*arm + .48*sin(PI*arm)
			bend = 1.12 - .39*wind + .05*arm - .41*sin(PI*arm)
			angle = 1.89 + .58*wind - 2.89*wrist
			bank = .75 - .12*wind + .36*wrist
			twist = -.36 + .32*wind + .62*body
			depth = .012 + .206*body
			lean = -.08 - .064*wind + .53*body
			shift = -.058 - .05*wind + .27*body
			trailing = -.26 + .67*wind - 1.98*body
	# Retirar pela lateral, sem repetir o golpe na volta à guarda.
	var recover := smoothstep(DURATION[stage]-.202,DURATION[stage],t)
	upper = lerpf(upper,.08,recover)
	bend = lerpf(bend,1.39,recover)
	angle = lerpf(angle,.48,recover)

func _air_thrust(t: float):
	var wind := smoothstep(0.,.106,t)
	var drive := smoothstep(.106,.197,t)
	weight *= wind
	reach *= smoothstep(.05,.15,t)
	angle = lerpf(lerpf(1.06,.22,wind),.0,drive)
	var guard := lerpf(.86,.285,smoothstep(0.,.11,t))
	var forearm := PI*.5+angle-guard
	var shoulder := lerpf(lerpf(1.91,-.4,wind),1.59,drive)
	var center := lerpf((shoulder+forearm)*.5,PI*.5,drive)
	bend = lerpf(clampf(forearm-shoulder,.24,1.56),.07,drive)
	upper = center-bend*.5
	bank = 0.
	twist = lerpf(lerpf(-.25,-.47,wind),.46,drive)
	depth = lerpf(lerpf(.018,.075,wind),.133,drive)
	lean = lerpf(lerpf(-.058,-.14,wind),.26,drive)
	shift = lerpf(lerpf(-.025,-.12,wind),.155,drive)
	trailing = lerpf(lerpf(-.53,.5,wind),-1.37,drive)
	reach *= 1.-.46*wind*(1.-drive)
