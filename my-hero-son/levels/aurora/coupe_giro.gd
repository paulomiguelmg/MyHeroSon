extends RefCounted
## Projeção ortográfica do cupê. O eixo X vai do capô à traseira,
## Y aponta para o chão e Z atravessa a carroceria em direção à câmera.
const TRAFFIC := preload("transito.gd")
const CHASSIS := preload("veiculos/chassi.svg")
const REAR := preload("veiculos/traseira.svg")
const WIDTH := 34.
const TIRE := 30.
const PROFILE := [Vector2(-76,16),Vector2(-69,-1),Vector2(-31,-8),Vector2(-9,-20),
		Vector2(1,-23),Vector2(28,-22),Vector2(60,-9),Vector2(75,-9),Vector2(75,19),
		Vector2(-69,19)]
const COLORS := ["821931","ef4453","334766","fe8580","c42942","152941","cd2742",
		"991c32","121729","55152a"]

var basis := Basis.IDENTITY
var _mirror := Vector2.ONE


func orient(yaw: float, roll: float, side: int) -> void:
	basis = Basis(Vector3.UP,-yaw) * Basis(Vector3.RIGHT,-roll)
	_mirror.x = side


func project(local: Vector3) -> Vector2:
	var point := basis * local
	return Vector2(point.x,point.y) * _mirror


func silhouette() -> PackedVector2Array:
	var cloud := PackedVector2Array()
	for z in [-TIRE,TIRE]:
		for p: Vector2 in TRAFFIC.HULLS[TRAFFIC.Model.COUPE]:
			cloud.append(project(Vector3(p.x,p.y+25.,z)))
	var outline := Geometry2D.convex_hull(cloud)
	outline.resize(outline.size()-1)
	return outline


func draw(canvas: Node2D, center: Vector2, spin: float) -> void:
	var near := signf(basis.z.z) if absf(basis.z.z) > .0001 else 1.
	_wheels(canvas,center,-near,spin)
	# Costura as duas laterais com teto, vidro, porta-malas e assoalho.
	# Cada faixa recebe luz de acordo com a normal no espaço da câmera.
	for i in PROFILE.size():
		var a: Vector2 = PROFILE[i]
		var b: Vector2 = PROFILE[(i+1)%PROFILE.size()]
		var edge := b-a
		var normal := basis * Vector3(edge.y,-edge.x,0).normalized()
		if normal.z < .001:
			continue
		var across := project(Vector3(0,0,-1))
		var along := project(Vector3(edge.x,edge.y,0))
		var origin := center + project(Vector3(a.x,a.y,WIDTH))
		if i == 7:
			canvas.draw_set_transform_matrix(Transform2D(across,along/28.,origin))
			canvas.draw_texture_rect(REAR,Rect2(0,0,68,28),false)
			continue
		canvas.draw_set_transform_matrix(Transform2D(across,along/edge.length(),origin))
		var length := edge.length()
		var tint := Color(COLORS[i]).darkened(clampf(normal.y*.35,0.,.4))
		canvas.draw_rect(Rect2(0,0,68,length),tint)
		if i == 5 or i == 2:
			canvas.draw_rect(Rect2(0,0,4,length),Color("da3647"))
			canvas.draw_rect(Rect2(64,0,4,length),Color("da3647"))
			canvas.draw_rect(Rect2(5,1,58,2),Color("6c94b9"))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(12,2),Vector2(25,2),
					Vector2(15,length-1),Vector2(6,length-1)]),Color("447297"))
			canvas.draw_rect(Rect2(22,length-4,24,2),Color("ff4b47"))
		elif i == 8:
			canvas.draw_texture_rect(CHASSIS,Rect2(0,0,68,length),false)
		else:
			canvas.draw_rect(Rect2(1,0,66,1.5),Color("ff9682"))
			canvas.draw_rect(Rect2(4,0,2,length),Color("f06971"))
	if absf(basis.z.z) > .001:
		var face := Transform2D(project(Vector3.RIGHT),project(Vector3.UP),
				center+project(Vector3(0,0,near*WIDTH)))
		canvas.draw_set_transform_matrix(face)
		canvas.draw_texture_rect(TRAFFIC.BODIES[TRAFFIC.Model.COUPE],Rect2(-77,-25,154,50),false)
	_wheels(canvas,center,near,spin)


func _wheels(canvas: Node2D, center: Vector2, side: float, spin: float) -> void:
	for x in [-47,49]:
		var hub := Vector3(x,13,side*TIRE)
		var rubber := PackedVector2Array()
		for dz in [-5,5]:
			for j in 16:
				var rim := Vector2.from_angle(TAU*j/16.)*12.
				rubber.append(project(hub+Vector3(rim.x,rim.y,dz)))
		canvas.draw_set_transform(center)
		canvas.draw_colored_polygon(Geometry2D.convex_hull(rubber),Color("090d1e"))
		if side*basis.z.z > .001:
			var axle := Transform2D(project(Vector3.RIGHT),project(Vector3.UP),
					center+project(hub+Vector3(0,0,side*5.)))
			canvas.draw_set_transform_matrix(axle.rotated_local(spin))
			canvas.draw_texture_rect(TRAFFIC.WHEEL,Rect2(-12,-12,24,24),false)
