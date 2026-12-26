# python3 test.py <work folder>: plays index.html in headless Chrome.
# 1) random full runs in every language  2) challenge -> accept -> same picks = draw, and the reply link  3) broken links open today's game  4) pictures
import subprocess,sys,os,re,concurrent.futures as cf
os.chdir(os.path.dirname(os.path.abspath(__file__)))
S=sys.argv[1]; os.makedirs(S,exist_ok=True)
C="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; s=open('index.html').read()
def run(n,*a):
    try: return subprocess.run([C,'--headless=new',f'--user-data-dir={S}/u{n}',*a],capture_output=True,text=True,timeout=50).stdout
    except subprocess.TimeoutExpired: return 'TIMEOUT'
HEAD='<script>self.testSpeed=SPEED;self.onerror=(m,u,l)=>{document.documentElement.dataset.err=m+" "+l}</script>'
def write(name,speed,tail):
    f=f'{S}/{name}.html'; open(f,'w').write(s.replace('<script>',HEAD.replace('SPEED',speed)+'<script>',1).replace('</body>',tail+'</body>')); return 'file://'+f
BOT='''<script>{const MODE="%s",q=s=>document.querySelector(s),ph=q("#ph");let runs=0,n=0,bad=0,first="";
const pol=()=>{const[a,b]=ph.dataset.pos.split("-").map(Number);return (a*7+b*3)%%5<2?0:1};
const iv=setInterval(()=>{n++;document.body.dataset.log="STALL "+n+ph.textContent.slice(0,150);if(/NaN|undefined|\\bnull\\b|%%(\\d\\$)?(lld|@)/.test(ph.textContent))bad++;
const acc=q("#acc");if(acc){acc.click();return}
const again=q("#sheet:not([hidden]) #again");
if(again){const me=Link.code(game.ui.done);
if(MODE==="friend"){if(!first){first=me;game.run(Link.parse(me));/* a deck already played shows its result */if(game.ui.sheet!=="end")bad+=100;localStorage.clear();game.run(Link.parse(me));return}
clearInterval(iv);const h=q("#sheet h3").textContent;game.run(Link.parse(first),Link.parse(me));document.body.dataset.log="same="+(first===me)+" "+h+" / answer: "+game.ui.sheet+(game.ui.lock=0,q("#rematch").click(),!game.ui.sheet&&!game.ui.rival&&!game.ui.practice?" rematch ok":" REMATCH BAD")+" bad "+bad+" "+first;return}
if(++runs>=2){clearInterval(iv);document.body.dataset.log=`runs ${runs} bad ${bad} overflow ${document.documentElement.scrollWidth-innerWidth} link ${Link.code(Link.parse(me))===me}`;return}again.click();return}
const x=q("#nx");if(x){const b=q(".buy button:not(:disabled)");(b||x).click();return}
const go=q("#go.rdy");if(go&&(MODE==="friend"||n%%2)){go.click();return}
if(MODE!=="friend"&&n%%5===0){const it=q(".items:not([hidden]) button:not([hidden]):not(.on):not(#i-shield)");if(it&&ph.dataset.busy==="0"){it.click();return}}
if(ph.dataset.busy==="0")q("#c"+(MODE==="friend"?pol():Math.random()<.5?0:1)).click()},25)}</script>'''
def play(k,mode,q='',*x):
    o=run(f'p{k}',*x,'--window-size=500,860','--virtual-time-budget=16000','--dump-dom',write(f'p{k}','.02',BOT%mode)+q)
    return f'{mode} {q[:60]}{x}: '+str(re.findall('data-log="([^"]*)"',o))+' err='+str(re.findall('data-err="([^"]*)"',o))+(o if o=='TIMEOUT' else '')
BAD=['?c=1','?c=<img src=x onerror=alert(1)>','?c=1-d-zzzzzzz-0-1-0-0','?c=1-f-1-9-1-0-0','?c=1-f-1-0-1.2-0-0','?c=1-f-1-0-1-0-7.9.zz.a.1.1.1.1','?c=1-d-1-3-1-0-0']
def broken(i):
    u=write(f'b{i}','.02','<script>document.body.dataset.log=game.ui.sheet+"|daily="+game.ui.daily+"|best="+(game.ui.rival&&game.ui.rival.best)</script>')
    o=run(f'b{i}','--virtual-time-budget=1500','--dump-dom',u+BAD[i]); return BAD[i]+' -> '+str(re.findall('data-log="([^"]*)"',o))+str(re.findall('data-err="([^"]*)"',o))
