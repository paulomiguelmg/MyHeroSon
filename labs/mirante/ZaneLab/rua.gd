extends "res://mirante.gd"
## Recorte jogável de room_city_01, 30 pixels do mapa original por unidade.
const LEFT = (352.-320.)/30.
const RIGHT_EDGE = (400.-320.)/30.
const HEIGHT = 32./30.
const RADIUS = .28
var health := 6
var immunity := 0.
var complete := false
var street_art = preload("res://avenida.gd").new()

func _ready():
	street=true
	super._ready()

func setup_street():
	player.position.x=(72.-320.)/30.
	street_art.build(self)
	drone.free()
	engine.free()
	drone=preload("res://patrulha.gd").new()
	add_child(drone)
	drone.position=Vector3(8.,1.08,0.)
	drone.setup(self)
	drone_hp=5

func camera(dt):
	var dist=7.46 if close else (23. if wide else 15.4)
	var dest=player.position.x+facing*(.91 if close else 1.98)
	var limit=maxf(.0,10.8-dist*.451)
	dest=clampf(dest,-limit,limit)
	target_x=lerpf(target_x,dest,1.-exp(-dt*5.)) if dt>0 else dest
	zoom_distance=lerpf(zoom_distance,dist,1.-exp(-dt*8.)) if dt>0 else dist
	var center=Vector3(target_x,.46+zoom_distance*.117+player.position.y*(.84 if close else .22),0.)
	cam.position=center+Vector3(0,zoom_distance*.119,zoom_distance)
	cam.look_at(center)
	bg.position.x=-target_x*.24
	bg.position.y=2.45
	bg.modulate=Color("96bafa")

func blocked(point):
	return point.x>=LEFT and point.x<=RIGHT_EDGE and point.y<HEIGHT

func move_player(dx,dt):
	var x=clampf(player.position.x+dx,-10.,10.)
	var low=player.position.y<HEIGHT-.001
	if low:
		if player.position.x<=LEFT-RADIUS+.001: x=minf(x,LEFT-RADIUS)
		if player.position.x>=RIGHT_EDGE+RADIUS-.001: x=maxf(x,RIGHT_EDGE+RADIUS)
	player.position.x=x
	var above=not low and x>LEFT-RADIUS and x<RIGHT_EDGE+RADIUS
	fall(dt,HEIGHT if above else 0.)
	complete=complete or (x>=9.43 and not drone.visible)

func hurt(damage):
	if immunity>0. or dash>0: return
	health-=damage
	immunity=1.
	burst(player.position+UP,Color("ff4556"),13)
	if health<=0: get_tree().call_deferred("reload_current_scene")

func update_enemy(dt):
	immunity=maxf(0.,immunity-dt)
	street_art.animate(clock)
	if drone.visible and combo.pause<=0. and hit<=.042:
		drone.advance(dt)
	if drone.visible:
		drone.rotation.z=-facing*hit*.72

func update_fx(dt):
	super.update_fx(dt)
	if immunity>.77:
		flash.position=player.position+Vector3(0,1.,.7)
		flash.light_color=Color("ff2e39")
		flash.light_energy=(immunity-.77)*16.
