import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from pasar import *; from PIL import Image,ImageDraw
pad={r[0]:(REP[r[1]][0] if r[1]>=0 else None) for r in REP}
def hoja(f,cada,sal,ini=0,fin=1e9):
    D,P,fps=abrir(f); n=len(P['root']); W,H=210,150; cols=9
    idx=[int(t*fps) for t in np.arange(ini,min(fin,n/fps),cada)]; fil=-(-len(idx)//cols)
    im=Image.new('RGB',(W*cols,H*2*fil),'white'); d=ImageDraw.Draw(im)
    for k,i in enumerate(idx):
        c=P['root'][i]
        for v,(ax,s) in enumerate(((0,1),(2,1))):
            ox=(k%cols)*W; oy=(k//cols)*2*H+v*H
            f2=lambda p:(ox+W/2+(p[ax]-c[ax])*75, oy+H-8-p[1]*75)
            for a,b in pad.items():
                if b: d.line([f2(P[a][i]),f2(P[b][i])],fill=(200,0,0) if a[0]=='r' and a!='root' else (0,0,200) if a[0]=='l' and a not in('lowerback','lowerneck') else (0,0,0),width=3 if v==0 else 2)
            d.line([(ox,oy+H-8),(ox+W,oy+H-8)],fill=(180,180,180))
        d.text((ox+3,(k//cols)*2*H+2),'%.1f'%(i/fps),fill=(0,120,0))
    im.save(sal)
if __name__=='__main__':
    a=sys.argv; hoja(a[1],float(a[2]),a[3],*(float(x) for x in a[4:]))
