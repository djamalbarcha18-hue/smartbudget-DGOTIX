from lib import *
print(subprocess.run(['adb','install','/tmp/app.apk'],capture_output=True,text=True).stdout); sh('logcat -c'); sh(f'pm grant {P} android.permission.POST_NOTIFICATIONS')
sh(f'monkey -p {P} 1'); time.sleep(12); shot('first')
press('Create one'); time.sleep(1); typ(0,'Test'); typ(1,'qa@example.com'); typ(2,'Qa-test-9x!'); sh('input keyevent 4'); time.sleep(1)
b=[x for x in nodes() if x[0].strip()=='Create account']
if b: tap(b[-1][2])
time.sleep(6); shot('after_signup')
for _ in range(9):
    if find('Dashboard','Net this month','Total Income') and not find('Skip'): break
    if not press('Skip','Not now','Get started','Continue','Next','Start','Later','Done',t=4,wait=3): break
    shot('intro')
shot('home')
import sys
def alive(): return bool(sh(f'pidof {P}').strip())
def add(kind,amount):
    ns=nodes(); W=1080
    fab=[x for x in ns if x[1]=='Button' and x[2][0]>700 and x[2][1]>1500]
    print('fab',fab[:3])
    if fab: tap(fab[-1][2])
    else: sh('input tap 970 2170')
    time.sleep(3); shot('add_sheet')
    if kind=='income': press('Income',t=4)
    e=edits(); print('fields',len(e))
    if e: typ(0,amount)
    sh('input keyevent 4'); time.sleep(1); shot('add_filled')
    press('Save','Add expense','Add income',last=True,t=5,wait=3); shot('add_saved')
add('expense','125.50'); add('income','3000')
sh(f'am force-stop {P}'); time.sleep(2); sh(f'monkey -p {P} 1'); time.sleep(9); shot('after_restart')
seen=[]
def menu():
    ns=[x for x in nodes() if x[2][1]<330 and x[2][0]<260 and x[1] in('Button','ImageView','View') and x[2][2]-x[2][0]<400]
    if ns: tap(ns[0][2]); time.sleep(2.5)
    return ns
menu(); shot('menu')
print('MENU',[ (t,c,b) for t,c,b in nodes() if t][:60])
for w in ('Transactions','Monthly budget','Financial goals','Wallets','Debts','Recurring','Subscriptions','Reports','Financial health','Markets','Zakat','Calculator','DGOTIX AI','Settings','Pro features'):
    if not find(w):
        menu()
        for _ in range(4):
            if find(w): break
            sh('input swipe 400 1700 400 700 300'); time.sleep(1.2)
    if press(w,t=5,wait=5): shot('page_'+w.replace(' ','_')); print('alive',alive(),flush=True); sh('input keyevent 4'); time.sleep(2)
crash(); print(sh(f'dumpsys meminfo {P} | grep -E "TOTAL PSS|TOTAL:"'))
