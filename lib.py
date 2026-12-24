import subprocess,re,time,html
P='com.dgotix.smartbudget'
def sh(c,t=60):
    try: return subprocess.run(['adb','shell',c],capture_output=True,text=True,timeout=t).stdout
    except subprocess.TimeoutExpired: return ''
n=0
def nodes():
    sh('uiautomator dump /sdcard/u.xml',40); x=sh('cat /sdcard/u.xml'); r=[]
    for m in re.findall(r'<node [^>]*>',x):
        a={k:html.unescape(v) for k,v in re.findall(r'([\w-]+)="([^"]*)"',m)}
        b=list(map(int,re.findall(r'\d+',a.get('bounds','0 0 0 0'))))[:4]
        r.append((' '.join(filter(None,[a.get('text'),a.get('content-desc'),a.get('hint')])),a.get('class','').split('.')[-1],b))
    return r
def shot(name):
    global n; n+=1
    open(f'/tmp/s_{n:02d}_{name}.png','wb').write(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout)
    print(f'## {n:02d} {name}:',' | '.join(repr(t)[:110]+('*' if c=='EditText' else '') for t,c,b in nodes() if t or c=='EditText'),flush=True)
def tap(b): sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}')
def find(*w,cls=None,last=False):
    h=[b for t,c,b in nodes() if any(k.lower() in t.lower() for k in w) and (cls is None or c==cls)]
    return (h[-1] if last else h[0]) if h else None
def press(*w,wait=2,last=False,t=20):
    e=time.time()+t
    while time.time()<e:
        b=find(*w,last=last)
        if b: tap(b); time.sleep(wait); return True
        time.sleep(1)
    print('!! not found',w); return False
def waitfor(*w,t=40):
    s=time.time()
    while time.time()-s<t:
        if find(*w): return round(time.time()-s,1)
    return None
def edits(): return [b for t,c,b in nodes() if c=='EditText']
def typ(i,s):
    e=edits()
    if len(e)<=i: print('!! no field',i); return
    tap(e[i]); time.sleep(1.2); sh('input text '+"'"+s+"'"); time.sleep(.8)
def crash(): 
    o=sh('logcat -d -b crash'); print('CRASH LOG:',o[-1500:] if P in o else 'none'); a=sh('logcat -d'); print('ANR:',len(re.findall('ANR in '+P,a))); print('FLUTTER ERR:',[l[-200:] for l in a.splitlines() if 'E/flutter' in l or ' E flutter' in l][:8])
