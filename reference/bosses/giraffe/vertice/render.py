"""Recria a arte da Girafa Vértice em uma pasta de trabalho.

Para usar o Blender 5.2 em segundo plano, veja o README ao lado.
Medidas em pixels lógicos da arena. Eixo X para a direita e Z para cima.
Os cortes e as articulações são específicos da malha atalaia.glb.
"""
import bpy, sys, math, pathlib
from mathutils import Vector, Matrix
SOURCE=pathlib.Path(__file__).resolve().parent
args=sys.argv[sys.argv.index('--')+1:]
part, folder = args
if part not in ('body', 'rifle'):
                raise ValueError("Escolha body ou rifle")
D=pathlib.Path(folder).resolve()
D.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES'
s.cycles.samples=5 if part=='body' else 3
s.cycles.max_bounces=1
s.cycles.use_denoising=True
s.render.film_transparent=True
s.render.resolution_percentage=100
s.render.image_settings.file_format="PNG"
s.render.image_settings.color_mode="RGBA"
s.view_settings.view_transform="AgX"
s.view_settings.look="AgX - Medium High Contrast"
s.view_settings.exposure=.52 if part=='body' else .55
s.world=bpy.data.worlds.new('Softbox')
s.world.color=(.42,.5,.68)
def lamp(pos,watts,c,size,shape='DISK'):
    data=bpy.data.lights.new('Strip','AREA')
    data.energy=watts
    data.color=c
    data.shape=shape
    data.size=size
    if shape=='RECTANGLE':data.size_y=2.1
    o=bpy.data.objects.new('Light',data)
    s.collection.objects.link(o)
    o.location=pos
    o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
lamp((-1.5,-1.8,2.1),115,(1,.82,.54),1.1)
lamp((1.25,-1.2,.7),68,(.55,.9,1),.22,'RECTANGLE')
lamp((-.8,-1,-.25),14,(1,.68,.45),.26,'RECTANGLE')
lamp((0,.65,1.5),95,(1,.77,.38),1.4)
data=bpy.data.cameras.new('Ortho')
cam=bpy.data.objects.new('Camera',data)
s.collection.objects.link(cam)
s.camera=cam
data.type='ORTHO'
cam.location=(0,-3,0)
cam.rotation_euler=(math.pi/2,0,0)
def render(path,w,h,scale):
    data.ortho_scale=scale
    s.render.resolution_x=w
    s.render.resolution_y=h
    s.render.filepath=str(D/(path+'.png'))
    bpy.ops.render.render(write_still=True)
import numpy as np
from math import pi, sin,cos,radians
bpy.ops.import_scene.gltf(filepath=str(SOURCE/'atalaia.glb'))
meshes=[o for o in s.objects if o.type=='MESH']
o=max(meshes,key=lambda x:len(x.data.vertices))
P=np.empty(len(o.data.vertices)*3,dtype=np.float32)
o.data.vertices.foreach_get("co",P)
P=P.reshape((-1,3))
M=np.array(o.matrix_world)
P=P@M[:3,:3].T+M[:3,3]
P-=(P.max(0)+P.min(0))*.5
P[:,2]-=P[:,2].min()
P*=128/P[:,2].max()

P=P@np.array([[.56,-.82849,0],[-.82849,-.56,0],[0,0,1]])
P+=np.array([9,-8,0])
x,y,z=P.T

for mat in bpy.data.materials:
    if not mat.node_tree:continue
    for nd in mat.node_tree.nodes:
        if nd.type=='BSDF_PRINCIPLED':
            for key,val in [('Metallic',.26),('Roughness',.32)]:
                sock=nd.inputs[key]
                for l in list(sock.links):mat.node_tree.links.remove(l)
                sock.default_value=val
o.matrix_world=Matrix.Identity(4)
# Reorient to right, preserve handedness for normals
o.data.flip_normals()
def setmesh(q):
    o.data.vertices.foreach_set('co', np.ascontiguousarray((q-[0,0,70])/142,dtype=np.float32).ravel())
    o.data.update()
def rot(q,theta,center=(0.,0.),ij=(0,2)):
    i,j=ij
    a,b=q[:,i]-center[0],q[:,j]-center[1]
    q[:,i]=a*cos(theta)-b*sin(theta)+center[0]
    q[:,j]=b*cos(theta)+a*sin(theta)+center[1]
    return q
def view(Q):
    return rot(Q.copy(),radians(-14),(0,0),(0,1))
