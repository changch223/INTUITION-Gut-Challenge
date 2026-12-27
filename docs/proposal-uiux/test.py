# 試作の自動確認: python3 test.py <作業フォルダ>
# 1) 乱数で通しプレイ(エラー、止まり、表示の壊れ)  2) 自分→友だちの流れ。同じ条件・同じ手なら同じ結果か  3) 全場面と各幅の画像
import subprocess,sys,os,re,concurrent.futures as cf
S=sys.argv[1];C="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";s=open('index.html').read()
run=lambda n,*a:subprocess.run([C,'--headless=new',f'--user-data-dir={S}/u{n}',*a],capture_output=True,text=True).stdout
HEAD='<script>self.testSpeed=SPEED;self.onerror=(m,u,l)=>{document.documentElement.dataset.err=m+" "+l}</script>'
def write(name,speed,tail):
    f=f'{S}/{name}.html';src=re.sub(r'<link href="https://fonts[^>]*>','',s) if name[0]=='p' else s  # 通しプレイは字体を取りに行かない
    open(f,'w').write(src.replace('<script>',(HEAD.replace('SPEED',speed))+'<script>',1).replace('</body>',tail+'</body>'));return 'file://'+f
BOT='''<script>{const MODE="%s",q=s=>document.querySelector(s),ph=q("#ph");let runs=0,wins=0,n=0,bad=0,log=[];const pol=()=>{const[a,b]=ph.dataset.pos.split("-").map(Number);return (a*7+b*3)%%5<2?0:1};
const iv=setInterval(()=>{n++;document.body.dataset.log="STALL "+n+ph.textContent.slice(0,200);if(/NaN|undefined|null/.test(ph.textContent))bad++;
const end=q("#sheet:not([hidden]) #again"),send=q("#send"),acc=q("#acc");
if(acc){acc.click();return}
if(end){const v=game.state.vals.join(",")+"|"+game.state.marks.join("");log.push(v);if(MODE==="friend"){if(send){send.click();return}clearInterval(iv);document.body.dataset.log="same="+(log[0]===log[1])+" "+log[0]+" "+q("#sheet h3").textContent;return}
if(ph.textContent.includes("全クリア"))wins++;if(++runs>=2){clearInterval(iv);document.body.dataset.log=`runs ${runs} wins ${wins} bad ${bad} overflow ${document.documentElement.scrollWidth-innerWidth}`;return}end.click();return}
const x=q("#nx");if(x){const b=q(".buy button:not(:disabled)");(b||x).click();return}
const go=q("#go.rdy");if(go&&(MODE==="friend"||n%%2)){go.click();return}
if(MODE!=="friend"&&n%%5===0){const it=q(".items:not([hidden]) button:not([hidden]):not(.on):not(#i-shield)");if(it&&ph.dataset.busy==="0"){it.click();return}}
if(ph.dataset.busy==="0")q("#c"+(MODE==="friend"?pol():Math.random()<.5?0:1)).click()},25)}</script>'''
def play(k,mode,*x):
    o=run(f'p{k}',*x,'--window-size=1200,900','--virtual-time-budget=16000','--dump-dom',write(f'p{k}','.02',BOT%mode))
    return f'{mode}{x}: '+str(re.findall('data-log="([^"]*)"',o))+' err='+str(re.findall('data-err="([^"]*)"',o))
def shot(i,extra='',ms=2500,name=None):
    n=name or f's{i}';u=write(n,'undefined',f'<script>document.querySelector("header .in>div").style.display="none";document.getElementById("sc{i}").click();{extra}</script>')
    run(n,'--window-size=500,880',f'--virtual-time-budget={ms}',f'--screenshot={S}/{n}.png',u)
def page(w,h):
    f=f'{S}/w{w}.html';open(f,'w').write(f"<body style='margin:0'><iframe src='file://{os.path.abspath('index.html')}' style='width:{w}px;height:{h}px;border:0'></iframe>")
    run(f'w{w}',f'--window-size={max(500,w)},{h}','--virtual-time-budget=3000',f'--screenshot={S}/w{w}.png','file://'+f)
with cf.ThreadPoolExecutor(6) as e:
    P=[e.submit(play,k,'random',*(['--force-prefers-reduced-motion'] if k>7 else [])) for k in range(10)]+[e.submit(play,10,'friend')]
    X=[e.submit(shot,i) for i in range(7)]+[e.submit(shot,2,'setTimeout(()=>document.getElementById("c1").click(),300)',t,f'm{t}') for t in (1450,1560,1750)]+[e.submit(page,*a) for a in ((1100,7600),(700,8400),(400,10500))]
    [print(p.result()) for p in P];[x.result() for x in X]
from PIL import Image
def join(names,out):
    ims=[Image.open(f'{S}/{n}.png') for n in names];w=Image.new('RGB',(sum(i.width for i in ims),max(i.height for i in ims)));x=0
    for i in ims: w.paste(i,(x,0));x+=i.width
    w.save(f'{S}/{out}.png')
join(['w400','w700'],'W');join(['s0','s1','s2','s3'],'A');join(['s4','s5','s6'],'B');join(['m1450','m1560','m1750'],'M')
