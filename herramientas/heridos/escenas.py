import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from componer import *; from dibujar import dibujar
def cierre(m,s=3.5):
    m=quedarse(m,s); n=len(m); t=n/FPS; w=1-.75*rampa(n,t-s-1,t-.4); return w,m
def herido(nombre,partes,g,sem,s=3.5):
    m=centrar(escena(partes,nombre)); w,m=cierre(m,s); return dolor(m,g,sem,w*rampa(len(m),.8,1.8))
S={}
S['HeridoDeEspaldas']=herido('espaldas',[('90_18',.62,1.7,1.0,0,False,0),('111_21',5.6,9.8,1.25,.35,None,1.2),('77_18',1.6,4.5,.95,.5,None,.8),('77_18',1.2,4.5,-1.5,.25,None,0),('111_21',11.0,13.2,.55,.7,None,.6)],2.2,1)
S['HeridoDeRodillas']=herido('rodillas',[('113_08',1.05,4.6,1.7,0,False,0),('140_08',.9,3.3,1.0,.5,None,.5),('140_08',.6,3.3,-1.35,.2,None,0),('111_21',6.4,10.8,1.0,.5,None,1.2),('111_21',10.8,12.5,.5,.3,None,.3)],2.2,2)
S['HeridoQueSeVa']=herido('se va',[('139_16',.95,3.35,-1.35,0,False,0),('139_16',.8,2.25,.8,.3,None,.2),('111_03',5.2,10.0,.8,.45,None,.7),('111_03',5.4,9.6,.68,.4,None,1.0),('139_16',.8,2.3,-1.0,.45,None,.5),('139_16',.3,.9,.4,.2,None,.2)],1.6,3)
S['HeridoALosPasos']=herido('a los pasos',[('91_26',3.0,6.2,1.35,0,False,0),('113_08',1.1,4.6,1.35,.4,None,.4),('111_21',6.4,10.8,.9,.5,None,1.2),('77_18',1.4,4.3,.85,.5,None,.8),('77_18',1.0,4.3,-1.6,.25,None,0)],2.2,4)
# Ramón y los compañeros: todo gira alrededor de la misma postura sentada
base=escena([('82_05',2.0,6.6,.9,0,False,0),('82_05',2.4,6.4,-.9,.5,False,.4)],'sentado'); base=centrar(base)
n=len(base); borde=rampa(n,.0,.8)*(1-rampa(n,n/FPS-1.5,n/FPS-.7))
sent=bucle(dolor(base,4.0,5,borde),.6); S['HeridoSentado']=centrar(sent)
P0=S['HeridoSentado']
def hacia_sentado(partes,nombre,seg=1.0,vuelta=False):
    m=escena(partes,nombre); k=int(seg*FPS); m,c=unir(m,P0.corte(0,k+2),k); f=frente(m,-1)-frente(P0,k+1); f=(f+np.pi)%(2*np.pi)-np.pi
    m=centrar(m); f1=frente(m,-1)-frente(P0,k+1); f1=(f1+np.pi)%(2*np.pi)-np.pi; d=m.p[-1]-P0.p[k+1]; t=len(m); w=rampa(t,.3,t/FPS-.3)
    q=m.q.copy(); p=m.p.copy()
    for i in range(t):
        r=R.from_euler('y',-f1*w[i]); q[i]=(r*R.from_quat(q[i])).as_quat(); p[i]=p[i].copy()
        y=p[i,1]; p[i]=r.apply(p[i]); p[i,1]=y
    d=p[-1]-P0.p[k+1]; d[1]=0; p-=d*w[:,None]; print(nombre,'corrige giro %.0f y %.2f m en %.1f s'%(np.degrees(f1),np.hypot(d[0],d[2]),t/FPS)); return M(q,p)