# A covered game cannot be used (double Enter on the clear button), and a reload goes on where the run was.
GUARD='''<script>{let L=[],step=0,a;const q=s=>document.querySelector(s),ph=q("#ph"),snap=()=>JSON.stringify([game.state.coins,game.state.vals,game.state.marks,game.state.value,game.state.picks]);
const iv=setInterval(()=>{document.body.dataset.log="STALL step "+step+" "+L;
if(step===0){if(game.ui.sheet==="end"){game.start({seed:Math.floor(Math.random()*1e6)});return}
const go=q("#go.rdy");if(go){go.click();if(game.ui.sheet!=="shop")return;a=snap();go.disabled=false;go.click();q("#c0").click();L.push("double "+(snap()===a),"inert "+!!go.closest("[inert]"));step=1;return}if(ph.dataset.busy==="0")q("#c0").click();return}
const again=()=>{const o={seed:game.state.seed,lv:0,daily:game.ui.daily};game.run(o.daily?null:{...o,vals:[1],marks:[0],best:null})};
if(step===1){again();L.push("shop kept "+(game.ui.sheet==="shop"&&snap()===a));step=2;return}
if(step===2){const n=q("#nx");if(n){n.click();return}if(ph.dataset.busy==="0"){q("#c1").click();if(game.ui.pick===1)step=3}return}
if(step===3&&game.ui.ev){a=snap();again();L.push("pick kept "+(snap()===a&&game.state.stage===2)+(snap()===a?"":" "+a+" "+snap()+" "+game.ui.sheet));clearInterval(iv);document.body.dataset.log=L.join(", ")}},7)}</script>'''
def guard():
    o=run('g','--virtual-time-budget=14000','--dump-dom',write('g','.2',GUARD)); return 'guard: '+str(re.findall('data-log="([^"]*)"',o))+' err='+str(re.findall('data-err="([^"]*)"',o))
GOOD='1-f-3z9k-0-2s.4b.5k-110-3.4.1o.m.8c.6o.99.1'
# The folder decides the language, a challenge the reader's browser; the store link says where the player came from.
def folder(i):
    page,q=[('index','?s=sns'),('ja/index',''),('ru/index','?s=share'),('zh-Hans/index','?s=<b>'),('ja/index','?c='+GOOD),('ja/index','?c='+GOOD+'&s=share'),('de/index',''),('pt-BR/index','?s=share'),('ko/index','')][i]
    f=f'{S}/l{i}.html'; open(f,'w').write(open(page+'.html').read().replace('</body>','<script>game.ui.sheet||game.start();document.body.dataset.log=LANG+" "+document.title.slice(0,14)+" "+(()=>{game.run(null);for(let k=0;k<9;k++)0;const R=Link.parse("'+GOOD+'");game.run(R,R);return document.querySelector("#app").href})()</script></body>'))
    o=run(f'l{i}','--lang=en-US','--virtual-time-budget=1200','--dump-dom','file://'+f+q); return page+q[:14]+' -> '+str(re.findall('data-log="([^"]*)"',o))+str(re.findall('data-err="([^"]*)"',o))
