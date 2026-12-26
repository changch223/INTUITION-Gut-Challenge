# python3 pictures.py <work folder>: card.png and <language>/card.png (link previews, 1200x630) and icon.png, drawn with the game's own face and card
import subprocess,sys,os
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__))); S=sys.argv[1]
s=open('index.html').read()
card='''<script>document.body.innerHTML=`<div style="width:1200px;height:630px;background:linear-gradient(165deg,#2638dc,#131c96);display:grid;grid-template-columns:660px 1fr;align-items:center;padding:0 70px;color:#fffcf2;overflow:hidden">
<div><div style="width:150px">${Look.face('cool').replace('<svg','<svg style="width:130px;height:130px"')}</div><div style="font:800 82px/1.1 'Arial Rounded MT Bold',sans-serif;margin-top:20px">INTUITION++</div><div style="font:800 44px/1.3 'Arial Rounded MT Bold','Hiragino Maru Gothic ProN','PingFang TC',sans-serif;margin-top:16px">DARE</div><div style="display:inline-block;font:800 27px/1.3 'Arial Rounded MT Bold','Hiragino Maru Gothic ProN','PingFang TC',sans-serif;margin-top:18px;background:#ffb21e;color:#10133a;border-radius:99px;padding:8px 24px">FREE</div></div>
<div style="display:grid;grid-template-columns:1fr 1fr;gap:24px;height:430px"><i style="border-radius:44px;background:linear-gradient(#fffcf2 75%,#ffd66b 75%);display:grid;place-items:center;font:800 84px 'Arial Rounded MT Bold';color:#10133a">+6</i><i style="border-radius:44px;background:linear-gradient(#fffcf2 40%,#ff9187 40%);display:grid;place-items:center;font:800 84px 'Arial Rounded MT Bold';color:#10133a;transform:rotate(4deg)">×3</i></div></div>`;document.body.style.display='block'</script></body>'''
icon='''<script>document.body.innerHTML=`<div style="width:512px;height:512px;background:#2638dc;display:grid;place-items:center">${Look.face('happy').replace('<svg','<svg style="width:400px;height:400px"')}</div>`;document.body.style.display='block'</script></body>'''
TX={'ja':('この1手、まねできる？','ダウンロードなしで遊べる'),'en':('Would you take this pick?','Play now, no download'),'ru':('Рискнёте так же?','Играйте без установки'),
'zh-Hant':('這一手，你敢跟嗎？','不用下載，馬上玩'),'zh-Hans':('这一手，你敢跟吗？','不用下载，马上玩'),
'de':('Würdest du sie nehmen?','Sofort spielen, ohne Download'),'fr':('Tu prendrais cette carte ?','Joue sans téléchargement'),'es':('¿Elegirías esta carta?','Juega ya, sin descargar'),
'pt-BR':('Você pegaria esta carta?','Jogue agora, sem baixar'),'ko':('너라면 고를래?','다운로드 없이 바로 플레이')}
jobs=[(l+'/card',1200,630,(card.replace("'Arial Rounded MT Bold','Hiragino Maru Gothic ProN','PingFang TC',",'ui-rounded,system-ui,') if l in('ru','ko') else card).replace('DARE',a).replace('FREE',b)) for l,(a,b) in TX.items()]+[('card',1200,630,card.replace('DARE',TX['en'][0]).replace('FREE',TX['en'][1])),('icon',512,512,icon)]
def draw(j):
    out,w,h,x=j; n=out.replace('/','-')
    f=f'{S}/{n}.html'; open(f,'w').write(s.replace('</body>',x))
    subprocess.run(["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",'--headless=new',f'--user-data-dir={S}/u{n}',f'--window-size={w},{h+120}','--virtual-time-budget=800',f'--screenshot={S}/{n}.png','file://'+f],capture_output=True,timeout=60)
    im=Image.open(f'{S}/{n}.png').convert('RGB').crop((0,0,w,h)); (im.resize((192,192),Image.LANCZOS) if n=='icon' else im).save(f'{out}.png',optimize=True)
from concurrent.futures import ThreadPoolExecutor
with ThreadPoolExecutor(2) as e: list(e.map(draw,jobs))
