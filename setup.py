from urllib.request import Request,urlopen
import base64,json,secrets,os
from pathlib import Path
r=Path('.')
base='http://127.0.0.1:3000'
secret=r/'grafana-password'
def api(method,path,password,payload=None):
 hdr={'Authorization':'Basic '+base64.b64encode(f'admin:{password}'.encode()).decode(),'Content-Type':'application/json'}
 data=json.dumps(payload).encode() if payload is not None else None
 with urlopen(Request(base+path,data=data,headers=hdr,method=method),timeout=15) as result:
  return json.load(result)
if secret.exists():
 password=secret.read_text().strip()
else:
 password=secrets.token_urlsafe(27)
 api('PUT','/api/user/password','admin',{'oldPassword':'admin','newPassword':password,'confirmNew':password})
 fd=os.open(secret,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
 with os.fdopen(fd,'w') as f: f.write(password)
dash=json.loads((r/'dashboard-spec.json').read_text())
saved=api('POST','/api/dashboards/db',password,{'dashboard':dash,'overwrite':True})
export=api('GET','/api/dashboards/uid/'+saved['uid'],password)['dashboard']
Path('proof/dashboard.json').write_text(json.dumps(export,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({k:saved[k] for k in ('uid','url','status')}))