# The row with the picks and the streak: longest case (9 picks, 8 streak marks) in every language, on the narrowest phones: gap / right margin / smallest dot.
ROW="""<script>{const q=s=>document.querySelector(s),d=(n,c)=>`<span class="dots ${c}">${'<i class="on"></i>'.repeat(n)}</span>`,L=[];
for(const [p,m,x] of [[9,4,'2'],[9,8,'2.75'],[7,4,'1.75']]){q('.hands').innerHTML=T('剩 %lld 手',p)+d(p,'');q('.run').style.visibility='';q('.run').innerHTML=T('連中')+d(m,m>4?'long':'')+'<b>×'+x+'</b>';
const R=e=>{const r=document.createRange();r.selectNodeContents(q(e));return r.getBoundingClientRect()},a=R('.hands'),b=R('.run');L.push(Math.round(b.left-a.right)+'/'+Math.round(innerWidth-b.right)+'/'+Math.round(Math.min(...[...document.querySelectorAll('.dots i')].map(e=>e.getBoundingClientRect().width))))}document.body.dataset.log=L.join(' ')}</script>"""
def row(l,w):
    u=write(f'r{l}{w}','.02',ROW)+'?l='+l; f=f'{S}/fr{l}{w}.html'
    open(f,'w').write(f"<body><iframe src='{u}' style='width:{w}px;height:700px;border:0'></iframe><script>onload=()=>setTimeout(()=>document.body.dataset.log=frames[0].document.body.dataset.log,300)</script>")
    o=run(f'r{l}{w}','--allow-file-access-from-files','--virtual-time-budget=2500','--dump-dom','file://'+f); v=re.findall('<body data-log="([^"]*)"',o)
    ok=v and all(int(x)>=2 for p in v[0].split() for x in p.split('/')); return f'row {l} {w}: {v} '+('ok' if ok else 'TOO WIDE')
def shot(n,q,w,h,js=''):
    u=write(n,'undefined',f'<script>{js}</script>')+q; f=f'{S}/f{n}.html'
    open(f,'w').write(f"<body style='margin:0'><iframe src='{u}' style='width:{w}px;height:{h}px;border:0'></iframe>")
    run(n,'--allow-file-access-from-files',f'--window-size={max(500,w)},{h}','--virtual-time-budget=2500',f'--screenshot={S}/{n}.png','file://'+f)
END=f"const R=Link.parse('{GOOD}');game.run(R,Link.parse('1-f-3z9k-0-2s.4b.5k.7k-1120-2.3.y.a.8c.3o.4b.0'))"
SHOP="const g=setInterval(()=>{const go=document.querySelector('#go.rdy');if(game.ui.sheet){clearInterval(g);return}if(go)go.click();else document.querySelector('#c0').click()},20)"
with cf.ThreadPoolExecutor(4) as e:
    P=[e.submit(play,i,'random','?l='+l) for i,l in enumerate(['ja','en','ru','zh-Hant','zh-Hans','de','fr','es','pt-BR','ko'])]+[e.submit(play,15,'random','?l=en','--force-prefers-reduced-motion'),e.submit(play,16,'friend','?l=ja')]
    B=[e.submit(broken,i) for i in range(len(BAD))]
    B.append(e.submit(guard)); B+=[e.submit(folder,i) for i in range(9)]
    B+=[e.submit(row,l,w) for l in ('ja','en','ru','zh-Hant','zh-Hans','de','fr','es','pt-BR','ko') for w in (320,375)]
    X=[e.submit(shot,*a) for a in (('a1','?l=ja',390,844),('a2','?l=ja&c='+GOOD,390,844),('a3','?l=ja',390,844,END),('b1','?l=ru',320,568),('b2','?l=en&c='+GOOD,320,568),('b3','?l=ru',320,568,END),*((f'{l}{n}',f'?l={l}'+q,320,568,*j) for l in ('de','fr','es','pt-BR','ko') for n,q,j in ((1,'',()),(2,'&c='+GOOD,()),(3,'',(END,)),(4,'',(SHOP,)))))]
    [print(p.result()) for p in P+B]; [x.result() for x in X]
from PIL import Image
for o,ns in (('A',['a1','a2','a3']),('B',['b1','b2','b3']),*((l,[l+n for n in '1234']) for l in ('de','fr','es','pt-BR','ko'))):
    ims=[Image.open(f'{S}/{n}.png').convert('RGB') for n in ns]; ims=[i.crop((0,0,i.width*(390 if o=='A' else 320)//500,i.height)) for i in ims]
    w=Image.new('RGB',(sum(i.width for i in ims),ims[0].height)); x=0
    for i in ims: w.paste(i,(x,0)); x+=i.width
    w.save(f'{S}/{o}.png')
