import struct,numpy as np
from PIL import Image
d=open('/home/user/qdc/maps/'+__import__('sys').argv[1]+'.bsp','rb').read(); pal=np.frombuffer(open('/home/user/qdc/tools/palette.lmp','rb').read(),np.uint8).reshape(-1,3)
o,l=struct.unpack('<ii',d[20:28]); n=struct.unpack('<i',d[o:o+4])[0]
T={}
for i in range(n):
    p=struct.unpack('<i',d[o+4+4*i:o+8+4*i])[0]
    if p<0: continue
    nm=d[o+p:o+p+16].split(b'\0')[0].decode(); w,h,m=struct.unpack('<iii',d[o+p+16:o+p+28])
    T[nm]=Image.fromarray(pal[np.frombuffer(d[o+p+m:o+p+m+w*h],np.uint8).reshape(h,w)])
import sys
for k in T: T[k].save('/tmp/tx/'+sys.argv[2]+'_'+k.replace('*','#').replace('+','%2')+'.png'); print(k,T[k].size,end='; ')
