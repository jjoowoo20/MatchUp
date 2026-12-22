"""공식 프로필 사진이 없는 선수: 위키미디어 사진에서 배경을 지우고 상반신만 잘라 server/data/cutouts 에 저장한다.

npm run players:build 다음에, server 폴더에서:
  pip install onnxruntime numpy pillow
  # https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2net_human_seg.onnx 를 받아서
  python scripts/cut-photos.py <u2net_human_seg.onnx 경로> --uefa   # npm run players:photos 로 받은 공식 사진
  python scripts/cut-photos.py <u2net_human_seg.onnx 경로>          # 공식 사진이 없는 나머지

이미 만든 선수는 건너뛴다. 결과를 눈으로 보고, 이상한 사진(뒷모습, 여러 명 등)은 지운 뒤
파일 이름(Q번호)을 cutouts/skip.txt 에 적으면 다시 만들지 않는다.
작가·라이선스는 cutouts/CREDITS.csv 에 적힌다 (CC BY 사진이라 지우면 안 된다).
"""
import csv, io, json, re, sys, time, urllib.error, urllib.parse, urllib.request
from collections import deque
from pathlib import Path

import numpy as np
import onnxruntime as ort
from PIL import Image, ImageFilter, ImageOps

if len(sys.argv) < 2: sys.exit(__doc__)
DATA=Path(__file__).resolve().parent.parent/'data'
OUT=DATA/'cutouts'
UA={'User-Agent':'FootballInfoApp/1.0 (student project)'}
sess=ort.InferenceSession(sys.argv[1],providers=['CPUExecutionProvider'])

def get(url):
    """위키미디어: 천천히, 쉬라고 하면(Retry-After) 그만큼 쉰다"""
    for _ in range(8):
        time.sleep(5)
        try:
            with urllib.request.urlopen(urllib.request.Request(url,headers=UA),timeout=60) as r:return r.read()
        except urllib.error.HTTPError as e:
            if e.code==404:raise
            time.sleep(int(e.headers.get('Retry-After') or 20)+3)
    raise RuntimeError('응답 없음')

def mask(im):
    a=np.asarray(im.resize((320,320),Image.LANCZOS),np.float32);a/=max(a.max(),1e-6)
    a=(a-np.array([.485,.456,.406],np.float32))/np.array([.229,.224,.225],np.float32)
    m=sess.run(None,{sess.get_inputs()[0].name:a.transpose(2,0,1)[None].astype(np.float32)})[0][0,0]
    return (m-m.min())/(m.max()-m.min()+1e-6)
def comps(b):
    lab=np.zeros(b.shape,int);out=[]
    for y,x in zip(*np.nonzero(b)):
        if lab[y,x]:continue
        n=len(out)+1;lab[y,x]=n;q=deque([(y,x)]);c=0
        while q:
            i,j=q.popleft();c+=1
            for a,d in((i+1,j),(i-1,j),(i,j+1),(i,j-1)):
                if 0<=a<b.shape[0] and 0<=d<b.shape[1] and b[a,d] and not lab[a,d]:lab[a,d]=n;q.append((a,d))
        out.append(c)
    return lab,out
def main(m):
    # 절반 크기에서 가장 큰 덩어리를 찾고 원래 크기로 되돌린다 (빠르게)
    f=m>.5;lab,c=comps(f.reshape(160,2,160,2).any((1,3)))
    if not c:return None
    k=int(np.argmax(c))+1;b=(lab==k).repeat(2,0).repeat(2,1)&f
    return b,c[k-1]/25600,(sorted(c)[-2]/c[k-1] if len(c)>1 else 0)
