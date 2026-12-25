"""Case, botteghe, torri, faro, mulino, ponti e moli composti con il Medieval Village MegaKit (Quaternius, CC0)."""
from kit import *
import random
K='/home/claude/j-ponzo/gltf-medieval-village-megakit/glTF/';O='/home/claude/marea-arcana/assets/models/edifici/'
g=lambda n:K+n+'.gltf'
SIDE=lambda w,l:[(0,lambda t:(t,l/2),w),(180,lambda t:(-t,-l/2),w),(90,lambda t:(w/2,-t),l),(-90,lambda t:(-w/2,t),l)]
def wallcol(m,M,door=False):
    if not door:m.colbox(2,3.1,.38,M@T(0,0,-.11))
    else:
        m.colbox(.42,3.1,.38,M@T(-.79,0,-.11));m.colbox(.42,3.1,.38,M@T(.79,0,-.11));m.colbox(1.2,.65,.38,M@T(0,2.45,-.11))
def casa(name,w,l,piani=1,terra='UnevenBrick',seed=0,porta=(0,None),aperta=False,tetto='tile',camino=True,balcone=False,portico=False,abbaini=0,edera=2,griglia=False,persiane=True,retro=False):
    r=random.Random(seed);m=Mesh(name);H=3.0
    for f in range(piani):
        y=f*H;kind=terra if f==0 else 'Plaster'
        for si,(ry,pos,L) in enumerate(SIDE(w,l)):
            n=int(L//2)
            for i in range(n):
                t=-L/2+1+2*i;x,z=pos(t);M=T(x,y,z,ry);is_door=(f==0 and si==porta[0] and i==(n//2 if porta[1] is None else porta[1])) or (retro and f==0 and si==1 and i==n//2)
                if is_door:
                    m.gltf(g(f'Wall_{kind}_Door_Round'),M);m.gltf(g('DoorFrame_Round_Brick' if kind=='UnevenBrick' else 'DoorFrame_Round_WoodDark'),M)
                    if aperta:m.gltf(g('Door_2_Round'),M@T(-.52,0,-.1,100));wallcol(m,M,True)
                    else:m.gltf(g(r.choice(['Door_2_Round','Door_4_Round','Door_8_Round'])),M@T(-.52,0,-.05));wallcol(m,M)
                    continue
                q=r.random();wallcol(m,M)
                if griglia and f==0 and si==0:m.gltf(g('Wall_Plaster_WoodGrid'),M);continue
                if q<.55:
                    k=r.choice(['Wide_Round','Wide_Round','Thin_Round'])
                    m.gltf(g(f'Wall_{kind}_Window_{k}'),M);m.gltf(g(f'Window_{k}1'),M)
                    if persiane and r.random()<.7:m.gltf(g(f'WindowShutters_{k}_Open'),M@T(0,0,-.12))
                else:m.gltf(g('Wall_UnevenBrick_Straight' if kind=='UnevenBrick' else r.choice(['Wall_Plaster_Straight','Wall_Plaster_Straight_L','Wall_Plaster_Straight_R'])),M)
        for (x,z,ry) in((w/2,-l/2,0),(-w/2,-l/2,90),(-w/2,l/2,180),(w/2,l/2,270)):
            if f==0 and terra=='UnevenBrick':m.gltf(g('Corner_Exterior_Brick'),T(x,y,z,ry))
            else:m.gltf(g('Corner_Exterior_Wood'),T(x,y,z,ry))
        for i in range(int(w//2)):
            for j in range(int(l//2)):
                m.gltf(g('Floor_WoodDark'),T(-w/2+1+2*i,y+.03,-l/2+1+2*j))
                if aperta and f==piani-1:m.gltf(g('Floor_WoodLight'),T(-w/2+1+2*i,y+3.0,-l/2+1+2*j,0,1,180))
    m.colbox(w,.25,l,T(0,-.2,0));top=piani*H
    # zoccolo che affonda nel terreno
    m.box('MI_Brick',w+.35,2.6,l+.35,T(0,-2.62,0),.5,faces='xXzZY');m.colbox(w+.35,2.6,l+.35,T(0,-2.62,0))
    m.gltf(g(f'Roof_RoundTiles_{w}x{l}'),T(0,top,0))
    for z,ry in((l/2,0),(-l/2,180)):m.gltf(g(f'Roof_Front_Brick{w}'),T(0,top,z,ry))
    hh={4:3.5,6:4.6,8:5.8}[w];sl=w/2+.9
    for s in(1,-1):m.colmesh([[0,top+hh,-l/2-.6],[0,top+hh,l/2+.6],[s*sl,top-.5,l/2+.6],[s*sl,top-.5,-l/2-.6]],[0,1,2,0,2,3,0,2,1,0,3,2])
    for z in(l/2,-l/2):m.colmesh([[-w/2,top,z],[w/2,top,z],[0,top+hh,z]],[0,1,2,0,2,1])
    if camino:
        s=r.choice([1,-1]);m.gltf(g('Prop_Chimney'),T(s*w*.22,top+hh*.42,-l/4*r.choice([1,-1]),90*r.randint(0,3)))
    for i in range(abbaini):
        s=1 if i%2 else -1;m.gltf(g('Roof_Dormer_RoundTile'),T(s*(w/2-1.55),top+.62,(-l/4 if i<2 else l/4)*(1 if i%2 else .3),0 if s>0 else 180))
    if balcone and piani>1:
        n=int(w//2)
        for i in range(n):
            x=-w/2+1+2*i;m.gltf(g('Floor_WoodDark'),T(x,H,l/2+1));m.gltf(g('Balcony_Cross_Straight'),T(x,H+.02,l/2+1));m.gltf(g('Prop_Support'),T(x-1 if i else x-.9,H-3.0,l/2))
        m.gltf(g('Prop_Support'),T(w/2-.1,H-3.0,l/2))
        for s in(1,-1):m.gltf(g('Balcony_Cross_Straight'),T(s*(w/2-1),H+.02,l/2+1,90*s))
        m.colbox(w,.15,2,T(0,H-.1,l/2+1));m.colbox(w,1.1,.12,T(0,H,l/2+2))
    if portico:
        for i in range(int(w//2)):m.gltf(g('Roof_Wooden_2x1_Center'),T(-w/2+1+2*i,H-1.05,l/2+.05))
        for s in(-1,1):m.box('legnoS',.18,2.2,.18,T(s*(w/2-.15),0,l/2+1.4),.5);m.colbox(.2,2.2,.2,T(s*(w/2-.15),0,l/2+1.4))
    for i in range(edera):
        s=r.randint(0,3);ry,pos,L=SIDE(w,l)[s];x,z=pos(r.uniform(-L/2+1,L/2-1));m.gltf(g(r.choice(['Prop_Vine1','Prop_Vine2','Prop_Vine4','Prop_Vine9'])),T(x,min(top-.3,r.uniform(2.2,top)),z,ry)@T(0,0,.12))
    return m
def torre(name,piani=4,w=4):
    m=Mesh(name)
    for f in range(piani):
        k='UnevenBrick'
        for si,(ry,pos,L) in enumerate(SIDE(w,w)):
            for i in range(w//2):
                x,z=pos(-w/2+1+2*i);M=T(x,f*3,z,ry);d=f==0 and si==0 and i==0;wallcol(m,M)
                if d:m.gltf(g('Wall_UnevenBrick_Door_Round'),M);m.gltf(g('DoorFrame_Round_Brick'),M);m.gltf(g('Door_4_Round'),M@T(-.52,0,-.05))
                elif f and (i+si+f)%2:m.gltf(g('Wall_UnevenBrick_Window_Thin_Round'),M);m.gltf(g('Window_Thin_Round1'),M)
                else:m.gltf(g('Wall_UnevenBrick_Straight'),M)
        for (x,z,ry) in((w/2,-w/2,0),(-w/2,-w/2,90),(-w/2,w/2,180),(w/2,w/2,270)):m.gltf(g('Corner_ExteriorWide_Brick'),T(x,f*3,z,ry))
    m.box('MI_Brick',w+.6,3,w+.6,T(0,-2.95,0),.5,col=True);m.gltf(g('Roof_Tower_RoundTiles'),T(0,piani*3+.3,0));m.colcyl(2.8,5,T(0,piani*3,0));m.gltf(g('Prop_Vine6'),T(0,5,w/2+.15));return m
def fienile(name):
    m=Mesh(name);w,l=8,12
    for si,(ry,pos,L) in enumerate(SIDE(w,l)):
        n=int(L//2)
        for i in range(n):
            if si==0 and i in(1,2):continue
            x,z=pos(-L/2+1+2*i);M=T(x,0,z,ry);m.box('legnoS',2,3.05,.16,M@T(0,0,-.08),.5);m.colbox(2,3.1,.2,M);m.gltf(g('Corner_Exterior_Wood'),M@T(-1,0,0))
    m.box('legnoC',4.1,.3,.3,T(0,2.75,l/2),.5)
    m.gltf(g('Roof_RoundTiles_8x12'),T(0,3,0))
    for z,ry in((l/2,0),(-l/2,180)):m.gltf(g('Roof_Front_Brick8'),T(0,3,z,ry))
    for s in(1,-1):m.colmesh([[0,8.8,-6.6],[0,8.8,6.6],[s*4.9,2.5,6.6],[s*4.9,2.5,-6.6]],[0,1,2,0,2,1,0,2,3,0,3,2])
    m.box('MI_Brick',w+.4,2.5,l+.4,T(0,-2.5,0),.5,col=True);return m
def faro(name,h=22):
    m=Mesh(name);r0,r1=3.6,2.5;m.lathe('MI_Brick',[(r0+1.2,-4),(r0+1.2,.6),(r0+.5,.9)],28,uv=.5);rr=lambda y:r0+(r1-r0)*y/h
    B=[0,.23,.38,.61,.76,1]
    for i in range(5):m.lathe('calce' if i%2==0 else 'calceRossa',[(rr(h*B[i]),h*B[i]+.0),(rr(h*B[i+1]),h*B[i+1])],32,uv=.5)
    m.lathe('MI_Brick',[(r1,h-.8),(r1+1.3,h),(r1+1.3,h+.35),(0,h+.35)],28,uv=.5)
    # la ringhiera resta aperta dove arriva la scala (234-264 gradi)
    for k in range(18):
        a=264+k*330/17;m.cyl('ferro',.045,1.1,6,T((r1+1.15)*math.cos(math.radians(a)),h+.35,(r1+1.15)*math.sin(math.radians(a))))
    for y in(.85,1.4):m.tube('ferro',[[(r1+1.15)*math.cos(math.radians(a)),h+y,(r1+1.15)*math.sin(math.radians(a))] for a in range(264,595,15)],.04,6)
    for k in range(8):
        a=math.radians(k*45);m.box('ferro',.12,2.6,.12,T(1.6*math.cos(a),h+.35,1.6*math.sin(a),-k*45))
    m.lathe('vetroFaro',[(1.55,h+.5),(1.55,h+2.8)],24);m.lathe('tegolaFerro',[(2.3,h+2.8),(1.9,h+3.2),(.9,h+4.2),(.25,h+4.7),(.12,h+5.6),(0,h+5.7)],24)
    m.cyl('MI_Brick',.55,.9,12,T(0,h+.35,0),.5)
    # rampa a spirale esterna
    N=96;turn=904/360
    pts=[]
    for i in range(N+1):
        t=i/N;y=t*(h+.35);a=math.radians(58-360*turn*t);pts.append((a,y))
    for i in range(N):
        (a0,y0),(a1,y1)=pts[i],pts[i+1];sm=lambda y:(lambda u:u*u*(3-2*u))(min(max((y-(h-7.5))/4.6,0),1));ri=lambda y:(rr(min(y,h))-.15)*(1-sm(y))+(r1+1.27)*sm(y);ro=lambda y:(rr(min(y,h))+1.75)*(1-sm(y))+(r1+3.2)*sm(y)
        p=lambda r,a,y:[r*math.cos(a),y,r*math.sin(a)]
        if i>N-9:pass
        a,b,c,d=p(ri(y0),a0,y0),p(ro(y0),a0,y0),p(ro(y1),a1,y1),p(ri(y1),a1,y1);m.quad('legnoC',b,a,d,c,.5);lo=lambda q:[q[0],q[1]-.22,q[2]];m.quad('legnoS',lo(b),b,c,lo(c),.5);m.quad('legnoS',lo(a),lo(b),lo(c),lo(d),.5)
        m.colmesh([a,b,c,d,lo(a),lo(b),lo(c),lo(d)],[0,1,2,0,2,3,0,2,1,0,3,2,4,5,6,4,6,7])
        up=lambda q,k:[q[0],q[1]+k,q[2]]
        if i%4==0 and i>2:m.cyl('legnoS',.06,1.05,6,T(*b));m.tube('legnoS',[[b[0],b[1]-.1,b[2]],[p(ri(y0),a0,y0-1.7)[0],y0-1.7,p(ri(y0),a0,y0)[2]]],.07,5)
        if i<4:continue # i primi passi senza ringhiera, per salire da ogni lato
        m.tube('legnoC',[up(b,1.0),up(c,1.0)],.05,5);m.colmesh([b,c,up(c,1.1),up(b,1.1)],[0,1,2,0,2,3,0,2,1,0,3,2])
    m.colcyl(r0-.1,h*.5,seg=20);m.colcyl(r1+.55,h*.52,T(0,h*.48,0),20);m.colcyl(r1+1.3,.4,T(0,h-.05,0),20);m.colcyl(1.6,3,T(0,h+.3,0),12)
    cr=math.cos;sr=math.sin
    for k in range(22):
        a0,a1=math.radians(264+k*15),math.radians(264+(k+1)*15);q=r1+1.2;m.colmesh([[q*cr(a0),h+.3,q*sr(a0)],[q*cr(a1),h+.3,q*sr(a1)],[q*cr(a1),h+1.55,q*sr(a1)],[q*cr(a0),h+1.55,q*sr(a0)]],[0,1,2,0,2,3,0,2,1,0,3,2])
    m.gltf(g('Door_4_Round'),T(-.5,.6,r0+.15));m.gltf(g('DoorFrame_Round_Brick'),T(0,.6,r0+.05));m.box('MI_Brick',2.4,.6,1.6,T(0,0,r0+1),.5,col=True);return m
def mulino():
    m=Mesh('mulino');h=11;rr=lambda y:3.6-1.1*y/h
    m.lathe('MI_UnevenBrick',[(4.1,-3),(4.0,.5),(3.7,3.2)],24,uv=.4);m.lathe('MI_Plaster',[(3.45,3.2),(2.5,h)],24,uv=.4);m.lathe('legnoS',[(3.75,3.1),(3.85,3.3),(3.5,3.45)],24,uv=.5);m.lathe('legnoS',[(2.5,h-.3),(2.8,h),(2.6,h+.2)],24)
    for k in range(8):
        a=math.radians(k*45+22);m.tube('legnoS',[[3.5*math.cos(a),3.3,3.5*math.sin(a)],[2.52*math.cos(a),h,2.52*math.sin(a)]],.11,5)
    m.lathe('MI_RoundTiles',[(3.2,h),(1.6,h+2.4),(0,h+4)],20,uv=.45)
    m.gltf(g('Door_4_Round'),T(-.5,0,3.95));m.gltf(g('DoorFrame_Round_Brick'),T(0,0,3.85))
    for y,a in((5.5,60),(5.5,180),(5.5,300),(8.6,0),(8.6,120),(8.6,240)):m.gltf(g('Window_Thin_Round1'),T(rr(y)*math.sin(math.radians(a))*.96,y-1.6,rr(y)*math.cos(math.radians(a))*.96,a,.95))
    m.colcyl(4.1,4,T(0,-1,0),14);m.colcyl(3.1,h,T(0,3,0),14);m.tube('legnoS',[[0,h-1,1.5],[0,h-1,4.2]],.22,8)
    p=Mesh('pale');p.cyl('ferro',.4,.5,10,T(0,0,-.1,rx=90))
    for k in range(4):
        R=T(rz=k*90+45);p.box('legnoS',.18,6.6,.14,R@T(0,0,0),.5)
        for i in range(9):p.box('legnoC',1.5,.06,.05,R@T(.6,1.6+i*.56,.05),.5)
        p.quad('tela',*[(R@np.array([x,y,.02,1]))[:3] for x,y in((.12,1.5),(1.35,1.5),(1.35,6.3),(.12,6.3))],uv=.5,two=True)
    return [m,(p,T(0,h-1,4.3))]
def ponte(name,L,w=3.6,arc=4.5):
    """ponte di pietra ad arco lungo L sull'asse z, piano a y=0 agli estremi"""
    m=Mesh(name);N=24;ys=[arc*.5*math.sin(math.pi*i/N) for i in range(N+1)];zs=[-L/2+L*i/N for i in range(N+1)];na=max(1,round(L/16))
    for i in range(N):
        a,b=[-w/2,ys[i],zs[i]],[w/2,ys[i],zs[i]];c,d=[w/2,ys[i+1],zs[i+1]],[-w/2,ys[i+1],zs[i+1]];m.quad('MI_UnevenBrick',d,c,b,a,.4);m.colmesh([a,b,c,d],[0,1,2,0,2,3,0,2,1,0,3,2])
        for s in(-1,1):
            x=s*(w/2+.22);z=(zs[i]+zs[i+1])/2;M=T(x,(ys[i]+ys[i+1])/2-.4,z,rx=-math.degrees(math.atan2(ys[i+1]-ys[i],zs[i+1]-zs[i])));m.box('MI_Brick',.45,1.35,L/N*1.04,M,.5);m.colbox(.45,1.5,L/N*1.04,M)
    f=lambda z:arc*.5*math.sin(math.pi*(z+L/2)/L);sp=L/na
    for s in(-1,1):
        x=s*(w/2+.02);M_=96;P=[]
        for i in range(M_):
            z0,z1=-L/2+L*i/M_,-L/2+L*(i+1)/M_
            def low(z):
                u=((z+L/2)%sp)/sp*2-1;q=1-(u*1.18)**2;return -7 if q<=0 else -7+min(6.2,math.sqrt(q)*6.6)+f(z)*.6
            a,b=[x,low(z0+1e-4),z0],[x,low(z1-1e-4),z1];c,d=[x,f(z1),z1],[x,f(z0),z0]
            if s>0:m.quad('MI_Brick',b,a,d,c,.5)
            else:m.quad('MI_Brick',a,b,c,d,.5)
            if s>0 and low(z0)>-6.9:e,g_=[-x,low(z0+1e-4),z0],[-x,low(z1-1e-4),z1];m.quad('MI_Brick',a,b,g_,e,.5)
    for i in range(na+1):
        z=-L/2+sp*i;m.box('MI_Brick',w+1.2,8.5 if 0<i<na else 7,1.8,T(0,-9,z),.5,col=True)
    return m
def molo(name,L=24,w=3):
    m=Mesh(name);r=random.Random(4);n=int(L/.42)
    for i in range(n):m.box('legnoC' if r.random()<.6 else 'legnoS',w+r.uniform(-.12,.12),.09,.38,T(r.uniform(-.04,.04),-.09+r.uniform(-.012,.012),-L/2+.21+i*.42,r.uniform(-1,1)),.5)
    for s in(-1,1):
        m.box('legnoS',.22,.24,L,T(s*(w/2-.3),-.33,0),.5)
        for k in range(int(L//4)+1):
            z=-L/2+.3+k*(L-.6)/(L//4);m.cyl('legnoS',.17,7+r.uniform(0,.5),8,T(s*(w/2+.02),-6.2,z),.5);m.colcyl(.18,7.3,T(s*(w/2+.02),-6.2,z),6)
    m.colbox(w,.3,L,T(0,-.3,0));return m
def capanna():
    m=Mesh('capanna');w,l=4,6
    for si,(ry,pos,L) in enumerate(SIDE(w,l)):
        for i in range(int(L//2)):
            x,z=pos(-L/2+1+2*i);M=T(x,.3,z,ry)
            if si==0 and i==0:m.box('legnoS',.4,2.5,.16,M@T(-.8,0,-.08),.5);m.box('legnoS',.4,2.5,.16,M@T(.8,0,-.08),.5);m.box('legnoS',2,.5,.16,M@T(0,2.1,-.08),.5);m.gltf(g('Door_4_Flat'),M@T(-.5,0,-.08,70));m.colbox(.4,2.6,.2,M@T(-.8));m.colbox(.4,2.6,.2,M@T(.8));continue
            if si in(2,3) and i==1:
                m.box('legnoS',2,1.0,.16,M@T(0,0,-.08),.5);m.box('legnoS',2,.45,.16,M@T(0,2.15,-.08),.5)
                for s in(-1,1):m.box('legnoS',.55,1.2,.16,M@T(s*.73,1,-.08),.5)
                m.box('MI_WindowGlass',.9,1.15,.03,M@T(0,1,-.08));m.box('legnoC',1.1,.1,.24,M@T(0,.95,-.06),.5)
            else:m.box('legnoS',2,2.6,.16,M@T(0,0,-.08),.5)
            m.colbox(2,2.6,.2,M);m.box('legnoC',.2,2.7,.24,M@T(-1,0,-.08),.5)
    m.box('legnoC',w+.4,.3,l+.4,T(0,0,0),.5,col=True)
    for x in(-1.8,1.8):
        for z in(-2.8,0,2.8):m.cyl('legnoS',.16,2.4,7,T(x,-2.3,z),.5)
    for s in(1,-1):
        for i in range(8):
            u=i/8;m.box('legnoC' if i%2 else 'legnoS',.62,.08,l+1.1,T(s*(2.55-u*2.6),2.75+u*2.05,0,rz=-s*38),.5)
        m.colmesh([[0,5,-3.6],[0,5,3.6],[s*2.8,2.6,3.6],[s*2.8,2.6,-3.6]],[0,1,2,0,2,1,0,2,3,0,3,2])
    for z in(l/2-.05,-l/2+.05):m.raw('legnoS',[[-2,2.85,z],[2,2.85,z],[0,4.55,z]]*2,[[0,0,1]]*3+[[0,0,-1]]*3,[[0,0],[2,0],[1,1]]*2,[0,1,2,3,5,4])
    m.gltf(g('Stairs_Exterior_Straight_Center'),T(-1,-.55,3.75,0,(.6,.85,.6)));return m
def porta_citta():
    m=Mesh('porta')
    for s in(-1,1):
        t=Mesh();t.lathe('MI_Brick',[(2.3,-4),(2.25,.4),(2.0,.8),(1.9,7),(2.3,7.6),(2.3,8.6)],20,uv=.5);t.lathe('MI_RoundTiles',[(2.7,8.4),(1.3,10.4),(0,12.4)],18,uv=.45);t.colcyl(2.1,9,T(0,-1,0),10);m.add(t,T(s*4.2,0,0))
    m.box('MI_Brick',4.8,2.4,1.6,T(0,5.0,0),.5);n=12
    for i in range(n):
        a0,a1=[math.pi*k/n for k in(i,i+1)];p=lambda a,r,z:[r*math.cos(a),3+r*math.sin(a)*1.0,z]
        for z,f in((.8,1),(-.8,-1)):
            q=[p(a0,2.3,z),[2.4*math.cos(a0),5.0,z],[2.4*math.cos(a1),5.0,z],p(a1,2.3,z)]
            m.quad('MI_Brick',*(q if f>0 else q[::-1]),uv=.5)
        m.quad('MI_Brick',p(a0,2.3,.8),p(a1,2.3,.8),p(a1,2.3,-.8),p(a0,2.3,-.8),.5)
    m.colbox(4.8,2.6,1.6,T(0,5,0));m.gltf(g('Prop_Vine6'),T(0,6.4,.85));return m
def mura(L=8,h=4.6):
    m=Mesh('mura');m.box('MI_Brick',L,h+4,1.1,T(0,-4,0),.5);m.colbox(L,h+4.6,1.1,T(0,-4,0));m.box('MI_Brick',L,.25,1.5,T(0,h-.1,0),.5)
    for i in range(int(L//1.6)):m.box('MI_Brick',.85,.75,.45,T(-L/2+.8+i*1.6,h+.1,.5),.5)
    return m
def fontana():
    m=Mesh('fontana');m.lathe('MI_Brick',[(3.1,-1),(3.1,.7),(2.7,.7),(2.7,.15),(0,.15)],8,uv=.5,smooth=False);m.lathe('pietraC',[(.7,.1),(.45,.5),(.35,1.7),(.5,1.9),(1.5,2.2),(1.55,2.35),(1.2,2.3),(.3,2.2),(.22,3.1),(.7,3.3),(.75,3.42),(0,3.35)],20,uv=.5);m.lathe('acquaFonte',[(2.7,.52),(0,.52)],24);m.lathe('acquaFonte',[(1.4,2.3),(0,2.3)],20)
    m.colcyl(3.1,.75,seg=8);m.colcyl(.8,3.3);return m
if __name__=='__main__':
    A=[[casa('casa1',6,8,1,seed=1)],[casa('casa2',6,8,2,seed=2,balcone=True,abbaini=1)],[casa('casa3',4,6,2,seed=3,portico=True)],[casa('casa4',6,6,2,terra='UnevenBrick',seed=14,abbaini=2)],[casa('casa5',6,10,2,seed=5,abbaini=2,balcone=True)],[casa('casa6',4,8,1,terra='Plaster',seed=6,edera=3)],
     [casa('taverna',8,12,1,seed=7,aperta=True,abbaini=2)],[casa('bottega',6,8,1,seed=8,aperta=True,porta=(0,0),abbaini=1)],[torre('torre',4)],[torre('torrione',6)],[fienile('fienile')],[faro('faro')],mulino(),[ponte('ponte',52)],[molo('molo',24)],[molo('passerella',90,3)],[capanna()],[casa('casa1a',6,8,1,seed=1,aperta=True)],[casa('casa1b',6,8,1,seed=33,aperta=True,abbaini=1)],[casa('casa6a',4,8,1,terra='Plaster',seed=6,edera=3,aperta=True)],[porta_citta()],[mura()],[fontana()]]
    for l in A:
        n=l[0].name;write(O+n+'.glb',l);print(n,l[0].tris(),sorted(l[0].p))
