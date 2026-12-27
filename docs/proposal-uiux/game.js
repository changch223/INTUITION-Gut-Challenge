// 遊べる試作。ルールは core.js（アプリと同じ）を呼ぶだけで、ここには画面と演出しかない。
const Look = (() => {
  const D = '#10133a', L = (d, w = 5) => `<path d="${d}" fill="none" stroke="${D}" stroke-width="${w}" stroke-linecap="round"/>`;
  const plus = (n, w, y = 46) => [33, 67].map(x => L(`M${x - n} ${y}H${x + n}M${x} ${y - n}V${y + n}`, w)).join('');
  const FACE = {
    idle: plus(8, 5) + L('M41 70Q50 78 59 70'), nerv: plus(6, 5) + L('M37 73q4-6 8 0t8 0 8 0', 4),
    happy: plus(11, 7, 44) + `<path d="M34 66H66Q50 94 34 66" fill="${D}"/>`,
    miss: plus(6, 5, 50) + L('M23 38L36 33M77 38L64 33', 4) + L('M41 77Q50 68 59 77'),
    cool: plus(11, 7, 44) + L('M36 70Q52 84 65 66') };
  const face = m => `<svg viewBox="0 0 100 100" aria-hidden="true"><rect x="10" y="15" width="80" height="80" rx="24" fill="#c97f00"/><rect x="10" y="9" width="80" height="80" rx="24" fill="#ffb21e" stroke="#fffcf2" stroke-width="4"/>${FACE[m]}</svg>`;
  const TINT = ['#8fe0c4', '#ffd66b', '#ffb07c', '#ff9187'], pc = p => Math.round(p * 100), fmt = n => n.toLocaleString('ja-JP');
  // カードの表。o = {op,n,p,d,to,tag,fog}
  const front = o => `<span class="lv" style="height:${o.fog ? 0 : pc(o.p)}%;background:${TINT[o.d - 1]}"></span><span class="t">${o.tag ? `<b class="${o.tag[1]}">${o.tag[0]}</b>` : ''}</span><span class="n">${o.fog ? '?' : o.op + o.n}</span><span class="to">${o.fog ? 'めくるまで不明' : `当たると ${fmt(o.to)}`}</span><span class="d">${o.fog ? 'はずれ ?' : `はずれ ${pc(o.p)}%`}</span>`;
  return { face, front, fmt, pc };
})();

const Sound = (() => {
  // アプリの SynthSounds と同じ音程。はずれだけ、低い2音に替えている。
  let ctx, on = true;
  const S = [523, 587, 659, 784, 880, 1047, 1175, 1319, 1568];
  const T = {
    tick: s => [[620 + s * 110, .05, 'square', .035, 0]],
    safe: n => { const f = S[Math.min(9, Math.max(1, n)) - 1]; return [[f, .24, 'triangle', .14, 0], [f * 1.5, .32, 'sine', .06, .06]] },
    miss: () => [[294, .2, 'triangle', .13, 0], [208, .34, 'triangle', .13, .12]],
    shield: () => [[880, .12, 'sine', .1, 0], [1320, .26, 'sine', .08, .08]],
    goal: () => [659, 784, 1047].map((f, i) => [f, .18, 'triangle', .1, .14 + i * .08]),
    clear: () => [523, 659, 784, 1047, 1319].map((f, i) => [f, .26, 'triangle', .12, i * .09]),
    fail: () => [392, 330, 262].map((f, i) => [f, .3, 'triangle', .09, i * .14]),
    coin: () => [[1319, .08, 'square', .045, 0], [1760, .14, 'square', .045, .06]],
    item: () => [[988, .1, 'triangle', .1, 0], [1319, .12, 'triangle', .08, .07]] };
  return {
    get on() { return on }, toggle() { on = !on },
    play(k, a) {
      if (!on || !(self.AudioContext || self.webkitAudioContext)) return;
      try {
        ctx ??= new (self.AudioContext || self.webkitAudioContext)(); ctx.resume();
        for (const [f, d, w, g, at] of T[k](a)) {
          const o = ctx.createOscillator(), v = ctx.createGain(), t = ctx.currentTime + at;
          o.type = w; o.frequency.value = f; v.gain.setValueAtTime(g, t); v.gain.exponentialRampToValueAtTime(.0001, t + d);
          o.connect(v).connect(ctx.destination); o.start(t); o.stop(t + d + .02);
        }
      } catch { on = false }
    } };
})();

