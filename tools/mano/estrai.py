import json,numpy as np,sys
sys.path.insert(0,'/home/claude/marea-arcana/tools')
D='/home/claude/mh/d/package/public/data/'
b=json.load(open(D+'models/human_full_size.json'));V0=np.array(b['vertices'],float).reshape(-1,3);F=np.array(b['faces']).reshape(-1,10);UV=np.array(b['uvs'][0],float).reshape(-1,2);J=b['metadata']['joint_pos_idxs'];MN=[m['DbgName'] for m in b['materials']];BO=[x['name'].replace('____head','') for x in b['bones']]
SI=np.array(b['skinIndices']).reshape(-1,4);SW=np.array(b['skinWeights'],float).reshape(-1,4)
z=np.load('/home/claude/mh/w/makehuman/data/targets.npz',allow_pickle=True)
def tg(n):return z['targets/'+n+'.index'].astype(int),z['targets/'+n+'.vector']*1e-3
def corpo(ws):
    V=V0.copy()
    for n,w in ws.items():
        i,v=tg(n);V[i]+=v*w
    return V
if __name__=='__main__':
    print([k for k in z.keys() if 'hand' in k and k.endswith('.index')][:60])
