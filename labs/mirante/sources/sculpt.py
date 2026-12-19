"""Build the original articulated GLB in Y-up coordinates. Requires numpy."""
import numpy as np,struct,json
from math import *
V=np.array
def unit(x):return x/max(np.linalg.norm(x),1e-9)
doc=dict(asset=dict(version='2.0',generator='Mirante'),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],bufferViews=[],accessors=[])
buf=bytearray()
def accessor(a,fmt,typ):
 a=np.array(a,dtype=fmt);b=a.tobytes()
 i=len(doc['accessors'])
 doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(b)))
 doc['accessors'].append(dict(bufferView=i,componentType=5126 if fmt=='f' else 5125,count=len(a),type=typ,min=a.min(axis=0).reshape(-1).tolist(),max=a.max(axis=0).reshape(-1).tolist()))
 buf.extend(b);return i
def part(name):
 global pos,nrm,col,idx
 pos=[];nrm=[];col=[];idx=[]
 doc['scenes'][0]['nodes'].append(len(doc['nodes']))
 doc['nodes'].append(dict(name=name,mesh=len(doc['meshes'])))
def finish():
 doc['meshes'].append(dict(primitives=[dict(attributes=dict(POSITION=accessor(pos,'f','VEC3'),NORMAL=accessor(nrm,'f','VEC3'),COLOR_0=accessor(col,'f','VEC4')),indices=accessor(idx,'I','SCALAR'))]))
