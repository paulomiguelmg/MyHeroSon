"""Peças pré-renderizadas para a cobertura do Vértice.
Blender 5.2 / Cycles. Unidades de desenho em pixels lógicos, origem no topo
esquerdo de cada peça, valores negativos de profundidade ficam na frente.
"""
import bpy, math, sys
from mathutils import Vector
from pathlib import Path

args = sys.argv[sys.argv.index('--')+1:]
out = Path(args[0]).resolve()
out.mkdir(exist_ok=True, parents=True)
pi = math.pi
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.cycles.max_bounces = 3
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.view_settings.exposure = 0.1
scene.world = bpy.data.worlds.new('Lua')
scene.world.color = (0.32, 0.44, 0.68)

def material(name, rgb, metal=.55, rough=.31, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bs = m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = (*rgb, 1)
    bs.inputs['Metallic'].default_value = metal
    bs.inputs['Roughness'].default_value = rough
    bs.inputs['Emission Color'].default_value = (*rgb, 1)
    bs.inputs['Emission Strength'].default_value = glow
    return m

gold = material('Latão escovado', (.96,.44,.095), .81, .27)
pale = material('Champagne', (1,.71,.36), .74, .22)
bronze = material('Bronze', (.31,.125,.054), .78)
midnight = material('Azul Vértice', (.012,.048,.133), .59, .27)
enamel = material('Azul mineral', (.026,.125,.21), .52, .21)
ink = material('Ônix', (.007,.011,.025), .38)
iron = material('Aço', (.05,.08,.12), .72)
glass = material('Vidro', (.012,.07,.075), .34, .16)
green = material('Petróleo', (.018,.19,.16), .36)
ice = material('Gelo', (.08,.84,.98), .32, .32, 3.4)
bulb = material('Âmbar', (1,.52,.13), .14, .3, 4.5)
frost = material('Vidro iluminado', (.14,.5,.5), .42, .24, .48)
red = material('Baliza', (.98,.055,.016), .2,.3,4)
camdata = bpy.data.cameras.new('Ortográfica')
cam = bpy.data.objects.new('Camera',camdata)
scene.collection.objects.link(cam)
scene.camera = cam
camdata.type = 'ORTHO'
camdata.clip_end = 3000
cam.rotation_euler = (pi/2,0,0)
objects = []

def apply_style(obj, mat, bevel=0):
    obj.data.materials.append(mat)
    objects.append(obj)
    if bevel:
        mod = obj.modifiers.new('Reflexo','BEVEL')
        mod.width = bevel
        mod.segments = 3
        mod.harden_normals = True
        obj.modifiers.new('Normais','WEIGHTED_NORMAL')
    return obj

def box(x,y,w,h,d,mat,b=.4,depth=2,angle=0):
    bpy.ops.mesh.primitive_cube_add(location=(x,d,-y))
    obj = bpy.context.object
    obj.dimensions = (w,depth,h)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    obj.rotation_euler.y = angle
    return apply_style(obj,mat,min(b,w*.42,h*.42,depth*.42))

def beam(x1,y1,x2,y2,w,d,m,b=.35,depth=1.8):
    return box((x1+x2)/2,(y1+y2)/2,math.hypot(x2-x1,y2-y1),w,d,m,b,depth,math.atan2(y2-y1,x2-x1))

def cylinder(x,y,r,h,d,m,round_face=False,b=.35):
    bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=r,depth=h,location=(x,d,-y),rotation=(pi/2 if round_face else 0,0,0))
    return apply_style(bpy.context.object,m,b)

def emblem(x,y,size,d,lit=False):
    for side in [-1,1]:
        beam(x+side*size*.54,y,x,y+size,.21*size,d,gold,.45)
        beam(x+side*size*.54,y,x,y+size,.075*size,d-1.1,bulb if lit else pale,.25)
        beam(x+side*size*.25,y,x,y+.45*size,.07*size,d,pale,.18)

def light(x,y,z,p,c,w,h,target):
    data = bpy.data.lights.new('Softbox','AREA')
    data.energy = p
    data.color = c
    data.shape = 'RECTANGLE'
    data.size = w
    data.size_y = h
    obj = bpy.data.objects.new('Luz',data)
    scene.collection.objects.link(obj)
    objects.append(obj)
    obj.location = (x,y,z)
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()