s.render.use_persistent_data=True
if part=='body':
    lamp((.05,-1.2,-.65),26,(.5,.7,1),1.6)

gun=(z>59)&(z<93)&(x>30.5)&(y> -4)&(y<12)
aux=(z>68)&(z<112)&(x<11)&(y< -20)
arm=(z>70)&(z<90)&(x<9)&(y< -11)
strip=gun|aux|arm
def isolate(mask):
    import bmesh
    bm=bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not mask[v.index]],context='VERTS')
    bm.to_mesh(o.data)
    bm.free()
    # bmesh retains index order
    assert len(o.data.vertices)==sum(mask)

if part=='rifle':

    gun &= ((z>67)|(x>39)) & (x>31.7)
    isolate(gun)
    Q=P[gun].copy()
    Q=rot(Q,radians(15.1),(76,69))
    Q[:,0]=(Q[:,0]-55)*1.23
    Q[:,2]+=.65
    setmesh(Q)
    def plate(pos,dims,color,emit=0):
        bpy.ops.mesh.primitive_cube_add(location=tuple(np.array(pos)/142))
        u=bpy.context.object
        u.dimensions=tuple(np.array(dims)/142)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        bev=u.modifiers.new('edge','BEVEL')
        bev.width=.6/142
        bev.segments=2
        ma=bpy.data.materials.new('Enamel')
        ma.use_nodes=True
        bs=ma.node_tree.nodes.get('Principled BSDF')
        bs.inputs['Base Color'].default_value=(*color,1)
        bs.inputs['Metallic'].default_value=.62
        bs.inputs['Roughness'].default_value=.27
        bs.inputs['Emission Color'].default_value=(*color,1)
        bs.inputs['Emission Strength'].default_value=emit
        u.data.materials.append(ma)
    dark=(.03,.045,.08)
    gold=(.94,.24,.022)
    plate((-27,1,-.5),(17,10,13),dark)
    plate((-30,-4,0),(5,1,12),gold)
    plate((-23,-4.2,0),(6,1,8),(.08,.14,.19))
    plate((-15,1,7.8),(18,7,5),dark)
    plate((-6,1,7.8),(3.5,8,6.5),gold)
    plate((-4.4,.7,7.8),(1.4,8,4.2),(1,.018,.012),2)
    plate((29,1,0),(7.5,10.4,11),dark)
    plate((26,1,0),(2.2,10.7,11.5),gold)
    plate((32.6,0,0),(1.1,10,5),(1,.033,.004),2.3)
    plate((19,-3.6,0),(9,1,1.4),(.98,.095,.01),1.4)
    render('marksman',320,160,80/142)