const Game = root => {
  const { face, front, fmt, pc } = Look, q = s => root.querySelector(s);
  const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
  const T = calm ? { tick: 0, reveal: .04, hold: 0, deal: .26 } : { tick: .115, reveal: .14, hold: .34, deal: .8 }; // アプリと同じ秒数
  const ic = d => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
  const ITEM = { shield: ['お守り', ic('<path d="M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6z"/>'), 4], peek: ['透視', ic('<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>'), 3], roll: ['リロール', ic('<path d="M20 11a8 8 0 1 0-2 6M20 4v7h-7"/>'), 2], dbl: ['ダブル', ic('<path d="M3 8l7 8M10 8l-7 8M14 10a3 3 0 1 1 5 2l-5 4h6"/>'), 3] };
  const BLJ = { add: ['上乗せ', '「＋」のカードの点数 +25%'], snow: ['雪だるま式', '「×」のカードの倍率 +0.5'], cool: ['安定の手', 'いちばん安全なカードは絶対はずれない'], gamb: ['ギャンブラー', 'いちばん危険なカードの得点が1.5倍'], hot: ['連勝体質', '連続ボーナスの上限が3倍に'], grit: ['不屈', 'はずれても、連続は半分残る'], hand: ['もう一手', '毎ステージ、手数 +1'], eye: ['千里眼', 'ステージごとに透視を1個もらう'], bank: ['利息', 'クリア時、$5ごとに +$1（最大$3）'], defuse: ['はずれ帳消し', '各ステージ、最初のはずれを無効に'] };
  const MODJ = { heat: '連続ボーナスの伸びが2倍', calm: 'いちばん危険なカードは出ない', wild: '「×」のカードが2倍出やすい', lean: '手数 −1、クリア報酬 +$3', rich: '残した手が、1手 $2になる', small: 'いちばん安全なカードの点数が2倍', fuse: 'はずれ +8%、「＋」の点数 1.4倍', gold: '当てるたびに +$1' };
  const BOSSJ = { fog: '1枚は中身が見えない', crush: 'はずれると、点数が半分になる', short: '手数 −2', shaky: 'すべてのカードのはずれ +10%' };
  const TYPE = [['なぜか当たらない安全主任', '石橋たたきの達人', '静かなる預言者'], ['運命に試される者', '冷静な観察者', '第六感の持ち主'], ['はずれアーティスト', 'スリルの冒険家', '選ばれし勝負師']];
  let G, ui, tok = 0, shown = 0;

  root.innerHTML = `<div id="heat"></div><div id="stagebox">
<div class="top"><div class="steps" role="img"></div><span class="coin"></span><button id="snd" class="ib" data-a="snd"></button></div>
<div class="vs" hidden></div><div class="rule"></div>
<div class="head"><div class="face"></div><div><div class="sc"><b></b><span></span></div><div class="say" aria-live="polite"></div></div></div>
<div class="meta"><span class="hands"></span><span class="run"></span></div>
<div class="pair">${[0, 1].map(i => `<button class="card" id="c${i}" data-a="pick" data-i="${i}"><span class="flip"><span class="fr"></span><span class="bk"></span></span></button>`).join('')}</div>
<div class="bl"></div><div class="items">${Object.keys(ITEM).map(k => `<button id="i-${k}" data-a="item" data-k="${k}">${ITEM[k][1]}<span></span></button>`).join('')}</div>
<button id="go" data-a="bank"><span class="f"></span><span class="gt"></span></button></div><div id="fx" aria-hidden="true"></div><div id="sheet" hidden></div>`;

  const rule = s => { const b = bossOf(s); return b ? [1, 'ボス：' + BOSSJ[b]] : [0, MODJ[modAt(G.seed, s)]] };
  const later = (f, s) => { const k = ++tok; setTimeout(() => { if (k === tok) f() }, s * 1000 * (self.testSpeed ?? 1)) };
  const now = () => performance.now(), guard = ms => { ui.lock = now() + ms * (self.testSpeed ?? 1) };
  const put = (el, h) => { if (el._h !== h) { el._h = h; el.innerHTML = h } };
  const move = (el, k, o) => calm ? null : el.animate(k, o);

  // ---- 演出
  function burst(el, n, colors) {
    if (calm) return; const a = el.getBoundingClientRect(), b = root.getBoundingClientRect(), fx = q('#fx');
    for (let i = 0; i < n; i++) {
      const s = document.createElement('i'), an = Math.random() * 6.28, r = 60 + Math.random() * 130; s.style.cssText = `left:${a.left - b.left + a.width / 2}px;top:${a.top - b.top + a.height / 2}px;background:${colors[i % colors.length]}`; fx.append(s);
      s.animate([{ transform: 'translate(0,0) scale(1.2)', opacity: 1 }, { transform: `translate(${Math.cos(an) * r}px,${Math.sin(an) * r + 50}px) rotate(${an * 200}deg) scale(.4)`, opacity: 0 }], { duration: 650 + Math.random() * 350, easing: 'cubic-bezier(.15,.7,.4,1)' }).onfinish = () => s.remove();
    } }
  function count(to) {
    const el = q('.sc b'), from = shown, t0 = now(); shown = to; const id = count.id = (count.id || 0) + 1;
    if (calm || from === to || self.testSpeed !== undefined) { el.textContent = fmt(to); return }
    const f = t => { if (id !== count.id) return; const x = Math.min(1, Math.max(0, (t - t0) / 420)); el.textContent = fmt(Math.round(from + (to - from) * (1 - (1 - x) ** 3))); if (x < 1) requestAnimationFrame(f) }; requestAnimationFrame(f);
    move(el, [{ transform: 'scale(1)' }, { transform: `scale(${to > from ? 1.22 : .85})` }, { transform: 'scale(1)' }], 380) }

  // ---- 描画（要素は作り直さず、変わったところだけ書き換える）
  const say = (t, m) => { ui.say = t; if (m) ui.m = m };
  const tagOf = (c, af, v) => ui.peek ? (c.boom ? ['はずれ', 'ng'] : ['当たり', '']) : c.fog ? null : v < stretch(G) && af >= stretch(G) ? ['ボーナス', 'bo'] : v < target(G) && af >= target(G) ? ['クリア', ''] : null;
  function cards() {
    G.pair.forEach((c, i) => { const af = G.value + deltaOf(G, c), el = q('#c' + i); put(el.querySelector('.fr'), front({ ...c, to: af, tag: tagOf(c, af, G.value) })); el.setAttribute('aria-label', c.fog ? '伏せカード' : `${c.op}${c.n}、当たると${af}点、はずれ${pc(c.p)}パーセント`) }) }
  function draw() {
    const t = target(G), st = stretch(G), r = rule(G.stage), ok = canClear(G) && !ui.busy, cap = G.bl.hot ? 3 : 2, max = Math.round((cap - 1) / (modOf(G) === 'heat' ? .5 : .25)), novice = ui.first && G.stage === 1;
    root.dataset.pos = `${G.stage}-${G.idx}`; root.dataset.busy = +ui.busy;
    put(q('.steps'), [1, 2, 3, 4, 5, 6].map(s => `<i class="${s < G.stage ? 'done' : s === G.stage ? 'now' : ''} ${bossOf(s) ? 'boss' : ''}">${s < G.stage ? '✓' : s}</i>`).join('')); q('.steps').setAttribute('aria-label', `ステージ${G.stage} / 6`);
    put(q('.coin'), '$' + G.coins); put(q('#snd'), ic('<path d="M4 9v6h4l5 4V5L8 9z"/>' + (Sound.on ? '<path d="M16.500 9a4 4 0 0 1 0 6M19 6.500a8 8 0 0 1 0 11"/>' : '<path d="M17 9.500l5 5M22 9.500l-5 5"/>'))); q('#snd').setAttribute('aria-label', Sound.on ? '音を消す' : '音を出す');
    const R = q('.rule'); R.classList.toggle('boss', !!r[0]); put(R, r[1]);
    const V = q('.vs'); V.hidden = !ui.rival; if (ui.rival) { const f = ui.rival.vals[G.stage - 1]; put(V, `<span>友だちに挑戦中</span><b>${f === undefined ? 'この先は未踏' : `友だちは ${fmt(f)}点`}</b>`) }
    put(q('.face'), face(ui.m)); put(q('.sc span'), ' / ' + fmt(t)); put(q('.say'), ui.say);
    put(q('.hands'), `あと${G.picks}手<span class="dots">${Array.from({ length: Math.max(G.sp, G.picks) }, (_, i) => `<i class="${i < G.picks ? 'on' : ''}"></i>`).join('')}</span>`);
    q('.run').style.visibility = novice && !G.streak ? 'hidden' : ''; put(q('.run'), `連続<span class="dots ${max > 4 ? 'long' : ''}">${Array.from({ length: max }, (_, i) => `<i class="${i < G.streak ? 'hot' : ''}"></i>`).join('')}</span>　×${smult(G)}`);
    q('#heat').style.opacity = Math.min(1, G.streak / 4) * .9;
    const bl = Object.keys(G.bl); q('.bl').hidden = !bl.length; put(q('.bl'), bl.map(k => BLJ[k][0] + (G.bl[k] > 1 ? ' ×' + G.bl[k] : '')).join('　'));
    q('.items').hidden = novice;
    for (const k in ITEM) { const b = q('#i-' + k), n = k === 'shield' ? G.shield : G.inv[k], on = (k === 'peek' && ui.peek) || (k === 'dbl' && G.dbl); b.hidden = !(n > 0 || on); b.classList.toggle('on', on); put(b.lastElementChild, `${ITEM[k][0]}<br>${on ? '使用中' : n + '個'}`) }
    const go = q('#go'); go.classList.toggle('rdy', ok); go.disabled = !ok; q('#go .f').style.width = Math.min(100, 100 * G.value / t) + '%';
    put(q('#go .gt'), ok ? `クリアして $${reward(G)} もらう<small>${G.value < st ? `まだ攻める？ あと${fmt(st - G.value)}点で +$3` : 'ボーナス達成！'}</small>` : G.value >= t ? '目標達成！' : `クリアまで あと${fmt(t - G.value)}点`);
    for (const i of [0, 1]) { const c = q('#c' + i); c.classList.toggle('arm', ui.pick === i && !ui.ev); c.classList.toggle('dim', ui.pick >= 0 && ui.pick !== i) } }

  // ---- 1手
  function pick(i) {
    const c = G.pair[i], v0 = G.value, t = target(G); ui.busy = true; ui.pick = i; say(c.p >= .4 || c.fog ? '攻めた…！' : 'いくよ…', 'nerv'); draw();
    if (T.tick && self.testSpeed === undefined) for (let s = 0; s <= c.d; s++) setTimeout(() => ui.pick === i && Sound.play('tick', s), s * T.tick * 1000);
    later(() => {
      if (!ui.peek) G.gut.push({ p: c.p, boom: c.boom, bold: c.fog || G.pair[1 - i].fog ? null : c.d > G.pair[1 - i].d });
      const s0 = G.streak, stage = G.stage, ev = pickCard(G, i), el = q('#c' + i), k = ev.kind, bk = el.querySelector('.bk'); ui.ev = ev;
      if (k === 'safe') G.log.push({ stage, p: c.p, op: c.op, n: c.n, d: c.d, delta: ev.delta, to: G.value, hit: v0 < t && G.value >= t });
      bk.className = 'bk ' + (k === 'safe' ? 'ok' : k === 'boom' ? 'ng' : 'sv');
      put(bk, k === 'safe' ? `<span class="n">+${fmt(ev.delta)}</span>${c.p >= .5 ? '<span class="to">神回避！</span>' : ''}` : k === 'boom' ? `${face('miss')}<span class="to">はずれ${ev.lost ? `　−${fmt(ev.lost)}` : ''}</span>` : `${face('cool')}<span class="to">${k === 'shield' ? 'お守りが防いだ' : '帳消し！'}</span>`);
      el.classList.add('open'); ui.seen ??= {};
      if (k === 'safe') { Sound.play('safe', G.streak); if (v0 < t && G.value >= t) Sound.play('goal'); setTimeout(() => burst(el, c.p >= .5 ? 34 : c.p >= .4 ? 20 : 10, ['#ffb21e', '#fffcf2', '#16d6a3']), calm ? 0 : 130);
        say(v0 < t && G.value >= t ? '目標に届いた！' : ui.first && !ui.seen.ok ? '当たり！ 下の帯がいっぱいでクリア' : G.streak > 1 ? `${G.streak}連続！ 次の得点 ×${smult(G)}` : '当たり！', 'happy'); ui.seen.ok = 1 }
      else if (k === 'boom') { Sound.play('miss'); move(q('#stagebox'), [{ transform: 'none' }, { transform: 'translateX(-9px)' }, { transform: 'translateX(8px)' }, { transform: 'translateX(-4px)' }, { transform: 'none' }], 340);
        say(ui.first && !ui.seen.ng ? '減ったのは1手だけ。まだいける' : s0 > 1 ? `連続 ${s0} → ${G.streak}` : '手数が1つ減りました', 'miss'); ui.seen.ng = 1 }
      else { Sound.play('shield'); say('手数も連続も、そのまま', 'cool') }
      count(G.value); guard(250); draw(); later(deal, T.deal);
    }, (c.d + 1) * T.tick + T.reveal + (c.p >= .5 ? T.hold : c.p >= .4 ? T.hold / 2 : 0)) }
  function lay(anim) { // 次の2枚を配る
    G.pair = genPair(G);
    for (const i of [0, 1]) { const el = q('#c' + i); el.classList.add('nt'); el.classList.remove('open'); el.offsetWidth; el.classList.remove('nt'); if (anim) move(el, [{ transform: 'translateY(46px) scale(.92)', opacity: 0 }, { transform: 'none', opacity: 1 }], { duration: 230, delay: i * 45, fill: 'backwards', easing: 'cubic-bezier(.2,1.2,.4,1)' }) }
    cards() }
  function deal() {
    tok++; ui.pick = -1; ui.ev = null; ui.peek = false; ui.busy = false;
    if (G.picks <= 0) { if (canClear(G)) return bank(); G.vals.push(G.value); failStage(G); Sound.play('fail'); return open('end') }
    lay(true); guard(200); const left = target(G) - G.value;
    say(left <= 0 ? 'ここで終える？ まだ攻める？' : G.picks === 1 ? `最後の1手。あと${fmt(left)}点！` : G.picks === 2 ? `あと2手で ${fmt(left)}点` : ui.say, left <= 0 ? 'cool' : G.picks <= 2 ? 'nerv' : 'idle'); draw() }
  function bank() {
    G.vals.push(G.value); ui.rw = clearStage(G); ui.busy = false; Sound.play('clear'); burst(q('#go'), 44, ['#ffb21e', '#fffcf2', '#16d6a3', '#ff8a75']);
    if (G.phase === 'win') open('end'); else { G.offer = shopOffer(G); open('shop') } }

  // ---- 結果
  function gut() { const a = G.gut; if (a.length < 5) return null; let d = [1]; for (const x of a) { const n = Array(d.length + 1).fill(0); d.forEach((v, k) => { n[k] += v * (1 - x.p); n[k + 1] += v * x.p }); d = n }
    const b = a.filter(x => x.boom).length, s = Math.min(99, Math.max(1, Math.round(100 * (d.slice(b + 1).reduce((s, v) => s + v, 0) + d[b] / 2)))), k = a.filter(x => x.bold !== null), sh = k.length ? k.filter(x => x.bold).length / k.length : .5;
    return { s, type: TYPE[sh >= .62 ? 2 : sh <= .38 ? 0 : 1][s >= 67 ? 2 : s >= 34 ? 1 : 0] } }
  // 勝負の1手: 当たった手のうち、いちばん危なくて効いた1手
  const best = () => G.log.map(x => ({ ...x, w: x.p * 100 + (x.hit ? 25 : 0) + Math.min(20, 20 * x.delta / targetOf(G, x.stage)) })).sort((a, b) => b.w - a.w)[0];
  const total = v => v.reduce((a, b) => a + b, 0), cleared = m => m.filter(Boolean).length;
  const play1 = b => b ? `<div class="one"><span class="card mini"><span class="fr">${front({ ...b, tag: null })}</span></span><p><b>はずれ${pc(b.p)}%を選んで<br><em>+${fmt(b.delta)}</em></b><br>ステージ${b.stage}${b.hit ? '。この1手でクリア' : ''}</p></div>` : '<p>今回は当たりなし。それも記録です。</p>';
  const marks = m => `<div class="marks">${[0, 1, 2, 3, 4, 5].map(i => `<i class="${m[i] === undefined ? '' : 'm' + m[i]}">${m[i] === undefined ? i + 1 : m[i] === 2 ? '★' : m[i] ? '✓' : '×'}</i>`).join('')}</div>`;
  function sheet() {
    if (ui.sheet === 'shop') {
      const r = rule(G.stage + 1), full = Object.keys(G.bl).length, f = ui.rival?.vals[G.stage - 1];
      const btn = (k, c) => { const no = !G.bl[k] && full >= 5; return `<button id="b-${k}" data-a="bless" data-k="${k}" ${no || G.coins < c ? 'disabled' : ''}>${no ? '満杯' : G.coins < c ? 'あと$' + (c - G.coins) : '$' + c}</button>` };
      return `<div class="top"><h3>クリア！ +$${ui.rw}</h3><span class="coin">$${G.coins}</span></div>${f !== undefined ? `<p class="cmp"><b>あなた ${fmt(G.value)}</b>　友だち ${fmt(f)}</p>` : ''}
<div class="nx ${r[0] ? 'boss' : ''}"><b>次は目標 ${fmt(targetOf(G, G.stage + 1))}</b><br>${r[1]}</div>
<p><b>祝福</b>　ずっと効く（${full} / 5）</p>${G.offer.map(k => k ? `<div class="buy"><span><b>${BLJ[k][0]}${G.bl[k] ? `（${G.bl[k]}個所持）` : ''}</b>${BLJ[k][1]}</span>${btn(k, price(G, BL[k][2]))}</div>` : '<div class="buy"><span>購入ずみ</span></div>').join('')}
<p><b>道具</b>　1回使える</p><div class="its">${Object.keys(ITEM).map(k => { const c = price(G, ITEM[k][2]), n = k === 'shield' ? G.shield : G.inv[k]; return `<button id="s-${k}" data-a="buyitem" data-k="${k}" ${G.coins < c ? 'disabled' : ''}>${ITEM[k][0]} $${c}${n ? `<small>　所持${n}</small>` : ''}</button>` }).join('')}</div>
<div class="rowb"><button class="sec" id="re" data-a="reroll" ${G.coins < 1 ? 'disabled' : ''}>入れ替え $1</button><button class="pri" id="nx" data-a="next">ステージ${G.stage + 1}へ</button></div>` }
    if (ui.sheet === 'invite') { const R = ui.rival;
      return `<div class="hero">${face('cool')}<p>友だちから挑戦が届きました</p><h3>この1手、まねできる？</h3></div>${play1(R.best)}<div class="cmp" style="text-align:center"><b>${cleared(R.marks)}ステージクリア　合計 ${fmt(total(R.vals))}点</b></div><p style="text-align:center">同じ日の、同じ条件で勝負します。<br>ダウンロードはいりません。</p><button class="pri" id="acc" data-a="accept" style="margin-top:auto">受けて立つ</button>` }
    const win = G.phase === 'win', g = gut(), R = ui.rival, me = [cleared(G.marks), total(G.vals)], fr = R && [cleared(R.marks), total(R.vals)], d = R && (me[0] - fr[0] || me[1] - fr[1]);
    return `<div class="hero"><h3>${R ? d > 0 ? '友だちに勝った！' : d < 0 ? '友だちの勝ち。もう一度？' : '引き分け！' : win ? '6ステージ全クリア！' : `ステージ${G.stage}まで到達`}</h3></div>
${R ? `<div class="cmp duel"><span><b>${fmt(me[1])}</b>あなた・${me[0]}クリア</span><span><b>${fmt(fr[1])}</b>友だち・${fr[0]}クリア</span></div>` : ''}<p style="text-align:center"><b>勝負の1手</b></p>${play1(best())}
${g ? `<div class="gut"><span>直感力<b>${g.s}</b></span><span>${g.type}<br><small>50が平均</small></span></div>` : ''}${marks(G.marks)}
${R ? `<p style="text-align:center">アプリなら、連続記録と順位が残ります。</p><button class="pri" id="again" data-a="again" style="margin-top:auto">別の勝負で練習する</button>` : `<button class="pri" id="send" data-a="send" style="margin-top:auto">友だちに挑戦を送る</button><button class="sec" id="again" data-a="again">もう一度</button>`}` }
  function open(k) { ui.sheet = k; const s = q('#sheet'); s.hidden = false; s.scrollTop = 0; s._h = ''; put(s, sheet()); draw(); move(s, [{ transform: 'translateY(100%)' }, { transform: 'none' }], { duration: 340, easing: 'cubic-bezier(.2,.9,.25,1)' }) }
  function refresh() { const s = q('#sheet'), y = s.scrollTop, id = document.activeElement?.id; put(s, sheet()); s.scrollTop = y; if (id) s.querySelector('#' + id)?.focus({ preventScroll: true }); draw() }
  function close() { ui.sheet = ''; const s = q('#sheet'); s.hidden = true; s._h = ''; s.innerHTML = '' }

  // ---- 開始
  const today = (() => { const d = new Date(); return d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate() })();
  function start(o = {}) {
    tok++; G = newG(o.seed ?? today, 0); if (o.daily) G.tm = DAILY_TM; G.gut = []; G.log = []; G.vals = []; ui = { say: o.first ? '好きなほうを、押してみて' : 'どちらか1枚、選ぼう', m: 'idle', pick: -1, ev: null, busy: false, sheet: '', first: o.first, daily: o.daily, rival: o.rival, lock: 0, seen: {} };
    if (o.at) { G.stage = o.at - 1; Object.assign(G, o.set); nextStage(G); G.value = o.value; G.picks = o.picks; G.idx = G.sp - o.picks; if (o.say) ui.say = o.say; G.vals = G.marks.map((_, i) => targetOf(G, i + 1)) }
    close(); lay(true); count.id = (count.id || 0) + 1; shown = G.value; q('.sc b').textContent = fmt(G.value); draw() }
  const invite = () => { const rival = { seed: G.seed, daily: ui.daily, vals: G.vals, marks: G.marks, best: best() }; start({ seed: rival.seed, daily: rival.daily, rival }); open('invite') };
  root.addEventListener('click', e => {
    const b = e.target.closest('[data-a]'), a = b?.dataset.a, k = b?.dataset.k;
    if (a === 'snd') { Sound.toggle(); return draw() }
    if (now() < ui.lock) return;
    if (ui.ev && !ui.sheet) return deal();          // 結果はタップで飛ばせる
    if (!b || b.disabled || (ui.busy && !ui.sheet)) return;
    if (a === 'pick') pick(+b.dataset.i);
    else if (a === 'bank') bank();
    else if (a === 'item') {
      if (k === 'shield') say('はずれを1回、自動で防ぎます');
      else if (k === 'peek' && !ui.peek) { G.inv.peek--; ui.peek = true; say('結果が見えました') }
      else if (k === 'dbl' && !G.dbl) { G.inv.dbl--; G.dbl = true; say('次の得点が2倍') }
      else if (k === 'roll') { G.inv.roll--; G.rr++; ui.peek = false; say('カードを引き直しました'); lay(true) }
      if (k !== 'shield') Sound.play('item'); cards(); draw() }
    else if (a === 'bless') { if (buyBless(G, k)) { G.offer[G.offer.indexOf(k)] = null; Sound.play('coin'); refresh() } }
    else if (a === 'buyitem') { if (buyItem(G, k)) { Sound.play('coin'); refresh() } }
    else if (a === 'reroll') { if (G.coins > 0) { G.coins--; G.srr++; G.offer = shopOffer(G); Sound.play('item'); refresh() } }
    else if (a === 'next') { nextStage(G); close(); ui.peek = false; shown = 0; q('.sc b').textContent = 0; say(bossOf(G.stage) ? 'ボス戦！' : ui.first && G.stage === 2 ? '道具が使えるようになった' : `目標は ${fmt(target(G))}点`, 'idle'); guard(200); lay(true); draw() }
    else if (a === 'send') invite();
    else if (a === 'accept') { close(); guard(200); draw() }
    else if (a === 'again') { root.dispatchEvent(new CustomEvent('again')); start(ui.daily && !ui.rival ? { daily: true } : { seed: Math.floor(Math.random() * 2 ** 31) }) }
  });
  const demo = () => { start({ daily: true, at: 6, value: 330, picks: 2, set: { coins: 7, bl: { add: 2, hot: 1 }, marks: [1, 2, 1, 1, 2], total: 0 } }); G.gut = [.1, .25, .42, .6, .25, .42, .1, .6, .42, .25, .42, .25].map((p, i) => ({ p, boom: i === 3 || i === 8, bold: i % 3 > 0 }));
    G.log = [{ stage: 5, p: .6, op: '×', n: 3, d: 4, delta: 154, to: 198, hit: true }] };
  return { start, invite, bank, demo, get state() { return G } };
};