def render(name,w,h,density=4):
    # A luz lateral quente risca as bordas. O recorte frio vem do céu.
    target = (w*.5,0,-h*.5)
    length = max(110,w*.6,h*.55)
    light(w*.19,-length, length*.56,4.6*length**2,(1,.72,.44),max(85,w*.85),22,target)
    light(w*.92,-length*.88,-h*.6,2.1*length**2,(.33,.71,1),18,length*1.25,target)
    light(w*.52,-length*1.32,-h,1.3*length**2,(.85,.95,1),max(60,w*.64),15,target)
    light(w*.27,-length*.64,-h*.37,.37*length**2,(1,.91,.61),8,max(44,h*.74),target)
    cam.location = (w/2,-1100,-h/2)
    camdata.ortho_scale = max(w,h)
    scene.render.resolution_x = w*density
    scene.render.resolution_y = h*density
    scene.render.filepath = str(out/(name+'.png'))
    bpy.ops.render.render(write_still=True)
    for obj in objects:
        bpy.data.objects.remove(obj,do_unlink=True)
    objects.clear()


def cornice(x,y,w,d):
    box(x,y+5,w-1,9,d,ink,.62,5)
    box(x,y+4.6,w-2,5,d-2,enamel,.4,3)
    box(x,y+1.1,w,2.1,d-3,gold,.42)
    box(x,y+.53,w-.7,.88,d-4,pale,.15)
    box(x,y+8.3,w-1,1.5,d-3,bronze,.32)
    box(x,y+7.8,w-2,.65,d-4,pale,.18)
    for side in [-1,1]:
        box(x+side*(w/2-4),y+4.7,6,7.3,d-4,gold,.7)
        box(x+side*(w/2-4),y+4.5,3.5,2.7,d-5.1,bulb,.3)
    for i in range(1,int(w//12)):
        px = x-w/2+i*w/int(w//12)
        box(px,y+4.6,2.6,2.6,d-4,pale,.3,1.6,pi/4)

def balcony(w):
    cornice(w/2,0,w,0)
    for side in [-1,1]:
        a = w*.5+side*(w*.5-10)
        beam(a,9.4,a-5*side,14,2.3,1,gold)
        box(a-side*6,12,4,6,0,iron)
    render('passarela'+str(w),w,16)

def frame():
    # Painéis de ambos os poleiros. A abertura do elevador fica junto à parede.
    box(54,66,102,127,8,ink,1.4,10)
    box(54,64,98,119,2,midnight,.8,3)
    for i in range(9):
        x = 9+i*11
        box(x,60,9,106,0,enamel if i%3==0 else midnight,.7)
        box(x-5,67,1.1,112,-1,bronze,.27)
    for side in [-1,1]:
        for j in range(3):
            x = 55+side*(48-j*2)
            beam(x,61,x-side*(22+j*3),19,1.6,-2,gold,.3)
    for x in [8,99]:
        box(x,72,12,112,-3,ink,.72)
        for y in [32,94]:
            box(x,y,7,52,-4.8,iron,.6)
            box(x,y,2.5,40,-6,gold,.38)
            box(x,y,1.0,35,-7,bulb,.14)
        for y in [15,55,112,125]:
            box(x,y,13,5,-6,gold,.86)
    box(53,27,50,31,-3,ink,.9)
    box(53,27,47,29,-4,enamel,.7)
    for s in [-1,1]:
        for j in range(4):
            beam(53+s*(10+j*2),36-j*3,53+s*(17+j*4),31-j*4,1.8,-6,gold)
    emblem(53,17,18,-7,True)
    box(54,47,90,6,-5,bronze)
    box(54,46,94,1.6,-6,pale)
    # Porta dupla de cobre, com janelas e umbral rebaixado.
    box(31,93,48,70,-7,ink,.9)
    for side in [-1,1]:
        x = 31+side*10
        box(x,94,19.4,68,-8,glass,.65)
        for j in range(3):
            box(x+side*(j-1)*4,96,2.4,54,-9,green if j==1 else iron)
        box(31+side*19,94,1.8,60,-10,ice,.18)
        box(31+side*22,94,3.2,68,-9,gold,.44)
        beam(31,90,31+side*18,73,1.5,-11,gold)
        beam(31,95,31+side*18,78,.7,-11,pale,.16)
    box(31,58,51,6,-10,gold,.78)
    box(31,58,28,2,-11.4,ice,.28)
    box(73,92,26,67,-6,ink,.7)
    for i in range(12):
        box(73,64+i*5,22,3,-7,iron,.6)
    for x in [60,86]:
        box(x,93,1.2,64,-8,bronze)
    for j in [0,1]:
        box(80,75+j*4,5,1.5,-9,bulb)
    box(69,123,45,10,-10,iron,1)
    box(69,119,46,1.8,-11,gold)
    cornice(56,0,112,-12)
    render('mirante',112,128)

def girder():
    box(4,50,6.2,100,0,midnight)
    for x in [1.5,6.5]:
        box(x,50,1.3,100,-1,bronze)
    for y in [3,50,96]:
        box(4,y,7.9,6,-2,gold,.6)
    box(4,51,2.2,74,-2,enamel,.2)
    render('tirante',8,100)

def deck():
    w = 192
    box(96,52,w,100,2,ink,0,2)
    for x in range(12,w,24):
        box(x,49,23.5,74,0,midnight,.9)
        box(x,44,20,59,-1,enamel,.6)
        for side in [-1,1]:
            beam(x,35,x+side*9,23,2,-2.1,bronze,.3)
            beam(x,32,x+side*9,20,1,-2.1,gold,.3)
            box(x+side*8,56,1,37,-1.8,gold)
        box(x,49,7,7,-2,midnight,.5,2,pi/4)
        box(x,49,4,4,-3,bulb,.4,1.5,pi/4)
    for y,th,mat in [(1,2,pale),(4,4,iron),(7,1,gold),(10,4,ink),(14,4,bronze),(17,2,gold),(78,4,gold),(81,2,bronze)]:
        box(96,y,w,th,-3,mat,.34)
    for x in range(8,w,16):
        box(x,4,11,2,-5,iron,.2)
        if x%64==8:
            box(x,4,9,1.45,-6,ice,.25)
        box(x,10,3,2,-5,gold,.24)
    render('laje',192,96)


def crest():
    # Caixa cilíndrica recuada. A plataforma jogável está à frente dela.
    cylinder(37,63,31,76,0,midnight,False,1)
    for i in range(-6,7):
        a = i*.222
        px = 37+31*math.sin(a)
        z = -31*math.cos(a)
        cylinder(px,62,.64,68,z,iron)
        box(px,33,1.35,9,z-.5,pale,.3)
        box(px,92,.83,13,z-.5,gold,.22)
    for y,width,r,m in [(101,6,33,iron),(98,2,34,gold),(27,6,33,bronze),(23.8,2,34,pale),(20,4,30,gold),(16,4,26,midnight),(13,3,20,bronze),(10,3,14,iron),(7,4,7,gold),(3,4,4,bulb)]:
        cylinder(37,y,r,width,0,m)
    for x in (19,55):
        box(x,62,1,43,-27,ice)
    emblem(37,47,23,-33)
    render('reservatorio',74,104)

def mast():
    x=32
    cylinder(x,90,1.3,170,0,iron)
    for side in (-1,1):
        beam(x,37,x+side*17,191,3,0,iron)
        beam(x,37,x+side*17,191,.78,-1.1,pale)
        for j in range(7):
            beam(x,52+j*20,x+side*(5+j*2),72+j*20,1.4,1,bronze)
            box(x+side*(4+j*2),52+j*20,3,2,-1,gold)
        box(x+side*17,171,5,42,-2,bronze)
        box(x+side*17,161,1.2,18,-3,ice)
    for y,w in [(132,34),(66,19),(36,10),(7,5)]:
        box(x,y,w,3,-1,gold)
    for j,side in enumerate((-1,1)):
        y = 85+30*j
        beam(x,y,x+side*18,y,2.3,-2,iron)
        box(x+side*17,y,5,27,-3,enamel,.65)
        box(x+side*18,y,1.5,25,-5,pale)
    box(x,4,4,5,-1,red)
    render('torre',64,192)

def parapet():
    for y,h,m in [(2,2,gold),(6,.9,pale),(24,1,bronze),(29,6,midnight)]:
        box(64,y,128,h,1,m)
    for x in range(0,129,32):
        box(x,17,2,30,0,iron)
        box(x,4,3,4,-1,pale)
        for side in (-1,1):
            beam(x,8,x+side*16,23,.85,1,bronze,.22)
            beam(x,12,x+side*12,24,.65,1,gold,.15)
    render("guarda",128,32)

def edge():
    box(8,64,16,128,1,ink)
    for x,m in [(2,iron),(6,midnight),(11,enamel)]:
        box(x,64,4,128,-1,m,.5)
    box(14,64,2,128,-2,gold,.42)
    for y in (19,109):
        box(7,y,13,3,-3,bronze)
    box(9,64,2,58,-3,frost)
    render('perfil',16,128)

def landing():
    # Plataforma recuada em perspectiva com helissuperfície circular.
    w = 522
    box(w/2,52,w-20,22,0,midnight,2,7)
    box(w/2,43,w-20,4,-4,gold,.7)
    for i in range(17):
        box(21+30*i,54,26,11,-4,iron,1)
        box(21+30*i,53,9,1.9,-5,ice if i%4==0 else pale)
    for radius,y,z,material in [(260,25,-8,iron),(249,24,-10,enamel),(214,24,-12,pale),(205,24,-15,midnight),(163,24,-18,bronze),(151,24,-20,iron)]:
        ring=cylinder(261,y,radius,1.5,z,material,True,.09)
        ring.scale.y=.094
    for side in [-1,1]:
        box(261+side*25,24,12,30,-23,pale,.2)
        for i in range(3):
            beam(261+side*(128+i*26),21,261+side*(114+i*26),28,4,-22,gold,.3)
    box(261,24,50,6,-22,pale)
    render('pista',522,64,3)

def pillar():
    # Estrutura vazada com placa de pressão, repetida sob as passarelas.
    for side in [-1,1]:
        beam(15+side*6,0,15+side*6,50,4,0,iron)
        beam(15+side*4,0,15+side*4,50,1.4,-2,gold)
    for y in range(2,50,8):
        box(15,y,16,2,-1,enamel)
    box(15,25,5,34,-3,bronze)
    box(15,25,1.4,31,-4,pale,.2)
    for y in (5,45):
        box(15,y,21,6,-4,bronze,.9)
        box(15,y,18,2,-5,pale,.4)
    render("pistao",30,50)

def lamp_head():
    box(14,14,22,11,1,iron,.9,3)
    box(14,13,21,6,-1,bronze,.8)
    box(14,12,17,3,-2,ice,.4)
    for x in [4,24]:
        box(x,15,4,12,-1,enamel)
        cylinder(x,15,2,2,-3,gold,True)
    box(14,22,26,4,1,midnight)
    render("farol",28,24)


def dirigible():
    # Aeróstato publicitário com janelas acesas, barquinha e estabilizadores.
    def pod(x,y,rx,ry,rz,d,mat):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=64,ring_count=28,location=(x,d,-y))
        obj = bpy.context.object
        obj.scale = (rx,rz,ry)
        for p in obj.data.polygons:
            p.use_smooth=True
        return apply_style(obj,mat)
    silk = material('Safira', (.045,.155,.225), .46, .34)
    panel = material('Friso', (.28,.155,.076), .65)
    letters = material('Letreiro', (1,.65,.19), .36,.34,1.6)
    # Proa à direita. A popa afunila na direção da cauda.
    for side in [-1,1]:
        beam(14,35,5,35+side*22,6,0,bronze)
        beam(8,35+side*21,41,35+side*12,5,1,gold)
        for j in range(5):
            beam(9+j*.5,35+side*(19-j*3.4),39,35+side*(10-j*2),4,0,enamel)
        box(7,35+side*21,4,1,-1,red)
    pod(99,34,89,26,24,0,silk)
    pod(100,38,86,23,23,1,midnight)
    for n in [-1,1]:
        for j in range(2):
            # Nervuras em arco, com a profundidade da superfície elipsoidal.
            pts=[]
            theta = .51+j*.26
            for k in range(32):
                a=pi*(.08+k*.84/31)
                pts.append((99+89*math.cos(a),34+n*26.4*math.sin(a)*math.sin(theta),-24.4*math.sin(a)*math.cos(theta)))
            for v,u in zip(pts[:-1],pts[1:]):
                beam(v[0],v[1],u[0],u[1],.83,(v[2]+u[2])/2,gold,.14,1.5)
    for px in (39,55,78,101,124,147,163,178):
        a=(1-((px-99)/89)**2)**.5
        bpy.ops.mesh.primitive_torus_add(location=(px,0,-34),rotation=(0,pi/2,0),major_radius=25*a,minor_radius=.66)
        obj=bpy.context.object
        obj.scale=(1.055,.975,1)
        apply_style(obj,gold if px in (55,147,178) else panel)
    pod(103,34,75,13,11,-15,ink)
    box(105,34,97,19,-26,midnight,1.2,2.8)
    for y in [24,44]:
        box(105,y,98,1.3,-28,pale)
    for side in [-1,1]:
        for j in range(3):
            box(105+side*(53+j),29+4.9*j,9+j*2,1.35,-28,gold)
    emblem(67,28,11,-29,True)
    bpy.ops.object.text_add(location=(114,-28,-34),rotation=(pi/2,0,0))
    text=bpy.context.object
    text.data.body="VÉRTICE"
    text.data.align_x='CENTER'
    text.data.align_y='CENTER'
    text.data.space_character=1.28
    text.data.size=15
    text.data.extrude=.42
    text.data.bevel_depth=.10
    apply_style(text,letters)
    pod(175,34,14,8,8,-1,bronze)
    box(189,34,5,1.2,-2,ice)
    pod(105,58,34,7,8,0,iron)
    box(105,61,46,9,0,bronze,1.2,8)
    box(105,65,32,5,0,midnight,.6,9)
    for j in range(11):
        box(85+j*4,61,2.4,3,-5,bulb,.28)
    for px in (46,147):
        beam(px+6,49,px,56,2,-2,iron)
        pod(px,56,12,3.8,5,-5,enamel)
        box(px-10,56,2,4,-7,ice)
        box(px+4,56,2,7,-8,gold)
    box(104,68,3,2,-1,red)
    box(96,7,3,2,0,red)
    render('dirigivel',196,74)


frame()
balcony(72)
balcony(88)
girder()
deck()
crest()
mast()
parapet()
edge()
landing()
pillar()
lamp_head()
dirigible()
