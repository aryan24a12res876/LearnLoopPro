import json,uuid,http.client
room=uuid.uuid4().hex[:8].upper()
def call(op,**fields):
 c=http.client.HTTPConnection('127.0.0.1',8082)
 c.request('POST','/lab',json.dumps(dict(op=op,room=room,**fields)))
 r=c.getresponse()
 assert r.status==200,r.status
 data=json.load(r)
 assert 'error' not in data,data
 return data
assert call('status')['cache']
assert call('start',id=0)['choices'][3]=='7/12'
assert call('next',id=0,first=0)['choices'][3]=='5/6'
for i in range(2):
 assert call('save',id=0,first=0,last=3,confident=True,token='test1234567')['recovered']
assert call('report')['rows']=={'both':[1,1,1]}
print('Serverpod, PostgreSQL, Redis, retry and scoring passed.')