S['HeridoCae']=hacia_sentado([('90_18',.62,1.7,1.0,0,False,0),('111_21',6.2,9.6,1.1,.4,None,1.0),('140_08',.9,3.0,.8,.5,None,.6)],'cae',1.0)
S['HeridoSeSienta']=hacia_sentado([('111_12',1.25,3.6,1.7,0,False,0),('111_12',3.6,5.8,1.3,.2,None,0)],'se sienta',.8)
z=S['HeridoSeSienta']; S['HeridoSeLevanta']=z.ritmo(-1.25)
n=int(4.8*FPS); b=P0.en(np.linspace(0,n-1,n))
def levanta_el_brazo(m,peso):
    """Alza el brazo izquierdo y lo agita: apunta el brazo y el antebrazo, vistos desde el pecho."""
    q=m.q.copy(); t=np.arange(len(m))/FPS; T=R.from_quat(m.q[:,IX['thorax']]); vaiven=np.sin(t*2*np.pi*1.05+.5*ruido(len(m),1.1,7)); r=ruido(len(m),.8,8)
    va={'lclavicle':(np.stack([1+0*t,.45+0*t,.05+0*t],1)),'lhumerus':np.stack([.42+.08*vaiven,.9+.05*r,.42+.06*r],1),'lradius':np.stack([.05+.42*vaiven,1+0*t,.22+.1*r],1),'lwrist':np.stack([-.05+.62*vaiven,1+0*t,.2+.1*r],1)}
    ult=None
    for j in hijos('lclavicle'):
        n=NOM[j]
        if n in va: ult=va[n]/np.linalg.norm(va[n],axis=1,keepdims=True)
        eje=np.cross([1,0,0],ult); an=np.arccos(np.clip(ult[:,0],-1,1)); b=T*R.from_rotvec(eje/np.linalg.norm(eje,axis=1,keepdims=True)*an[:,None])
        a=R.from_quat(m.q[:,j]); q[:,j]=(R.from_rotvec((b*a.inv()).as_rotvec()*peso[:,None])*a).as_quat()
    return M(q,m.p)
ayu=levanta_el_brazo(b,rampa(n,.15,.95)*(1-rampa(n,3.5,4.5)));S['HeridoPideAyuda']=ayu
# Rengueando, en el lugar
def en_el_lugar(f,a,b,mn,mx,vueltas=1):
    m=mejor_ciclo(f,a,b,mn,mx); d=m.p[-1]-m.p[0]; v=np.hypot(d[0],d[2])/((len(m)-1)/FPS); yaw=np.arctan2(d[0],d[2]); m=m.gira(-yaw,0); t=np.linspace(0,1,len(m))[:,None]
    q=m.q.copy(); k=6
    for j in range(k):  # funde el final con el comienzo
        w=(j+1)/(k+1); i=len(m)-k+j; a=R.from_quat(q[i]); q[i]=(R.from_rotvec((R.from_quat(m.q[0])*a.inv()).as_rotvec()*w)*a).as_quat() if j==k-1 else q[i]
    p=m.p-t*(m.p[-1]-m.p[0]); p[:,[0,2]]-=p[:,[0,2]].mean(0); print(f,'velocidad',round(v,3),'dura',(len(m)-1)/FPS); return M(q,p)
S['HeridoDelHombro']=en_el_lugar('91_24',12,30,1.4,2.2)
S['HeridoRenguea']=en_el_lugar('77_20',3,25,1.2,1.8)
for k in ('HeridoDeEspaldas','HeridoDeRodillas','HeridoQueSeVa','HeridoALosPasos'): S[k+'2']=S[k].espejo()
ANDA=('HeridoDeEspaldas','HeridoDeRodillas','HeridoQueSeVa','HeridoALosPasos')
import gzip; J={}
for k,v in S.items():
    d=dict(q=np.round(v.q,5).tolist(),p=np.round(v.p,4).tolist(),anda=k.startswith(ANDA),bucle=k in('HeridoSentado','HeridoDelHombro','HeridoRenguea')); J[k]=d
    print(k,round(len(v)/30,1))
json.dump(dict(huesos=NOM,padres=PA,reposo=[r[2] for r in REP],escenas=J),open(CAPTURAS+'/escenas.json','w'))
if len(sys.argv)>1:
    for k in S:
        if not k.endswith('2'): dibujar(S[k],.5,f'{CAPTURAS}/h/{k}.png')