def save(name):
 doc['buffers']=[dict(byteLength=len(buf))]
 data=json.dumps(doc,separators=(',',':')).encode()
 data+=b' '*(-len(data)%4)
 open(name+'.glb','wb').write(struct.pack('<4sIII4s',b'glTF',2,len(data)+len(buf)+28,len(data),b'JSON')+data+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
def patch(p,f,c):
 p=V(p);f=V(f);off=len(pos)
 a,b,d=p[f].transpose(1,0,2);n=np.cross(b-a,d-a)
 ns=np.zeros_like(p,dtype=float)
 for j in range(3):np.add.at(ns,f[:,j],n)
 ns=ns/np.maximum(np.linalg.norm(ns,axis=1)[:,None],1e-10)
 pos.extend(p);nrm.extend(ns);idx.extend(f.ravel()+off)
 col.extend([[int(c[i:i+2],16)/255 for i in [0,2,4]]+[1]]*len(p))
def shell(r,c,close=True):
 k=len(r[0]);f=[]
 for j in range(len(r)-1):
  for i in range(k):
   a=j*k+i;b=j*k+(i+1)%k;f.extend([[a,b,a+k],[b,b+k,a+k]])
 patch(np.vstack(r),f,c)
 if close:
  for pts,order in [(r[0],-1),(r[-1],1)]:patch(pts[::order],[[0,j,j+1] for j in range(1,k-1)],c)
def sweep(path,c,axis=(0,0,1),k=16,sq=1):
 rings=[];t=np.arange(k)*tau/k; sn=lambda a:np.sign(a)*abs(a)**sq
 for i,point in enumerate(path):
  tangent=unit(V(path[min(i+1,len(path)-1)][:3])-V(path[max(i-1,0)][:3]))
  u=unit(np.cross(tangent,axis));v=np.cross(u,tangent)
  rings.append(V(point[:3])+sn(np.sin(t))[:,None]*u*point[3]+sn(np.cos(t))[:,None]*v*point[-1])
 shell(rings,c)
def loft(c,r,k=16,sq=.77):
 sweep([(a[3] if len(a)>3 else 0,a[0],a[4] if len(a)>4 else 0,a[1],a[2]) for a in r],c,k=k,sq=sq)
def ell(c,x,y,z,w,h,d):
 loft(c,[(y+h*sin(t),w*cos(t),d*cos(t),x,z) for t in np.linspace(-1.56,1.56,14)],24,1)
def tube(c,a,b,r,k=12):
 sweep([(*a,r),(*b,r)],c,(0,1,0) if abs(a[1]-b[1])<abs(a[2]-b[2]) else (0,0,1),k)
def disk(c,x,y,z,r,d,k=12):tube(c,(x,y,z-d/2),(x,y,z+d/2),r,k)
A='121928';B='2d374d';D='485571';S='8e9db6';H='dce9f5';W='ffffff';R='ff1239';G='ffb681'
part('Head')
skin='ffceac';hair='39212a';mid='57302e';dark='211622'
def portrait(c,profile,k,power):
 t=np.arange(k)*tau/k
 x=np.sign(np.sin(t))*abs(np.sin(t))**power
 z=np.sign(np.cos(t))*abs(np.cos(t))**power
 rings=[]
 for row in profile:
  y,w,d=row[:3]
  rings.append(np.column_stack((w*x,np.full(k,y),z*d+(row[4] if len(row)>4 else 0))))
 shell(rings,c)
portrait(skin,[(-.301,.043,.048,0,.124),(-.283,.112,.13,0,.105),(-.236,.211,.207,0,.062),(-.157,.279,.272,0,.025),(-.05,.306,.307),(0.085,.312,.306),(.243,.26,.26),(.31,.12,.15)],48,.79)
for s in [-1,1]:
 ell(skin,s*.29,-.099,-.016,.064,.09,.052)
 ell('d87e68',s*.307,-.103,.021,.035,.052,.02)
# Facial details use the surface coordinates in metal.gdshader
ell(skin,0,-.147,.291,.02,.018,.023)
ell(dark,0,.065,-.083,.363,.363,.345)
ell(hair,0,.154,-.055,.379,.304,.377)
def lock(c,points):
 sweep([(x,y,z,w,w*.62) for x,y,z,w in points],c,k=10)
for s in [-1,1]:
 lock(dark,[(s*.18,.26,-.19,.172),(s*.27,.03,-.22,.134),(s*.24,-.24,-.26,.006)])
 lock(hair,[(s*.16,.32,-.12,.155),(s*.3,.13,-.12,.142),(s*.435,-.025,-.15,.004)])
 lock(mid,[(s*.074,.355,.072,.106),(s*.273,.238,.12,.135),(s*.32,.076,.145,.077),(s*.259,-.094,.156,.004)])
 lock(hair,[(s*.04,.391,.025,.09),(s*.24,.319,.035,.109),(s*.408,.317,-.07,.004)])
 lock(hair,[(s*.26,.17,.055,.083),(s*.324,.008,.07,.046),(s*.285,-.135,.104,.002)])
lock(mid,[(.16,.335,.11,.095),(.032,.231,.288,.119),(-.083,.119,.316,.087),(-.194,-.001,.302,.003)])
lock(hair,[(.07,.335,.147,.106),(-.112,.257,.23,.122),(-.257,.135,.251,.088),(-.333,.024,.202,.004)])
lock('67382e',[(.042,.32,.20,.077),(.146,.217,.293,.084),(.252,.039,.243,.003)])
lock(hair,[(.13,.29,.187,.07),(.058,.168,.322,.062),(-.014,.008,.339,.003)])
lock(hair,[(.135,.34,-.066,.089),(-.031,.413,-.031,.118),(-.153,.512,.057,.003)])
lock(mid,[(.115,.31,-.07,.08),(-.047,.397,.094,.107),(-.267,.378,.182,.068),(-.421,.284,.121,.001)])
lock('623729',[(.12,.31,.112,.088),(-.034,.352,.195,.108),(-.25,.286,.205,.085),(-.386,.144,.154,.003)])
lock('45232a',[(.14,.327,.143,.091),(.014,.226,.286,.081),(-.176,.198,.336,.067),(-.306,.095,.252,.004)])
lock(mid,[(.135,.38,-.11,.122),(.256,.321,-.132,.086),(.371,.336,-.071,.002)])
for s in [-1,1]:
 lock(dark,[(.277*s,.19,-.121,.09),(.33*s,.053,-.158,.101),(.359*s,-.133,-.195,.002)])
 lock(hair,[(.234*s,.28,-.098,.107),(.308*s,.195,-.207,.09),(.375*s,.198,-.295,.003)])
for x,y,z in [(-.22,.242,.302),(-.11,.214,.36),(-.046,.203,.376),(.128,.222,.346)]:
 lock('9d5740',[(x-.027,y-.018,z,.002),(x,y,z,.014),(x+.035,y+.021,z,.002)])
finish()
part('Torso')
loft(A,[(-.09,.146,.116),(-.039,.19,.127),(.115,.158,.097),(.29,.215,.13),(.412,.237,.152),(.483,.119,.101)])
for y in [.084,.144,.204]:
 loft(B,[(y,.145,.117),(y+.049,.178,.132),(y+.058,.173,.127)],12)
loft(D,[(-.018,.19,.139),(.033,.206,.146),(.068,.19,.14)],12)
disk(A,0,.025,.14,.06,.031,6);disk(S,0,.025,.158,.038,.01,6)
loft(D,[(.214,.166,.14),(.302,.249,.18),(.406,.244,.158),(.446,.199,.128)],12)
loft(S,[(.287,.206,.167),(.362,.255,.181),(.416,.237,.16),(.45,.167,.129)],12)
loft(S,[(.36,.245,.186),(.389,.245,.18),(.456,.163,.115)],12)
loft(A,[(.43,.135,.1),(.462,.163,.138),(.504,.144,.13),(.56,.1,.088)])
loft(B,[(.453,.155,.137),(.478,.176,.144),(.499,.159,.132)])
for c,z,r,d in [(A,.163,.118,.06),(S,.201,.096,.023),('7b0926',.22,.081,.016),(R,.234,.067,.015),('ffede4',.245,.039,.009)]:disk(c,0,.325,z,r,d,8)
finish()
for s,key in [(-1,'Near'),(1,'Far')]:
 part(key+'Arm')
 ell(A,0,-.092,0,.099,.194,.099)
 loft(D,[(-.074,.142,.126),(.026,.15,.134),(.092,.118,.105),(.124,.08,.079)],12)
 loft(H,[(-.024,.154,.146),(.037,.147,.14),(.098,.121,.115),(.132,.065,.073)],12)
 loft(S,[(-.057,.15,.135),(-.024,.158,.147),(.014,.153,.14)],12)
 tube(A,(s*.122,-.012,0),(s*.157,-.012,0),.062,8);tube(R,(s*.158,-.012,0),(s*.166,-.012,0),.03,8)
 loft(B,[(-.247,.081,.092),(-.224,.099,.091),(-.169,.088,.089)])
 finish()
 part(key+'Fore')
 ell(A,0,0,0,.085,.084,.086)
 loft(B,[(-.294,.079,.078),(-.15,.104,.11),(-.029,.076,.077)])
 loft(S,[(-.252,.091,.099),(-.15,.12,.126),(-.062,.1,.099),(-.047,.081,.089)],10)
 loft(H,[(-.163,.122,.13),(-.129,.117,.124),(-.071,.107,.105)],10)
 loft(D,[(-.287,.102,.096),(-.25,.105,.11),(-.21,.11,.113)],10)
 loft(R,[(-.262,.107,.11),(-.244,.108,.112)],10)
 finish()
 part(key+'Hand')
 ell(A,0,-.068,.015,.094,.095,.103);ell(B,-s*.036,-.046,.093,.055,.061,.051)
 for j in range(3):ell(D,s*.061,-.081,-.041+j*.061,.039,.062,.037)
 finish()
 part(key+'Thigh')
 ell(A,0,-.151,0,.123,.259,.129)
 loft(B,[(-.322,.093,.109),(-.162,.131,.134),(-.063,.135,.132)],12)
 loft(D,[(-.271,.114,.121),(-.144,.139,.142),(-.089,.139,.136)],12)
 tube(R,(s*.119,-.186,0),(s*.14,-.186,0),.028,8)
 loft(S,[(-.147,.14,.143),(-.111,.14,.14)],12)
 finish()
 part(key+'Shin')
 ell(A,0,-.019,0,.112,.112,.112)
 loft(B,[(-.389,.095,.106),(-.318,.124,.121),(-.139,.148,.147),(-.052,.111,.122)],12)
 loft(S,[(-.292,.115,.126,0,.02),(-.162,.151,.154),(-.088,.135,.129)],12)
 loft(B,[(-.286,.136,.134),(-.218,.145,.148),(-.185,.136,.149)],12)
 loft(D,[(-.328,.123,.128),(-.285,.133,.144),(-.23,.134,.139)],12)
 ell(H,0,-.049,.094,.106,.12,.069)
 disk(D,0,-.057,.155,.052,.014,6)
 finish()
 part(key+'Foot')
 loft(A,[(-.106,.115,.193,0,.063),(-.094,.141,.228,0,.064),(-.043,.144,.232,0,.064)],16,.52)
 loft(S,[(-.048,.147,.23,0,.064),(.003,.141,.222,0,.059),(.055,.122,.145,0,.012),(.11,.106,.111)],16,.54)
 loft(D,[(-.052,.146,.185,0,.018),(.022,.145,.174,0,.02),(.093,.107,.118)],16,.53)
 tube(A,(.0,.027,-.11),(.0,.027,-.148),.068,8);disk(R,0,.027,-.151,.046,.008)
 finish()
part('Buster')
for c,y0,y1,r in [(A,-.3,.01,.124),(D,-.244,-.027,.14),(S,-.216,-.063,.149),(H,-.139,-.07,.153),(A,-.28,-.214,.141),(R,-.278,-.248,.143),(S,-.307,-.28,.131),(A,-.316,-.305,.102),(R,-.32,-.315,.074),(W,-.322,-.32,.045)]:
 loft(c,[(y0,r,r),(y1,r,r)],12)
finish()
save('miguel')
