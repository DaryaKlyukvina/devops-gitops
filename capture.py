import json,sys,time,urllib.request
url='http://127.0.0.1:13300'
from selenium import webdriver
o=webdriver.ChromeOptions()
for arg in ['--headless=new','--window-size=1800,1380','--disable-dev-shm-usage']:o.add_argument(arg)
with webdriver.Chrome(options=o) as browser:
 browser.get(url+'/login')
 result=browser.execute_async_script("""const done=arguments[1];fetch('/login',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({user:'admin',password:arguments[0]})}).then(r=>done(r.status))""",open('grafana-password').read().strip())
 assert result==200,result
 browser.get(url+'/d/vm-likhtina/devops-exam?from=now-15m&to=now&refresh=15s&kiosk')
 time.sleep(14)
 browser.save_screenshot('proof/grafana-'+sys.argv[1]+'.png')
 print(browser.find_element('tag name','body').text)
 browser.get('http://127.0.0.1:19090/targets')
 time.sleep(4)
 browser.save_screenshot('proof/targets-'+sys.argv[1]+'.png')