else:

    isolate(~strip)
    P=P[~strip].copy()
    x,y,z=P.T
    def weight(d):
        t=np.clip(.5+.5*d,0,1)
        return (t*t*(3-2*t))[:,None]
    def pose(dz=0,pitch=0,neck=0,tail=0,t=0,trot=False,stomp=0,leap=0,aim=False):
        Q=rot(P.copy(),radians(pitch),(0,52))
        pivot=(30,115) if aim else (15,98)
        Q+=weight((z-106)/8 if aim else (z-98)/6)*(rot(Q.copy(),radians(neck),pivot)-Q)
        Q+=weight((-x-33)/6)*(rot(Q.copy(),radians(tail),(-34,54))-Q)
        Q[:,2]+=dz
        # Diagonal pairs. During stance keep foot speed opposite to travel.
        for i,(hip,knee,ankle,base) in enumerate([((21,52),(33,31),(38,6),32),((25,52),(41,31),(49,6),36),((-20,52),(-36,32),(-30,6),-25),((-15,52),(-20,32),(-13,6),-19)]):
            front=i<2
            near=i%2==0
            m=(z<54)&(x>-44)&((x-4)*(1 if front else -1)>0)&((y+4)*(-1 if near else 1)>0)
            hx,hz=hip
            kx,kz=knee
            ax,az=ankle
            dx,h=0.,0.
            if trot:
                u=(t+(0 if i in (0,3) else .5))%1
                if u<=.5:dx=15.6-62.4*u
                else:
                    f=(u-.5)*2
                    dx=-15.6*cos(pi*f)
                    h=(13 if front else 10)*sin(pi*f)**1.5
            if near and front:
                dx+=stomp*21
                h+=stomp*23
            dx+=leap*(-13 if front else 14)
            h+=leap*(22 if near else 16)
            A=np.array(ankle,dtype=float)
            K=np.array(knee,dtype=float)
            H=np.array(hip,dtype=float)
            r=radians(pitch)
            H1=np.array([hx*cos(r),52+dz+hx*sin(r)])
            A1=np.array([base+dx,az+h])
            u=A1-H1
            dist=np.linalg.norm(u)
            u/=dist
            # A short telescopic piston at the hip takes up the last few units.
            upper=max(np.linalg.norm(K-H),dist-np.linalg.norm(K-A)+.7)
            lower=np.linalg.norm(K-A)
            along=(upper**2-lower**2+dist**2)/(2*dist)
            K1=H1+u*along+np.array([-u[1],u[0]])*math.sqrt(max(0,upper**2-along**2))*(1 if front else -1)
            def bone(a,b,c,d):
                v=b-a
                w=d-c
                f=(P[m][:,[0,2]]-a)@v/(v@v)
                g=(P[m][:,[0,2]]-a)@np.array([-v[1],v[0]])/np.linalg.norm(v)
                return c+f[:,None]*w+g[:,None]*np.array([-w[1],w[0]])/np.linalg.norm(w)
            L=bone(H,K,H1,K1)
            L+=weight((32-z[m])/4)*(bone(K,A,K1,A1)-L)
            L+=weight((8-z[m])/3)*(P[m][:,[0,2]]-A+A1-L)
            L0=Q[m][:,[0,2]]
            L=L0+weight((51-z[m])/7)*(L-L0)
            Q[m,0],Q[m,2]=L.T
        Q=view(Q)
        Q[:,0]-=4
        Q[:,0]+=6*np.clip((-Q[:,0]-35)/34,0,1)
        Q[:,2]-=2
        return Q
    def frame(name,**kw):
        q=pose(**kw)
        setmesh(q)
        render(name,480,432,160/142)

    import json
    seq={}
    poses={}
    def clip(name,rate,loop,keys):
        frames=[]
        for params in keys:
            kw={k:round(v,4) for k,v in zip(('dz','pitch','neck','tail','t','trot','stomp','leap'),params) if v}
            if name.startswith('aim'): kw['aim']=True
            code=str(kw)
            if code not in poses:
                frame('pose%02d'%len(poses),**kw)
                poses[code]=len(poses)
            r=radians(kw.get('pitch',0))
            frames.append([poses[code],round(4-44*sin(r),1),round(-94-kw.get('dz',0)-9*sin(r),1),round(-kw.get('pitch',0),1)])
        seq[name]=[rate,loop,frames]
    clip("idle",7,True,[(1.15*sin(i*pi/6),0,2*sin(i*pi/6),8*sin(i*pi/6)) for i in range(12)])
    clip("trot",30,True,[(-1.8*cos(i*pi/4),1.4*sin(i*pi/4),-3-2*sin(i*pi/4),-6+6*sin(i*pi/4),i/16,1) for i in range(16)])
    clip("aim_in",24,False,[(-1,0,-2,3),(-3,-1,-3,5),(-2,-1,-6,3),(-1,0,-9,1)])
    clip("aim",1,False,[(0,0,-11,-1)])
    clip("aim_out",20,False,[(-1,0,-9,1),(-2,-1,-6,3),(-1,0,-2,3)])
    clip("stomp_up",22,False,[(0,6*t,-10*t,9*t,0,0,t) for t in [.06,.24,.5,.8,.96]])
    clip("stomp",30,False,[(0,6,-10,9,0,0,1)]*2+[(0,4,-9,8,0,0,.8),(-2,0,-5,5,0,0,.4),(-4,-3,-2,1,0,0,.14)])
    sink=[(-2,-1,-1,-3),(-5,-2,0,-6),(-8,-3,2,-9),(-10,-4,4,-11)]
    clip("crouch",24,False,sink)
    clip("land",25,False,[sink[-2],sink[-1],sink[-2],sink[1],sink[0],(1,1,-3,2),(0,0,0,0)])
    clip("settle",19,False,[sink[1],sink[0],(0,0,0,0)])
    clip("leap",13,False,[(0,5,-9,-8,0,0,.0,.3),(0,6,-8,-12,0,0,0,.65),(1,5,-6,-14,0,0,0,.9),(2,3,-6,-9,0,0,0,1),(1,0,-3,-4,0,0,0,1),(0,-3,0,3,0,0,0,.85),(0,-4,1,6,0,0,0,.6),(0,-5,2,10,0,0,0,.37)])
    (D/'seq.json').write_text(json.dumps(seq))
