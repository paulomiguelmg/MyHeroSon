# Recolore a armadura de um sprite sheet (quadros 64x64) para tons de grafite,
# realça os circuitos vermelhos e deixa a cabeça (28 px do topo de cada quadro) intacta.
# Uso: python tools/recolor_armor.py entrada.png saida.png previa.png
import sys, colorsys
from PIL import Image
src, dst, prev = sys.argv[1], sys.argv[2], sys.argv[3]
a=Image.open(src).convert('RGBA'); px=a.load(); out=a.copy(); o=out.load()
W,H=a.size
ramp=[(0x22,0x22,0x28),(0x33,0x34,0x3c),(0x4e,0x50,0x5a),(0x78,0x7a,0x86),(0xa8,0xaa,0xb6)]
cuts=[22,50,95,170]
def tr(x,y): return x<0 or y<0 or x>=W or y>=H or px[x,y][3]==0
for R in range(H//64):
  for C in range(W//64):
    x0,y0=C*64,R*64
    bb=a.crop((x0,y0,x0+64,y0+64)).getbbox()
    if not bb: continue
    for y in range(y0+bb[1]+28,y0+64):
      for x in range(x0,x0+64):
        r,g,b,al=px[x,y]
        if al==0: continue
        h,l,s=colorsys.rgb_to_hls(r/255,g/255,b/255)
        if (h<0.03 or h>0.94) and s>0.4 and r>50:
          o[x,y]=(min(255,int(r*1.4)+30),int(g*0.9),int(b*0.9),255); continue
        if 0.03<h<0.14 and s>0.3 and l>0.35: continue
        v=max(r,g,b)
        if v<10 or any(tr(x+dx,y+dy) for dx,dy in((1,0),(-1,0),(0,1),(0,-1))):
          o[x,y]=(0x14,0x10,0x16,255); continue
        i=sum(v>=c for c in cuts)
        o[x,y]=ramp[i]+(255,)
out.save(dst)
bg=Image.new('RGBA',(W*2+8,H),(30,32,44,255)); bg.alpha_composite(a,(0,0)); bg.alpha_composite(out,(W+8,0))
bg.resize((bg.width*4,bg.height*4),Image.NEAREST).save(prev)
