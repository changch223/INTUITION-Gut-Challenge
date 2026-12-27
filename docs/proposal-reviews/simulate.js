// jsc ../redesign/reference/core.js simulate.js : レビューのお願いの条件が、何プレイ目までに満たされるか(アプリが頼む回数の見積もり。レビュー数の予測ではない)。
const N=6000,RUNS=10,log=typeof print==='function'?print:console.log;
function gut(ps){if(ps.length<5)return 0;let d=[1];for(const[p]of ps){const n=Array(d.length+1).fill(0);d.forEach((v,k)=>{n[k]+=v*(1-p);n[k+1]+=v*p});d=n}
  const b=ps.filter(x=>x[1]).length;return Math.min(99,Math.max(1,Math.round(100*(d.slice(b+1).reduce((a,v)=>a+v,0)+d[b]/2))))}
// skill: 期待値の高い札を選ぶ割合。残りはでたらめ。店は買える祝福を順に買う。目標に届いたらすぐ次へ。
function play(seed,skill,tm){const G=newG(seed,0);if(tm)G.tm=tm;G.pair=genPair(G);const ps=[];
  while(G.phase==='play'||G.phase==='shop'){
    if(G.phase==='shop'){for(const k of shopOffer(G))buyBless(G,k);nextStage(G);continue}
    const ev=G.pair.map(c=>c.fog?0:deltaOf(G,c)*(1-c.p));
    const i=Math.random()<skill?(ev[1]>ev[0]?1:0):(Math.random()<.5?1:0);
    ps.push([G.pair[i].p,G.pair[i].boom]);pickCard(G,i);
    if(canClear(G))clearStage(G);else if(G.picks<=0)failStage(G);else G.pair=genPair(G)}
  return{win:G.phase==='win',gut:gut(ps),total:G.total,cleared:G.marks.filter(m=>m).length}}
const seed=()=>(Math.random()*4294967296)>>>0;
// free: 毎回新しい札。daily: 1日3回、同じ札で打ち直し(2回目以降は直感力なし)。
for(const[mode,tm]of[['フリープレイ',0],['デイリーを1日3回',DAILY_TM]])for(const[name,skill]of[['半分は勘',.5],['ほぼ期待値どおり',.9]]){
  const now=Array(RUNS+1).fill(0),next=Array(RUNS+1).fill(0);let w=0;
  for(let n=0;n<N;n++){let a=0,b=0,best=0,s=0;for(let r=1;r<=RUNS;r++){const fresh=!tm||r%3===1;if(fresh)s=seed();const x=play(s,skill,tm);w+=x.win;
      const good=x.win||(fresh&&x.gut>=80);if(!a&&r>=3&&good)a=r;if(!b&&r>=3&&(good||x.total>best&&x.cleared>=2))b=r;best=Math.max(best,x.total);
      if(a)now[r]++;if(b)next[r]++}}
  const f=o=>[3,5,10].map(r=>r+'回目 '+(100*o[r]/N).toFixed(0)+'%').join(' / ');
  log(mode,name,'全クリア',(100*w/N/RUNS).toFixed(1)+'%','| 今',f(now),'| 案',f(next))}
