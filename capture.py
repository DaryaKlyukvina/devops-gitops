import json,sys,time,urllib.request
url='http://127.0.0.1:3300'
from selenium import webdriver
o=webdriver.ChromeOptions()
for arg in ['--headless=new','--window-size=1680,950','--disable-dev-shm-usage']:o.add_argument(arg)
import base64,subprocess
o.accept_insecure_certs=True
with webdriver.Chrome(options=o) as browser:
 browser.get('https://127.0.0.1:8443/login')
 pw=base64.b64decode(subprocess.check_output(['kubectl','-n','argocd','get','secret','argocd-initial-admin-secret','-o','jsonpath={.data.password}'])).decode()
 status=browser.execute_async_script("""const done=arguments[1];fetch('/api/v1/session',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({username:'admin',password:arguments[0]})}).then(r=>done(r.status))""",pw)
 assert status==200,status
 browser.get('https://127.0.0.1:8443/applications/argocd/demo-web')
 time.sleep(8)
 browser.save_screenshot('proof/argo-'+sys.argv[1]+'.png')
 print(browser.find_element('tag name','body').text[:500])
