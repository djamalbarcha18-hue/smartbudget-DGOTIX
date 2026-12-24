from lib import *
print(subprocess.run(['adb','install','/tmp/app.apk'],capture_output=True,text=True).stdout); sh('logcat -c'); sh(f'pm grant {P} android.permission.POST_NOTIFICATIONS')
sh(f'monkey -p {P} 1'); time.sleep(12); shot('first')
press('Create one'); time.sleep(1); tap(edits()[0]); time.sleep(1.5)
for v in ('Test','qa@example.com','Qa-test-9x!'):
    sh("input text '"+v+"'"); time.sleep(.8); sh('input keyevent 66'); time.sleep(1.2)
time.sleep(7); shot('after_signup')
press('Skip',t=6); shot('home')
import sys
def alive(): return bool(sh(f'pidof {P}').strip())
def add(kind,amount):
    press('Quick entry',t=6,wait=3); shot('add_sheet_'+kind)
    if kind=='income': press('Income',t=3)
    e=edits(); print('fields',len(e))
    if e: tap(e[0]); time.sleep(1); sh('input text '+amount); time.sleep(1)
    shot('add_filled_'+kind); sh('input keyevent 4'); time.sleep(1)
    press('Save','Add expense','Add income',last=True,t=5,wait=3); shot('add_saved_'+kind)
add('expense','125.50'); add('income','3000')
sh(f'am force-stop {P}'); time.sleep(2); sh(f'monkey -p {P} 1'); time.sleep(9); shot('after_restart')
seen=[]
def menu():
    press('open the menu',t=5,wait=2.5)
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
