# Devuelve a REQ-00003 su historialEventos original (17 eventos). Solo ese campo.
import json, subprocess, urllib.request, urllib.parse, os
P='aquaspot-postventa'; ID='REQ-00003'
aqui=os.path.dirname(os.path.abspath(__file__))
doc=json.load(open(os.path.join(aqui,'REQ-00003_antes.json'),encoding='utf-8'))
tok=subprocess.run('gcloud auth print-access-token',shell=True,capture_output=True,text=True).stdout.strip()
url=f'https://firestore.googleapis.com/v1/projects/{P}/databases/(default)/documents/tickets/{ID}?updateMask.fieldPaths=historialEventos'
body={'fields':{'historialEventos':doc['fields']['historialEventos']}}
r=urllib.request.Request(url,data=json.dumps(body).encode(),headers={'Authorization':'Bearer '+tok,'Content-Type':'application/json'},method='PATCH')
print('restaurado, updateTime',json.load(urllib.request.urlopen(r))['updateTime'])
