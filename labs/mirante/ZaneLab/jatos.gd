extends Node3D
## As coordenadas dos dois bocais estão no espaço local dos tornozelos do GLB.
const SOLE = Vector3(0,-.157,.064)
var nozzles := {}
var light := OmniLight3D.new()

func _ready():
	for side in ["L","R"]:
		var nozzle=Node3D.new()
		nozzle.name="Sola"+side
		add_child(nozzle)
		nozzles[side]=nozzle
		var jet=MeshInstance3D.new()
		var plume=QuadMesh.new()
		plume.size=Vector2(1.,1.)
		jet.mesh=plume
		var flame=ShaderMaterial.new()
		flame.shader=preload("res://jatos.gdshader")
		jet.material_override=flame
		nozzle.add_child(jet)
	add_child(light)
	light.light_color=Color("56dfff")
	light.omni_range=1.8
	light.light_energy=0.

func follow(animator):
	var power=animator.ignition
	visible=power>.015 and animator.rush>.12
	if not visible: return
	var center=Vector3.ZERO
	for side in nozzles:
		var foot:Transform3D=animator.poses[side+"Foot"]
		var nozzle=nozzles[side]
		nozzle.position=foot*SOLE
		center+=nozzle.position
		# A exaustão gira com a bota. A parte distante se alinha ao escoamento.
		var out=-foot.basis.y
		nozzle.rotation.z=atan2(out.y,out.x)
		var jet=nozzle.get_child(0)
		var phase=animator.dash_time*57.+(0. if side=="L" else PI)
		var width=1.64*power*(1.+.071*sin(phase))
		jet.scale=Vector3(width,.85*sqrt(power),1.)
		jet.position.x=width*.435
		jet.material_override.set_shader_parameter("phase",phase)
		jet.material_override.set_shader_parameter("power",power)
	light.position=center*.5
	light.light_energy=power*3.2
