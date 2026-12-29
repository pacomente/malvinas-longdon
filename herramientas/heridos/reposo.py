import xml.etree.ElementTree as E, numpy as np, json
from scipy.spatial.transform import Rotation as R
import os; CAPTURAS=os.environ.get('CAPTURAS','/tmp/moc')
t=E.parse(CAPTURAS+'/dm/w/dm_control/locomotion/walkers/assets/humanoid_CMU_V2020.xml')
out=[]
def rec(b,q,p,pa):
    pos=np.array([float(x) for x in b.get('pos','0 0 0').split()]); 
    w=[float(x) for x in b.get('quat','1 0 0 0').split()]
    P=p+q.apply(pos); Q=q*R.from_quat(w[1:]+w[:1]); i=len(out)
    out.append((b.get('name'),pa,P.round(3).tolist(),Q.as_quat().round(4).tolist()))
    for c in b.findall('body'): rec(c,Q,P,i)
for b in t.getroot().find('worldbody').findall('body'): rec(b,R.identity(),np.zeros(3),-1)
json.dump(out,open(CAPTURAS+'/reposo.json','w'))
for o in out: print(*o)
