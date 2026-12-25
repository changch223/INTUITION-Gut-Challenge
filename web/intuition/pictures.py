# python3 pictures.py <work folder>: card.png (link preview, 1200x630) and icon.png, drawn with the game's own face and card
import subprocess,sys,os
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__))); S=sys.argv[1]
s=open('index.html').read()
card='''<script>document.body.innerHTML=`<div style="width:1200px;height:630px;background:linear-gradient(165deg,#2638dc,#131c96);display:grid;grid-template-columns:660px 1fr;align-items:center;padding:0 70px;color:#fffcf2;overflow:hidden">
<div><div style="width:150px">${Look.face('cool').replace('<svg','<svg style="width:150px;height:150px"')}</div><div style="font:800 82px/1.1 'Arial Rounded MT Bold',sans-serif;margin-top:20px">INTUITION++</div></div>
<div style="display:grid;grid-template-columns:1fr 1fr;gap:24px;height:430px"><i style="border-radius:44px;background:linear-gradient(#fffcf2 75%,#ffd66b 75%);display:grid;place-items:center;font:800 84px 'Arial Rounded MT Bold';color:#10133a">+6</i><i style="border-radius:44px;background:linear-gradient(#fffcf2 40%,#ff9187 40%);display:grid;place-items:center;font:800 84px 'Arial Rounded MT Bold';color:#10133a;transform:rotate(4deg)">×3</i></div></div>`;document.body.style.display='block'</script></body>'''
icon='''<script>document.body.innerHTML=`<div style="width:512px;height:512px;background:#2638dc;display:grid;place-items:center">${Look.face('happy').replace('<svg','<svg style="width:400px;height:400px"')}</div>`;document.body.style.display='block'</script></body>'''
for n,w,h,x in (('card',1200,630,card),('icon',512,512,icon)):
    f=f'{S}/{n}.html'; open(f,'w').write(s.replace('</body>',x))
    subprocess.run(["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",'--headless=new',f'--user-data-dir={S}/u{n}',f'--window-size={w},{h+120}','--virtual-time-budget=800',f'--screenshot={S}/{n}.png','file://'+f],capture_output=True)
    im=Image.open(f'{S}/{n}.png').convert('RGB').crop((0,0,w,h)); (im.resize((192,192),Image.LANCZOS) if n=='icon' else im).save(f'{n}.png',optimize=True)
