from lib import *
print(subprocess.run(['adb','install','/tmp/app.apk'],capture_output=True,text=True).stdout); sh('logcat -c'); sh(f'pm grant {P} android.permission.POST_NOTIFICATIONS')
sh(f'monkey -p {P} 1'); time.sleep(12); shot('first')
press('Create one'); time.sleep(1); shot('signup'); sh('input keyevent 4'); time.sleep(2); shot('back_from_signup')
press('Forgot password'); time.sleep(1); sh('input keyevent 4'); time.sleep(2); shot('back_from_forgot')
press('Create one'); time.sleep(1); tap(edits()[0]); time.sleep(1.5)
for v in ('Test','qa@example.com','Qa-test-9x!'):
    sh("input text '"+v+"'"); time.sleep(.8); sh('input keyevent 66'); time.sleep(1.2)
time.sleep(3)
sh('for i in $(seq 1 45); do input tap 920 430; sleep 0.5; done',90)
press('Start now',t=3)
time.sleep(2); shot('home'); print('TOP',[x for x in nodes() if x[2][3]<340])
def add(btn,amount,cat,kind=None):
    if not press(btn,t=10,wait=3): return
    if kind: press(kind,t=3)
    e=edits(); tap(e[0]); time.sleep(1); sh('input text '+amount); time.sleep(1); sh('input keyevent 4'); time.sleep(1.5)
    shot('sheet_top_'+amount); press('Select a category',t=5,wait=2.5); shot('categories_'+amount); press(cat,t=5,wait=2); shot('ready_'+amount)
    if not find('Save'): sh('input keyevent 4'); time.sleep(1.5)
    if not find('Save'): sh('input swipe 500 1500 500 700 300'); time.sleep(1.5)
    press('Save',last=True,t=5,wait=4); shot('saved_'+amount)
add('Add your income','3000.50','Base salary'); add('Quick entry','125.25','Groceries'); 
if find('Close'): shot('still_open'); sh('input keyevent 4'); time.sleep(1)
sh(f'am force-stop {P}'); time.sleep(2); sh(f'monkey -p {P} 1'); time.sleep(9); shot('after_restart')
def menu(): sh('input tap 120 215'); time.sleep(2.5)
menu(); shot('menu')
for w in ('Transactions','Wallets'):
    b=find(w)
    for _ in range(3):
        if b: break
        sh('input swipe 400 1700 400 800 300'); time.sleep(1); b=find(w)
    if not b: print('!! menu lacks',w); continue
    tap(b); time.sleep(5); shot('page_'+w.replace(' ','_'))
    if w=='Reports' and press('View report',t=4,wait=9): shot('report_pdf'); sh('input keyevent 4'); time.sleep(2)
    if not sh(f'pidof {P}').strip(): print('!! DIED on',w); sh(f'monkey -p {P} 1'); time.sleep(8)
    menu()
sh('input keyevent 4'); time.sleep(1); sh('wm size 640x1136; wm density 320'); time.sleep(4); sh(f'am force-stop {P}'); sh(f'monkey -p {P} 1'); time.sleep(9); sh('input tap 60 130'); time.sleep(2.5); press('Wallets',t=4,wait=4); shot('wallets_small'); sh('wm size reset; wm density reset')
crash(); print(sh(f'dumpsys meminfo {P} | grep -E "TOTAL PSS|TOTAL:"'))
