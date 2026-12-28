from PIL import Image
import glob,json,os
os.makedirs('c',exist_ok=True); D={}
for f in sorted(glob.glob('r/[tcs]_*.png')):
    a=Image.open(f); b=a.getbbox(); n=os.path.basename(f)[:-4]
    a.crop(b).save('c/'+n+'.png'); D[n]=[b[0],b[1],b[2]-b[0],b[3]-b[1],a.width,a.height]
open('misure.js','w').write('const M='+json.dumps(D))
