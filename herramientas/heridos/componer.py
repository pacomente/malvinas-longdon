"""Encadena pedazos de capturas en una sola escena: alinea cada uno con donde quedó el anterior y busca el cuadro que más se le parece."""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import os,json,numpy as np
from pasar import de_glb,de_h5,REP,NOM,CAPTURAS
from scipy.spatial.transform import Rotation as R, Slerp
FPS=30; N=len(NOM); IX={n:i for i,n in enumerate(NOM)}
PA=[r[1] for r in REP]; OFF=[np.array(r[2])-(np.array(REP[r[1]][2]) if r[1]>=0 else 0) for r in REP]
ESP=[IX[('r'+n[1:]) if n[0]=='l' and ('r'+n[1:]) in IX else ('l'+n[1:]) if n[0]=='r' and n!='root' and ('l'+n[1:]) in IX else n] for n in NOM]
CLAVE=[IX[n] for n in ('lfemur','rfemur','ltibia','rtibia','lfoot','rfoot','thorax','head','lhumerus','rhumerus','lradius','rradius','lwrist','rwrist')]
_c={}
class M:  # q: cuadros x huesos x 4 (giro en el mundo desde la T); p: cadera
    def __init__(s,q,p): s.q,s.p=q,p
    def __len__(s): return len(s.q)
    def fk(s):
        X=np.zeros((len(s),N,3)); X[:,0]=s.p
        for i in range(1,N): X[:,i]=X[:,PA[i]]+R.from_quat(s.q[:,PA[i]]).apply(OFF[i])
        return X
    def corte(s,a,b): return M(s.q[a:b],s.p[a:b])
    def gira(s,yaw,lleva):
        r=R.from_euler('y',yaw); q=(r*R.from_quat(s.q.reshape(-1,4))).as_quat().reshape(s.q.shape); return M(q,r.apply(s.p)+lleva)
    def espejo(s): return M(s.q[:,ESP]*np.array([1,-1,-1,1]),s.p*np.array([-1,1,1]))
    def ritmo(s,v):
        """v: velocidad, negativa va para atrás; o una función del avance 0..1"""
        n=len(s); a=s if (v if np.isscalar(v) else 1)>0 else M(s.q[::-1],s.p[::-1]); m=max(2,int(round(n/abs(v))))
        return a.en(np.linspace(0,n-1,m))
    def en(s,t):
        k=np.arange(len(s)); q=np.stack([Slerp(k,R.from_quat(s.q[:,i]))(t).as_quat() for i in range(N)],1)
        return M(q,np.stack([np.interp(t,k,s.p[:,i]) for i in range(3)],1))
def cargar(f):
    if f not in _c:
        if f.startswith('CMU'): D,P,fps=de_h5(f)
        else: D,P,fps=de_glb(CAPTURAS+'/sk/'+[x for x in os.listdir(CAPTURAS+'/sk') if x.startswith(f+'-')][0])
        q=np.stack([D[n].as_quat() for n in NOM],1); p=np.array(P['root']); 
        leg=np.linalg.norm(P['ltibia'][0]-P['lfemur'][0])+np.linalg.norm(P['lfoot'][0]-P['ltibia'][0]); mio=np.linalg.norm(OFF[3])+np.linalg.norm(OFF[4])
        m=M(q,p*mio/leg); n=int(len(m)*FPS/fps); _c[f]=m.en(np.linspace(0,len(m)-1,n))
    return _c[f]
def forma(m): X=m.fk(); return X[:,CLAVE]-X[:,:1]
def pega(a,b):  # giro que mejor pone la forma b sobre la a
    return np.arctan2((b[...,2]*a[...,0]-b[...,0]*a[...,2]).sum(-1),(b[...,0]*a[...,0]+b[...,2]*a[...,2]).sum(-1))
def costo(a,B):
    y=pega(a[None],B); c,s=np.cos(y)[:,None],np.sin(y)[:,None]
    r=np.stack([B[...,0]*c+B[...,2]*s,B[...,1],-B[...,0]*s+B[...,2]*c],-1); return np.sqrt(((r-a)**2).sum(-1)).mean(-1),y
