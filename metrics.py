from urllib.request import urlopen
from urllib.parse import urlencode
from pathlib import Path
import json
r=Path('.')
dashboard=json.loads((r/'dashboard-spec.json').read_text())
def query(q):
 with urlopen('http://127.0.0.1:9090/api/v1/query?'+urlencode({'query':q}),timeout=10) as res:
  payload=json.load(res)
  if payload['status']!='success': raise RuntimeError(payload['status'])
  return payload['data']['result']
print('up{job="node"}:', [m['value'][1] for m in query('up{job="node"}')])
for panel in dashboard['panels']:
 q=panel['targets'][0]['expr']
 result=query(q)
 print(panel['title'], q, sep='\n')
 print('\n'.join(f"{m['metric'].get('name') or m['metric'].get('job','VM')}: {m['value'][1]}" for m in result))