def head(b,W,H):
    """픽셀 단위 (머리 위 y, 머리 중심 x, 머리 높이)"""
    ys=np.nonzero(b.any(1))[0];top,bot=ys[0],ys[-1];sx,sy=W/320,H/320
    # 위쪽 덩어리만 따라 내려가며 폭 재기
    cols=np.nonzero(b[top])[0];cx=cols.mean();w=[]
    for y in range(top,bot+1):
        r=np.nonzero(b[y])[0]
        if not len(r):break
        # cx 를 포함하는 연속 구간
        g=np.split(r,np.nonzero(np.diff(r)>1)[0]+1);s=min(g,key=lambda s:max(s[0]-cx,cx-s[-1],0))
        w.append(len(s)*sx)
        if (y-top)*sy<1.2*max(w):cx=.8*cx+.2*s.mean()
    w=np.array(w);best=None
    for i in range(3,len(w)):
        h=i*sy;hw=np.median(w[max(1,i//4):i])
        if w[i]>1.55*hw and h>1.0*hw:best=(h,hw);break
    if best is None:return top*sy,cx*sx,None
    h,hw=best;return top*sy,cx*sx,min(h,1.55*hw)
def cut(path):
    im=ImageOps.exif_transpose(Image.open(path)).convert('RGB');W,H=im.size
    r=main(mask(im))
    if r is None:return None,'nobody'
    b,area,other=r;t,cx,h=head(b,W,H)
    info=dict(size=(W,H),area=round(area,2),other=round(other,2),head=h and round(h))
    ys,xs=np.nonzero(b);x0,x1=xs.min()*W/320,(xs.max()+1)*W/320;y1=(ys.max()+1)*H/320
    if h: # 머리 위 ~ 허리 (머리 높이의 약 3.1배)
        y1=min(y1,t+3.1*h);x0,x1=max(x0,cx-1.4*h),min(x1,cx+1.4*h)
    p=.06*(y1-t);q=0 if h and (x1-x0)>2.7*h else p
    box=[int(max(0,x0-q)),int(max(0,t-p)),int(min(W,x1+q)),int(min(H,y1))]
    c=im.crop(box);m=mask(c);b2=main(m)
    if b2 is None:return None,info
    lab=np.asarray(Image.fromarray((b2[0]*255).astype('uint8')).filter(ImageFilter.MaxFilter(7)))>0
    a=np.clip((m-.35)/.4,0,1)*lab
    al=Image.fromarray((a*255).astype('uint8')).resize(c.size,Image.BICUBIC)
    # 잘린 옆면은 부드럽게 사라지게
    A=np.asarray(al,np.float32);w=A.shape[1];f=max(4,int(.09*w));ramp=np.linspace(0,1,f)**.8
    if A[:,:3].max()>120:A=A.copy();A[:,:f]*=ramp
    if A[:,-3:].max()>120:A=A.copy();A[:,-f:]*=ramp[::-1]
    al=Image.fromarray(A.astype('uint8'))
    c.putalpha(al);bb=al.point(lambda v:255 if v>40 else 0).getbbox();c=c.crop(bb)
    info['out']=c.size;info['fill']=round(float(np.asarray(c.getchannel('A')).mean()/255),2)
    # 얼굴만 크게 찍힌 사진은 머리 위를 비워서 다른 선수와 얼굴 크기를 맞춘다
    lim=2.35*h if h else 1.75*c.height/1.25
    if c.height<lim:
        n=Image.new('RGBA',(c.width,int(lim)),(0,0,0,0));n.paste(c,(0,n.height-c.height));c=n
    c.thumbnail((420,460),Image.LANCZOS);return c,info

def portrait(f):
    """UEFA 공식 사진(흰 배경)에서 배경만 지운다"""
    im=Image.open(f).convert('RGB');W,H=im.size;m=mask(im);r=main(m)
    if r is None:return None
    b=r[0];t,cx,h=head(b,W,H)
    near=np.asarray(Image.fromarray((b*255).astype('uint8')).filter(ImageFilter.MaxFilter(9)))>0
    a=np.clip((m-.3)/.45,0,1)*near;A=np.asarray(Image.fromarray((a*255).astype('uint8')).resize((W,H),Image.BICUBIC),np.float32)
    px=np.asarray(im,np.float32);al=A[...,None]/255
    # 흰 배경이 머리카락 가장자리에 묻은 것 빼기
    px=np.where(al>.05,np.clip((px-255*(1-al))/np.maximum(al,.35),0,255),px)
    f2=int(.06*W);ramp=np.linspace(0,1,f2)
    if A[:,:3].max()>120:A=A.copy();A[:,:f2]*=ramp
    if A[:,-3:].max()>120:A=A.copy();A[:,-f2:]*=ramp[::-1]
    o=Image.fromarray(px.astype('uint8'));al=Image.fromarray(A.astype('uint8'));o.putalpha(al)
    bb=al.point(lambda v:255 if v>40 else 0).getbbox();o=o.crop(bb)
    lim=int(o.height*1.28);n=Image.new('RGBA',(o.width,lim),(0,0,0,0));n.paste(o,(0,lim-o.height));return n

def credit(title):
    q=urllib.parse.urlencode(dict(action='query',format='json',prop='imageinfo',iiprop='extmetadata',iiextmetadatafilter='Artist|LicenseShortName|LicenseUrl',titles='File:'+title))
    page=next(iter(json.loads(get('https://commons.wikimedia.org/w/api.php?'+q))['query']['pages'].values()))
    m=page['imageinfo'][0]['extmetadata'];v=lambda k:re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',m.get(k,{}).get('value',''))).strip()
    return v('Artist')[:120],v('LicenseShortName'),v('LicenseUrl')

def run():
    OUT.mkdir(exist_ok=True)
    skip=set((OUT/'skip.txt').read_text().split()) if (OUT/'skip.txt').exists() else set()
    credits=OUT/'CREDITS.csv'
    if not credits.exists():credits.write_text('file,player,source,author,license,license_url\n',encoding='utf-8-sig')
    for key,p in json.loads((DATA/'players.json').read_text(encoding='utf-8')).items():
        q=p.get('q')
        if not q or p.get('kit') or p.get('photo') or not p.get('img') or q in skip or (OUT/f'{q}.webp').exists():continue
        title=urllib.parse.unquote(urllib.parse.urlparse(p['img']).path.split('/')[-1]).replace('_',' ')
        try:
            image,_=cut(io.BytesIO(get(p['img'].replace('width=500','width=960'))))
            if image is None:print('사람을 못 찾음',key);continue
            row=[q,key.split('|')[0],'https://commons.wikimedia.org/wiki/File:'+urllib.parse.quote(title.replace(' ','_')),*credit(title)]
        except Exception as e:print('건너뜀',key,e);continue
        image.save(OUT/f'{q}.webp',quality=82,method=6)
        with credits.open('a',encoding='utf-8',newline='') as f:csv.writer(f,lineterminator='\n').writerow(row)
        print(q,key)

def run_uefa():
    folder=DATA.parent/'.cache'/'official'
    for f in sorted(folder.glob('*.jpg')):
        out=f.with_suffix('.webp')
        if out.exists():continue
        try:image=portrait(f)
        except Exception as e:print('건너뜀',f.name,e);continue
        if image:image.save(out,quality=88)

run_uefa() if '--uefa' in sys.argv else run()