def unir(m,b,mez):
    k=min(mez,len(m)-1,len(b)-1); a0=forma(m.corte(-k-1,len(m)))[k//2]; b0=forma(b.corte(0,k+1))[k//2]
    c,y=costo(a0,b0[None]); b=b.gira(y[0],0); d=m.p[len(m)-1-k+k//2]-b.p[k//2]; d[1]=0; b=b.gira(0,d)
    w=np.linspace(0,1,k+2)[1:-1]; w=w*w*(3-2*w); q0,q1=m.q[-k:],b.q[:k]; q1=q1*np.where((q0*q1).sum(-1,keepdims=True)<0,-1,1); W=w[:,None,None]
    qm=np.zeros_like(q0)
    for i in range(k):
        r=R.from_quat(q0[i]); qm[i]=(R.from_rotvec((R.from_quat(q1[i])*r.inv()).as_rotvec()*w[i])*r).as_quat()
    pm=m.p[-k:]*(1-w[:,None])+b.p[:k]*w[:,None]
    return M(np.concatenate([m.q[:-k],qm,b.q[k:]]),np.concatenate([m.p[:-k],pm,b.p[k:]])),float(c[0])
def escena(partes,cuenta=''):
    """cada parte: (captura, desde, hasta, velocidad, mezcla en s, espejo o None=el que más se parezca, holgura en s para buscar el empalme)"""
    m=None
    for cl,a,b,v,mez,esp,hol in partes:
        c=cargar(cl); opciones=[]
        for e in ([False,True] if esp is None else [esp]):
            s=c.espejo() if e else c; i,j=int(a*FPS),min(len(c),int(b*FPS)); h=int(hol*FPS)
            if m is None: opciones.append((0,s.corte(i,j),e)); continue
            fin=forma(m.corte(-1,len(m)))[0]
            r=(range(max(0,i-h),min(j-6,i+h)+1) if v>0 else range(max(i+6,j-h),min(len(c),j+h)+1)); r=list(r)
            F=forma(s); C,_=costo(fin,F[[min(x if v>0 else x-1,len(c)-1) for x in r]]); k=int(np.argmin(C))
            opciones.append((C[k],s.corte(r[k],j) if v>0 else s.corte(i,r[k]),e))
        o=min(opciones,key=lambda x:x[0]); x=o[1].ritmo(v)
        if m is None: m=x; print(cuenta,cl,len(x)/FPS); continue
        m,cc=unir(m,x,int(mez*FPS)); print(cuenta,cl,'espejo' if o[2] else '','empalme %.3f / %.3f m'%(o[0],cc),'hasta %.1f s'%(len(m)/FPS))
    return m
def bucle(m,mez):
    k=int(mez*FPS); cola=m.corte(len(m)-k,len(m)); cuerpo=m.corte(0,len(m)-k)
    # el final se funde con el comienzo
    r,_=unir(M(np.concatenate([cuerpo.q,cola.q]),np.concatenate([cuerpo.p,cola.p])),m.corte(0,k+1),k); return r.corte(k,len(r)-1) if len(r)>2*k else r
def mejor_ciclo(f,a,b,mn,mx,esp=False):
    c=cargar(f); c=c.espejo() if esp else c; F=forma(c); b=min(b,len(c)/FPS-.2); best=(9,)
    for i in range(int(a*FPS),int((b-mn)*FPS),1):
        js=np.arange(i+int(mn*FPS),min(int(b*FPS),i+int(mx*FPS)))
        if len(js)==0: continue
        C,_=costo(F[i],F[js]); C2,_=costo(F[i+3],F[np.minimum(js+3,len(F)-1)]); k=int(np.argmin(C+C2)); 
        if C[k]+C2[k]<best[0]: best=(C[k]+C2[k],i,js[k])
    print('ciclo',f,best[0]/2,best[1]/FPS,best[2]/FPS); return c.corte(best[1],best[2]+1)
def hijos(n):
    r=[IX[n]]
    for i in range(N):
        if PA[i] in r and i not in r: r.append(i)
    return r
def ruido(n,seg,sem):
    g=np.random.RandomState(sem); k=max(4,int(n/FPS/seg)+4); from numpy import interp
    from scipy.interpolate import CubicSpline
    return np.clip(CubicSpline(np.arange(k),g.randn(k)*.6)(np.arange(n)/FPS/seg),-1.6,1.6)
def dolor(m,grados,sem=1,peso=None,resp=.42):
    """Respira agitado y se le tensa la espalda: gira la espalda un poco, y con ella todo lo que cuelga."""
    n=len(m); t=np.arange(n)/FPS; w=np.ones(n) if peso is None else peso; q=m.q.copy()
    fase=np.cumsum(resp+.08*ruido(n,2.5,sem+9))/FPS*2*np.pi
    for hueso,g,s in (('lowerback',.5,1),('upperback',.6,2),('thorax',.5,3),('lowerneck',1.1,4),('head',1.0,5)):
        ej=np.stack([ruido(n,.9,sem*10+s)+.55*np.sin(fase+s*.3),.7*ruido(n,1.3,sem*20+s),.7*ruido(n,1.1,sem*30+s)],1)*np.radians(grados*g)*w[:,None]
        i=IX[hueso]; G=R.from_quat(q[:,i]); d=G*R.from_rotvec(ej)*G.inv()
        for j in hijos(hueso): q[:,j]=(d*R.from_quat(q[:,j])).as_quat()
    return M(q,m.p)
def brazo(m,otro,lado,peso):
    """Le pone a m el brazo de otra captura, visto desde el pecho."""
    q=m.q.copy(); o=otro.en(np.linspace(0,len(otro)-1,len(m))); T=R.from_quat(m.q[:,IX['thorax']])*R.from_quat(o.q[:,IX['thorax']]).inv()
    for j in hijos(lado+'clavicle'):
        a=R.from_quat(m.q[:,j]); b=T*R.from_quat(o.q[:,j]); q[:,j]=(R.from_rotvec((b*a.inv()).as_rotvec()*peso[:,None])*a).as_quat()
    return M(q,m.p)
def frente(m,i=0):
    d=R.from_quat(m.q[i,IX['root']]).apply([0,0,1]); 
    if abs(d[1])>.8: d=R.from_quat(m.q[i,IX['root']]).apply([0,1,0])
    return np.arctan2(d[0],d[2])
def centrar(m,i=0,yaw=None):
    m=m.gira(-(frente(m,i) if yaw is None else yaw),0); d=m.p[i].copy(); d[1]=0; return M(m.q,m.p-d)
def quedarse(m,s):
    n=int(s*FPS); return M(np.concatenate([m.q,np.repeat(m.q[-1:],n,0)]),np.concatenate([m.p,np.repeat(m.p[-1:],n,0)]))
def rampa(n,a,b): t=np.clip((np.arange(n)/FPS-a)/(b-a),0,1); return t*t*(3-2*t)
