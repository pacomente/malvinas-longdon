import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from componer import *; from PIL import Image,ImageDraw
def dibujar(m,cada,sal,fijo=False):
    X=m.fk(); W,H=170,130; cols=11; idx=range(0,len(m),max(1,int(cada*FPS))); fil=-(-len(idx)//cols); im=Image.new('RGB',(W*cols,2*H*fil),'white'); d=ImageDraw.Draw(im)
    for k,i in enumerate(idx):
        for v,(ax,s) in enumerate(((0,1),(2,1))):
            ox=(k%cols)*W; oy=(k//cols)*2*H+v*H; g=X[i,:,1].min(); f=lambda p:(ox+W/2+(p[ax]-X[i,0,ax])*66,oy+H-6-(p[1]-g)*66)
            for a in range(1,N): n=NOM[a]; d.line([f(X[i,a]),f(X[i,PA[a]])],fill=(200,0,0) if n[0]=='r' else (0,0,200) if n[0]=='l' and n not in('lowerback','lowerneck') else (0,0,0),width=3-v)
            d.line([(ox,oy+H-6),(ox+W,oy+H-6)],fill=(190,190,190))
        d.text((ox+3,(k//cols)*2*H+2),'%.1f'%(i/FPS),fill=(0,120,0))
    im.save(sal)
