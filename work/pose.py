import json,struct,numpy as np
raw=bytearray(open('work/source/kinki.glb','rb').read())
n=struct.unpack_from('I',raw,12)[0];j=json.loads(raw[20:20+n])
def view(i,d='f',w=3):
 b=j['bufferViews'][i];return np.frombuffer(raw,d,count=b['byteLength']//4,offset=n+28+b.get('byteOffset',0)).reshape(-1,w)
p=view(1)
v=(p[:,[0,2,1]]+[0,0,.49745])*1.77
from PIL import Image,ImageDraw
import glob
import io; im=Image.open(io.BytesIO(raw[n+28+j['bufferViews'][4]['byteOffset']:])).convert('RGB')
uv=view(3,'f',2)*im.size
mask=Image.new('L',im.size);draw=ImageDraw.Draw(mask)
for f in view(0,'i'):
 x,y,z=v[f].mean(0)
 if .79<z<1.068 and abs(y-.034)>.123:
  draw.polygon([tuple(t) for t in uv[f]],fill=255)
rgb=np.array(im,dtype=float);r,g,b=rgb.transpose(2,0,1)
m=(np.array(mask)>0)&(g>r*.46)&(b<r*.8)&(r>55)
rgb[m]*=[.93,.44,.49]
Image.fromarray(rgb.astype('uint8')).save('work/tuta.jpg',quality=92)
