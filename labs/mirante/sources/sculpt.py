"""Skin the static Tripo turnaround in Y-up GLB space, using its own fitted landmarks."""
import json, struct, sys
import numpy as np

def read_glb(filename):
    with open(filename,'rb') as f:
        magic, version, _, size, _=struct.unpack('<4sIII4s', f.read(20))
        assert magic==b'glTF' and version==2
        doc=json.loads(f.read(size))
        f.read(8)
        return doc,bytearray(f.read())

doc,buf=read_glb(sys.argv[1])
def read(k, fmt, stride):
    a=doc['accessors'][k]
    view=doc['bufferViews'][a['bufferView']]
    offset=view.get('byteOffset',0)+a.get('byteOffset',0)
    return np.frombuffer(buf,dtype=fmt,count=a['count']*stride,offset=offset).reshape(-1,stride)

def append(values, fmt, kind, typ):
    values=np.ascontiguousarray(values,dtype=fmt)
    buf.extend(b'\0'*(-len(buf)%4))
    doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=values.nbytes))
    buf.extend(values.tobytes())
    doc['accessors'].append(dict(bufferView=len(doc['bufferViews'])-1,componentType=kind,count=len(values),type=typ))
    return len(doc['accessors'])-1

def save():
    doc['buffers']=[dict(byteLength=len(buf))]
    data=json.dumps(doc,separators=(',',':')).encode()
    data+=b' '*(-len(data)%4)
    with open(sys.argv[2],'wb') as f:
        f.write(struct.pack('<4sIII4s',b'glTF',2,len(data)+len(buf)+28,len(data),b'JSON'))
        f.write(data)
        f.write(struct.pack('<I4s',len(buf),b'BIN\0'))
        f.write(buf)

# Neutralise asset names so that the imported scene has predictable paths.
doc['meshes'][0]['name']='Zane'
doc['meshes'][0].pop('extras',None)
doc['materials'][0]['name']='Traje'
for im,name in zip(doc['images'],['MiguelCor','MiguelPBR','MiguelNormal']):
    im['name']=name
a=doc['meshes'][0]['primitives'][0]['attributes']
points=read(a['POSITION'],'f',3)
assert points.shape==(30871,3), 'Expected the approved Mirante turnaround'
for key,fmt,n in [('POSITION','f',3),('NORMAL','f',3),('TANGENT','b',4)]:
    v=read(a[key],fmt,n)
    v[:,:3]=v[:,[2,1,0]]*[-1,1,1]
    if key=='POSITION': v[:]=v*2.32+[0,1.16,0]
    doc['accessors'][a[key]].update(min=v.min(0).tolist(),max=v.max(0).tolist())
x,y,z=points.T
u=np.abs(x)
def ramp(v,lo,hi):
    t=np.clip((v-lo)/(hi-lo),0,1)
    return t*t*(3-2*t)
bones=[]
offsets=[]
weights=[]
def joint(name,parent,origin,weight):
    i=len(bones)
    if parent is not None: bones[parent].setdefault('children',[]).append(i)
    shift=np.array(origin)-(offsets[parent] if parent is not None else np.zeros(3))
    bones.append(dict(name=name,translation=shift.tolist()))
    offsets.append(np.array(origin))
    weights.append(weight)
    return i

# Place the seams inside flexible black fabric, not on the armour rims.
# The chin overhangs the neck seam. Keep its underside on the skull,
# feathering only behind the jaw and clear of the shoulder plates.
jaw=ramp(y,1.33,1.349)*ramp(z,.092,.15)*(1-ramp(u,.157,.21))
head=np.maximum(ramp(y,1.315,1.389),jaw)
arm=(1-head)*ramp(u+.54*(y-1.18),.174,.249)*ramp(y,.52,.605)
leg=(1-arm)*(1-ramp(y,.662+.24*u,.791+.23*u))
body=1-head-arm-leg
spine=ramp(y,.853,1.04)
root=joint('Hip',None,(0,.793,-.024),body*(1-spine))
chest=joint('Chest',root,(0,.919,-.015),body*spine)
neck=np.maximum(ramp(y,1.334,1.39),jaw)
collar=joint('Neck',chest,(0,1.28,-.024),head*(1-neck))
tuft=ramp(y,1.891,2.30)*ramp(-z,-.33,-.008)
skull=joint('Head',collar,(0,1.354,-.019),head*neck*(1-tuft))
joint('Hair',skull,(0,1.92,-.057),head*neck*tuft)
for s,label in [(-1,'R'),(1,'L')]:
    side=(s*x>=0)
    l=leg*side
    b=arm*side
    # Follow the diagonal of the A-pose, rather than slicing the elbow horizontally.
    along=.707107*(u-.289+1.235-y)
    shoulder=ramp(along,-.027,.109)
    elbow=ramp(along,.191,.282)
    wrist=ramp(along,.432,.52)
    grip=ramp(along,.552,.646)
    clav=joint(label+'Shoulder',chest,(s*.143,1.218,-.016),b*(1-shoulder))
    upper=joint(label+'Arm',clav,(s*.288,1.236,-.029),b*shoulder*(1-elbow))
    lower=joint(label+'Forearm',upper,(s*.43,1.053,-.055),b*elbow*(1-wrist))
    hand=joint(label+'Hand',lower,(s*.601,.883,-.035),b*wrist*(1-grip))
    joint(label+'Grip',hand,(s*.672,.799,-.027),b*grip)
    knee=ramp(y+.145*z,.409,.538)
    ankle=ramp(y-.16*z,.111,.207)
    thigh=joint(label+'Thigh',root,(s*.125,.773,-.022),l*knee)
    shin=joint(label+'Shin',thigh,(s*.188,.478,.01),l*(1-knee)*ankle)
    joint(label+'Foot',shin,(s*.25,.158,-.053),l*(1-ankle))
w=np.stack(weights,axis=1)
chin=(y>=1.35)&(y<1.39)&(z>.18)&(u<.155)
assert chin.any() and np.all(w[chin,skull]==1), 'Chin must follow Head rigidly'
assert w.min()>-1e-5 and np.allclose(w.sum(1),1,atol=.0001)
ids=np.argsort(-w,axis=1)[:,:4]
mw=np.take_along_axis(w,ids,axis=1)
mw/=mw.sum(1,keepdims=True)
buf=bytearray(buf)
tangent=read(a['TANGENT'],'b',4).astype('f')/127.0
a['TANGENT']=append(tangent,'f',5126,'VEC4')
doc.pop('extensionsUsed',None)
doc.pop('extensionsRequired',None)
a['JOINTS_0']=append(ids,'B',5121,'VEC4')
a['WEIGHTS_0']=append(mw,'f',5126,'VEC4')
inv=np.tile(np.eye(4),(len(bones),1,1))
inv[:,3,:3]=-np.array(offsets)
doc['skins']=[dict(name='ZaneRig',inverseBindMatrices=append(inv,'f',5126,'MAT4'),skeleton=0,joints=list(range(len(bones))))]
doc['scenes']=[dict(name='Miguel',nodes=[0,len(bones)])]
doc['nodes']=bones+[dict(name='Corpo',mesh=0,skin=0)]
print('Skin:',len(bones),'bones,',len(points),'vertices')
save()
