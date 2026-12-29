#!/usr/bin/env python3
"""Due case, due router, Internet in mezzo: tutto su questo computer (Linux, da amministratore).
   python3 tools/due_case.py [normale|difficile|una|stessa] [ritardo ms] [persi %]
   normale: due router di casa comuni   difficile: quello di chi ospita cambia porta a ogni destinazione   stessa: due computer nella stessa casa"""
import subprocess,sys,os,tempfile,time,socket,struct,threading
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G=os.environ.get('GODOT','godot')
def sh(c,ok=True):
    r=subprocess.run(c,shell=True,capture_output=True,text=True)
    if ok and r.returncode: raise SystemExit(c+'\n'+r.stderr)
    return r.stdout
NS=['rete','ra','rb','ca','cb']
def pulisci():
    for n in NS: sh('ip netns del %s 2>/dev/null'%n,False)
    sh('rm -rf /etc/netns/ca /etc/netns/cb',False)
def monta(modo):
    pulisci(); [sh('ip netns add '+n) for n in NS]; sh('ip -n rete link set lo up; ip -n rete link add br0 type veth peer name s0; ip -n rete link set br0 up; ip -n rete link set s0 up; ip -n rete addr add 203.0.113.100/24 dev br0; ip -n rete addr add 203.0.113.101/24 dev br0')
    for k,ip in(('a',11),('b',12)):
        r,c='r'+k,'c'+k; sh(f'ip link add w{k} netns {r} type veth peer name i{k} netns rete; ip -n rete link set i{k} up; ip -n {r} addr add 203.0.113.{ip}/24 dev w{k}; ip -n {r} link set w{k} up; ip -n {r} link set lo up')
        sh(f'ip link add l{k} netns {r} type veth peer name e{k} netns {c}; ip -n {r} addr add 192.168.1.1/24 dev l{k}; ip -n {r} link set l{k} up; ip -n {c} addr add 192.168.1.{10 if k=="a" else 23}/24 dev e{k}; ip -n {c} link set e{k} up; ip -n {c} link set lo up; ip -n {c} route add default via 192.168.1.1')
        caso=' --random-fully' if modo=='difficile' and k=='a' else ''
        sh(f'ip netns exec {r} sysctl -qw net.ipv4.ip_forward=1; ip netns exec {r} iptables -t nat -A POSTROUTING -o w{k} -j MASQUERADE{caso}; ip netns exec {r} iptables -A FORWARD -i w{k} -m state --state ESTABLISHED,RELATED -j ACCEPT; ip netns exec {r} iptables -A FORWARD -i w{k} -j DROP; ip netns exec {r} iptables -A INPUT -i w{k} -m state --state ESTABLISHED,RELATED -j ACCEPT; ip netns exec {r} iptables -A INPUT -i w{k} -j DROP')
        os.makedirs('/etc/netns/'+c,exist_ok=True); open('/etc/netns/%s/hosts'%c,'w').write('127.0.0.1 localhost\n203.0.113.100 stun.l.google.com\n203.0.113.101 stun.cloudflare.com\n203.0.113.100 stun1.l.google.com\n'); open('/etc/netns/%s/resolv.conf'%c,'w').write('nameserver 203.0.113.100\n')
    if modo=='stessa':      # il secondo computer passa nella casa del primo
        sh('ip -n cb link del eb; ip -n ra link add sw type bridge; ip -n ra link set sw up; ip -n ra addr del 192.168.1.1/24 dev la; ip -n ra addr add 192.168.1.1/24 dev sw; ip -n ra link set la master sw; ip link add lb netns ra type veth peer name eb netns cb; ip -n ra link set lb master sw; ip -n ra link set lb up; ip -n cb addr add 192.168.1.23/24 dev eb; ip -n cb link set eb up; ip -n cb route add default via 192.168.1.1')
FILO='''
# Internet: tre capi, ogni pacchetto arriva agli altri due dopo un po', a volte mai
import socket,select,heapq,time,random,sys
rit,persi=float(sys.argv[1])/2000,float(sys.argv[2])/100; S=[]
for n in ("ia","ib","s0"): q=socket.socket(socket.AF_PACKET,socket.SOCK_RAW,socket.htons(3)); q.bind((n,0)); S.append(q)
H=[]; k=0
while True:
    t=time.monotonic(); r,_,_=select.select(S,[],[],max(0,min(.05,(H[0][0]-t) if H else .05)))
    for q in r:
        b,ind=q.recvfrom(65535)
        if ind[2]==4: continue
        if b[12:14]==b'\\x08\\0' and b[23]==17: h=14+(b[14]&15)*4+6; b=b[:h]+b'\\0\\0'+b[h+2:]      # la somma di controllo la farebbe la scheda di rete: qui si toglie
        for z in S:
            if z is q or random.random()<persi: continue
            k+=1; heapq.heappush(H,(time.monotonic()+max(0,random.gauss(rit,rit*.22)),k,z,b))
    t=time.monotonic()
    while H and H[0][0]<=t:
        _,_,z,b=heapq.heappop(H)
        try: z.send(b)
        except OSError: pass
'''
SERV='''
import socket,struct,sys
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.bind((sys.argv[1],int(sys.argv[2])))
while True:
    b,(ip,po)=s.recvfrom(600)
    if len(b)<20 or b[:2]!=b"\\0\\1": continue
    x=struct.unpack(">I",socket.inet_aton(ip))[0]^0x2112A442
    s.sendto(b"\\1\\1\\0\\x0c"+b[4:20]+b"\\0\\x20\\0\\x08\\0\\1"+struct.pack(">HI",po^0x2112,x),(ip,po))
'''
def main(modo='normale',ritardo=70,persi=1.,come='1'):
    monta(modo); d=tempfile.mkdtemp(); f=os.path.join(d,'codice.txt'); S=[subprocess.Popen(['ip','netns','exec','rete',sys.executable,'-c',FILO,str(ritardo),str(persi)])]+[subprocess.Popen(['ip','netns','exec','rete',sys.executable,'-c',SERV,ip,str(p)]) for ip,p in(('203.0.113.100',19302),('203.0.113.101',3478))]
    P=[subprocess.Popen(['ip','netns','exec',n,G,'--headless','--path',R,'--audio-driver','Dummy','res://test/insieme.tscn','--','fa='+k,'codice='+f,'rete='+come],stdout=open(os.path.join(d,k+'.log'),'w'),stderr=subprocess.STDOUT) for k,n in(('ospita','ca'),('entra','cb'))]
    t=time.time()
    while time.time()-t<240 and any(p.poll() is None for p in P): time.sleep(.5)
    guai=0
    for p,k in zip(P,('ospita','entra')):
        if p.poll() is None: p.kill(); print(k,'non finisce'); guai+=1
        elif p.returncode: guai+=1
        for r in open(os.path.join(d,k+'.log'),errors='replace'):
            if 'ERROR' in r or 'WARNING' in r or r.startswith('INSIEME') or 'SCRIPT ERROR' in r or ('at:' in r and 'res://' in r): print(r.rstrip()[:260]); guai+='SCRIPT ERROR' in r
    [s.kill() for s in S]; pulisci(); print('DUE CASE',modo,'ritardo',ritardo,'persi',persi,'guai',guai); return guai
if __name__=='__main__': sys.exit(1 if main(*sys.argv[1:]) else 0)
