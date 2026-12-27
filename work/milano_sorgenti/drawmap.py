import json,pathlib
base=pathlib.Path(__file__).parent
data=json.loads((base/'ticinese.json').read_text())
s='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="1140" viewBox="90 480 1200 1140"><rect x="90" y="480" width="1200" height="1140" fill="#222138"/>'
def path(p,color,w=0):
 global s
 d=' '.join(str(x)+','+str(y) for x,y in p)
 s+=f'<polyline points="{d}" stroke="{color}" stroke-width="{w}" fill="'+('none' if w else color)+'"/>'
for b in data['buildings']:path(zip(b[1::2],b[2::2]),'#363753')
for a,b in data['roads']:path([data['points'][a],data['points'][b]],'#606781',5)
for w in data['water']:path(zip(w[1::2],w[2::2]),'#32899e',0 if w[0] else 22)
(base/'../../garage/milano/ticinese.svg').write_text(s+'</svg>')
