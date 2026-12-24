from lib import *
print(subprocess.run(['adb','install','/tmp/app.apk'],capture_output=True,text=True).stdout); sh('logcat -c'); sh(f'pm grant {P} android.permission.POST_NOTIFICATIONS')
sh(f'monkey -p {P} 1'); time.sleep(12); shot('first')
press('Create one'); time.sleep(1); tap(edits()[0]); time.sleep(1.5)
for v in ('Test','qa@example.com','Qa-test-9x!'):
    sh("input text '"+v+"'"); time.sleep(.8); sh('input keyevent 66'); time.sleep(1.2)
time.sleep(7); shot('after_signup')
for _ in range(8):
    if not find('Skip','Start now'): break
    press('Skip','Start now',t=3,wait=1)
time.sleep(2); shot('home'); print('TOP',[x for x in nodes() if x[2][3]<340])
def add(btn,amount):
    if not press(btn,t=10,wait=3): return
    shot('sheet_'+amount); e=edits(); print('fields',len(e))
    if e: tap(e[0]); time.sleep(1); sh('input text '+amount); time.sleep(1.5)
    shot('filled_'+amount); sh('input keyevent 4'); time.sleep(1.5); print('BUTTONS',[(t,b) for t,c,b in nodes() if c=='Button' and t][:20])
    press('Save','Add',last=True,t=5,wait=3); shot('saved_'+amount)
add('Add your income','3000.50'); add('Quick entry','125.25')
sh(f'am force-stop {P}'); time.sleep(2); sh(f'monkey -p {P} 1'); time.sleep(9); shot('after_restart')
def menu(): sh('input tap 120 215'); time.sleep(2.5)
menu(); shot('menu')
for w in ('Transactions','Monthly budget','Goals','Wallets','Debts','Subscriptions','Reports','health','Markets','Zakat','Calculator','DGOTIX AI','Settings'):
    b=find(w)
    for _ in range(3):
        if b: break
        sh('input swipe 400 1700 400 800 300'); time.sleep(1); b=find(w)
    if not b: print('!! menu lacks',w); continue
    tap(b); time.sleep(5); shot('page_'+w.replace(' ','_'))
    if w=='Reports' and press('View report',t=4,wait=9): shot('report_pdf'); sh('input keyevent 4'); time.sleep(2)
    if not sh(f'pidof {P}').strip(): print('!! DIED on',w); sh(f'monkey -p {P} 1'); time.sleep(8)
    menu()
crash(); print(sh(f'dumpsys meminfo {P} | grep -E "TOTAL PSS|TOTAL:"'))
