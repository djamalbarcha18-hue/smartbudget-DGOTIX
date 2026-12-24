from lib import *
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
