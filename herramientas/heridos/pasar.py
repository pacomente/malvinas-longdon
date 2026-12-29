"""De una captura (h5 de dm_control o glb de esqueleto) a un json: giros en el mundo desde la T, y la cadera. Y arriba, frente a +Z, 30 cuadros."""
import os,sys,json,struct,numpy as np
from scipy.spatial.transform import Rotation as R, Slerp
CAPTURAS=os.environ.get('CAPTURAS','/tmp/moc')
REP=json.load(open(CAPTURAS+'/reposo.json')); NOM=[r[0] for r in REP]
def de_h5(clip):
    import h5py
    g=h5py.File(CAPTURAS+'/dm/20.h5','r')[clip]['walkers/walker_0']
    p=g['body_positions'][:].reshape(31,3,-1).transpose(2,0,1); q=g['body_quaternions'][:].reshape(31,4,-1).transpose(2,0,1)
    C=R.from_euler('x',-90,degrees=True); n=len(p); D={}
    for i,r in enumerate(REP):
        D[r[0]]=C*R.from_quat(q[:,i][:,[1,2,3,0]])*R.from_quat(r[3]).inv()
    P={r[0]:C.apply(p[:,i]) for i,r in enumerate(REP)}
    return D,P,1/0.03
def de_glb(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); k={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]
        return np.frombuffer(B,'<f4',a['count']*k,o).reshape(-1,k)
    N=j['nodes']; T={}; 
    for c in j['animations'][0]['channels']:
        s=j['animations'][0]['samplers'][c['sampler']]; T[(c['target']['node'],c['target']['path'])]=(acc(s['input'])[:,0],acc(s['output']))
    t=max((x[0] for x in T.values()),key=len); m=len(t); D={};P={}
    def rec(i,Q,X):
        x=N[i]; off=np.array(x.get('translation',[0,0,0]))
        X=X+(Q.apply(off) if (i,'translation') not in T else Q.apply(np.stack([np.interp(t,T[(i,'translation')][0],T[(i,'translation')][1][:,k]) for k in range(3)],1)))
        if (i,'rotation') in T:
            a,q=T[(i,'rotation')]; r=R.from_quat(q); Q=Q*(Slerp(a,r)(np.clip(t,a[0],a[-1])) if len(a)>1 else R.from_quat(np.repeat(q,m,0)))
        D[x['name']]=Q; P[x['name']]=X
        for c in x.get('children',[]): rec(c,Q,X)
    raiz=j['scenes'][0]['nodes'][0]; rec(raiz,R.from_quat(np.tile([0,0,0,1.],(m,1))),np.zeros((m,3)))
    return D,P,(m-1)/(t[-1]-t[0])
def abrir(f): return de_glb(f) if f.endswith('.glb') else de_h5(f)
