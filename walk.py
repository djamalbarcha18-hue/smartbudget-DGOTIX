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
print(subprocess.run(['adb','install','/tmp/app.apk'],capture_output=True,text=True).stdout)
print(sh(f'dumpsys package {P} | grep -E "versionCode|versionName"'))
sh('logcat -c')
for k in ('cold1','cold2','cold3'):
    sh(f'am force-stop {P}'); time.sleep(2); print(k,re.findall(r'(?:TotalTime|LaunchState): \S+',sh(f'am start -W -n $(cmd package resolve-activity --brief {P} | tail -1)')),flush=True)
    time.sleep(9 if k=='cold1' else 5)
shot('first')
for _ in range(6):
    if find('Forgot password'): break
    if not press('Skip','Sign in','Log in','Get started','Continue','Next','Allow',t=4): break
    shot('step')
shot('login')
press('Sign in',last=True); 
b=[x for x in nodes() if x[0].strip()=='Sign in']
if b: tap(b[-1][2]); time.sleep(1.5)
shot('empty_error')
typ(0,'not-an-email'); typ(1,'wrong'); shot('keyboard_open'); sh('input keyevent 66'); time.sleep(1.5); shot('bad_email')
sh(f'am force-stop {P}'); sh(f'monkey -p {P} 1'); time.sleep(7)
typ(0,'check@example.invalid'); typ(1,'WrongPass1!'); s=time.time(); sh('input keyevent 66'); w=waitfor('Incorrect','Network error','went wrong','Too many',"Couldn't"); print('LOGIN ANSWER after',w,'s'); shot('wrong_password'); time.sleep(6); shot('after')
sh('settings put system accelerometer_rotation 0'); sh('input keyevent 3'); time.sleep(2); sh(f'monkey -p {P} 1'); time.sleep(3); shot('back_from_home')
if press('Forgot password'): shot('forgot'); press('already have a code'); shot('code'); press('Back to sign in','different email'); press('Back to sign in',t=4)
if press('Create one'): 
    shot('signup'); b=[x for x in nodes() if x[0].strip()=='Create account']
    if b: tap(b[-1][2]); time.sleep(1.5)
    shot('signup_empty'); sh('input keyevent 4'); time.sleep(2); shot('system_back')
sh('svc wifi disable; svc data disable'); time.sleep(4); sh(f'am force-stop {P}'); sh(f'monkey -p {P} 1'); time.sleep(8); shot('offline_open')
typ(0,'check@example.invalid'); typ(1,'WrongPass1!'); sh('input keyevent 66'); print('OFFLINE ANSWER after',waitfor('Network error','went wrong','Incorrect',"Couldn't",t=60)); shot('offline_login')
sh('svc wifi enable; svc data enable'); 
sh(f"cmd locale set-app-locales {P} --locales ar"); sh('settings put system system_locales ar-DZ')
crash()
