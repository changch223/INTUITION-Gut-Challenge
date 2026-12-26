// The friend page. Rules come from core.js (the same as the app); this file is screen and motion only.
// T(key, ...args) is the text table built by build.py: names and rules from the app's own catalog.
const Look = (() => {
  const D = '#10133a', L = (d, w = 5) => `<path d="${d}" fill="none" stroke="${D}" stroke-width="${w}" stroke-linecap="round"/>`;
  const plus = (n, w, y = 46) => [33, 67].map(x => L(`M${x - n} ${y}H${x + n}M${x} ${y - n}V${y + n}`, w)).join('');
  const FACE = {
    idle: plus(8, 5) + L('M41 70Q50 78 59 70'), nerv: plus(6, 5) + L('M37 73q4-6 8 0t8 0 8 0', 4),
    happy: plus(11, 7, 44) + `<path d="M34 66H66Q50 94 34 66" fill="${D}"/>`,
    miss: plus(6, 5, 50) + L('M23 38L36 33M77 38L64 33', 4) + L('M41 77Q50 68 59 77'),
    cool: plus(11, 7, 44) + L('M36 70Q52 84 65 66') };
  const face = m => `<svg viewBox="0 0 100 100" aria-hidden="true"><rect x="10" y="15" width="80" height="80" rx="24" fill="#c97f00"/><rect x="10" y="9" width="80" height="80" rx="24" fill="#ffb21e" stroke="#fffcf2" stroke-width="4"/>${FACE[m]}</svg>`;
  const TINT = ['#8fe0c4', '#ffd66b', '#ffb07c', '#ff9187'], pc = p => Math.round(p * 100), fmt = n => n.toLocaleString(LANG);
  // A card's face. o = {op,n,p,d,to,tag,fog}
  const front = o => `<span class="lv" style="height:${o.fog ? 0 : pc(o.p)}%;background:${TINT[o.d - 1]}"></span><span class="t">${o.tag ? `<b class="${o.tag[1]}">${o.tag[0]}</b>` : ''}</span><span class="n">${o.fog ? '?' : o.op + o.n}</span><span class="to">${o.fog ? T('翻開才知道') : T('中了變 %@', fmt(o.to))}</span><span class="d">${o.fog ? T('落空 ?') : T('落空 %lld%%', pc(o.p))}</span>`;
  return { face, front, fmt, pc };
})();

const Sound = (() => {
  // The same tones as the app's SynthSounds.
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
  const TM = calm ? { tick: 0, reveal: .04, hold: 0, deal: .26 } : { tick: .115, reveal: .14, hold: .34, deal: .8 }; // the app's seconds
  const ic = d => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
  const ITEM = { shield: [T('保命符'), ic('<path d="M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6z"/>'), 4], peek: [T('透視'), ic('<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>'), 3], roll: [T('重抽'), ic('<path d="M20 11a8 8 0 1 0-2 6M20 4v7h-7"/>'), 2], dbl: [T('雙倍'), ic('<path d="M3 8l7 8M10 8l-7 8M14 10a3 3 0 1 1 5 2l-5 4h6"/>'), 3] };
  const BLJ = NAMES.bless, MODJ = NAMES.mod, BOSSJ = NAMES.boss, TYPE = NAMES.type;
  let G, ui, tok = 0, shown = 0;

  root.innerHTML = `<div id="heat"></div><div id="stagebox">
<div class="top"><div class="steps" role="img"></div><span class="coin"></span><button id="snd" class="ib" data-a="snd"></button></div>
<div class="vs" hidden></div><div class="rule"></div>
<div class="head"><div class="face"></div><div><div class="sc"><b></b><span></span></div><div class="say" aria-live="polite"></div></div></div>
<div class="meta"><span class="hands"></span><span class="run"></span></div>
<div class="pair">${[0, 1].map(i => `<button class="card" id="c${i}" data-a="pick" data-i="${i}"><span class="flip"><span class="fr"></span><span class="bk"></span></span></button>`).join('')}</div>
<div class="bl"></div><div class="items">${Object.keys(ITEM).map(k => `<button id="i-${k}" data-a="item" data-k="${k}">${ITEM[k][1]}<span></span></button>`).join('')}</div>
<button id="go" data-a="bank"><span class="f"></span><span class="gt"></span></button></div><div id="fx" aria-hidden="true"></div><div id="sheet" hidden></div>`;

  const rule = s => { const b = bossOf(s); return b ? [1, T('魔王：%@', BOSSJ[b])] : [0, MODJ[modAt(G.seed, s)]] };
  const later = (f, s) => { const k = ++tok; setTimeout(() => { if (k === tok) f() }, s * 1000 * (self.testSpeed ?? 1)) };
  const now = () => performance.now(), guard = ms => { ui.lock = now() + ms * (self.testSpeed ?? 1) };
  const put = (el, h) => { if (el._h !== h) { el._h = h; el.innerHTML = h } };
  const move = (el, k, o) => calm ? null : el.animate(k, o);

  // ---- effects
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

  // ---- drawing: elements stay, only what changed is written
  const say = (t, m) => { ui.say = t; if (m) ui.m = m };
  const tagOf = (c, af, v) => ui.peek ? (c.boom ? [T('會落空'), 'ng'] : [T('安全'), '']) : c.fog ? null : v < stretch(G) && af >= stretch(G) ? [T('超標'), 'bo'] : v < target(G) && af >= target(G) ? [T('過關'), ''] : null;
  function cards() {
    G.pair.forEach((c, i) => { const af = G.value + deltaOf(G, c), el = q('#c' + i); put(el.querySelector('.fr'), front({ ...c, to: af, tag: tagOf(c, af, G.value) })); el.setAttribute('aria-label', c.fog ? T('翻開才知道') : [c.op + c.n, T('中了變 %@', fmt(af)), T('落空 %lld%%', pc(c.p))].join(', ')) }) }
  function draw() {
    const t = target(G), st = stretch(G), r = rule(G.stage), ok = canClear(G) && !ui.busy, cap = G.bl.hot ? 3 : 2, max = Math.round((cap - 1) / (modOf(G) === 'heat' ? .5 : .25)), novice = ui.first && G.stage === 1;
    root.dataset.pos = `${G.stage}-${G.idx}`; root.dataset.busy = +ui.busy;
    put(q('.steps'), [1, 2, 3, 4, 5, 6].map(s => `<i class="${s < G.stage ? 'done' : s === G.stage ? 'now' : ''} ${bossOf(s) ? 'boss' : ''}">${s < G.stage ? '✓' : s}</i>`).join('')); q('.steps').setAttribute('aria-label', T('第 %lld 關', G.stage) + ' / 6');
    put(q('.coin'), '$' + G.coins); put(q('#snd'), ic('<path d="M4 9v6h4l5 4V5L8 9z"/>' + (Sound.on ? '<path d="M16.500 9a4 4 0 0 1 0 6M19 6.500a8 8 0 0 1 0 11"/>' : '<path d="M17 9.500l5 5M22 9.500l-5 5"/>'))); q('#snd').setAttribute('aria-label', T(Sound.on ? '關閉音效' : '開啟音效'));
    const R = q('.rule'); R.classList.toggle('boss', !!r[0]); put(R, r[1]);
    const V = q('.vs'); V.hidden = !ui.rival; if (ui.rival) { const f = ui.rival.vals[G.stage - 1]; put(V, `<span>${T('friendStage')}</span><b>${f === undefined ? T('friendNone') : fmt(f)}</b>`) }
    put(q('.face'), face(ui.m)); put(q('.sc span'), ' / ' + fmt(t)); put(q('.say'), ui.say);
    put(q('.hands'), `${T('剩 %lld 手', G.picks)}<span class="dots">${Array.from({ length: Math.max(G.sp, G.picks) }, (_, i) => `<i class="${i < G.picks ? 'on' : ''}"></i>`).join('')}</span>`);
    q('.run').style.visibility = novice && !G.streak ? 'hidden' : ''; put(q('.run'), `${T('連中')}<span class="dots ${max > 4 ? 'long' : ''}">${Array.from({ length: max }, (_, i) => `<i class="${i < G.streak ? 'hot' : ''}"></i>`).join('')}</span><b>×${smult(G)}</b>`);
    q('#heat').style.opacity = Math.min(1, G.streak / 4) * .9;
    const bl = Object.keys(G.bl); q('.bl').hidden = !bl.length; put(q('.bl'), bl.map(k => BLJ[k][0] + (G.bl[k] > 1 ? ' ×' + G.bl[k] : '')).join('　'));
    q('.items').hidden = novice;
    for (const k in ITEM) { const b = q('#i-' + k), n = k === 'shield' ? G.shield : G.inv[k], on = (k === 'peek' && ui.peek) || (k === 'dbl' && G.dbl); b.hidden = !(n > 0 || on); b.classList.toggle('on', on); put(b.lastElementChild, `${ITEM[k][0]}<br>${on ? '✓' : '×' + n}`) }
    const go = q('#go'); go.classList.toggle('rdy', ok); go.disabled = !ok; q('#go .f').style.width = Math.min(100, 100 * G.value / t) + '%';
    put(q('#go .gt'), ok ? `${T('過關，拿 $%lld', reward(G))}<small>${G.value < st ? T('還要拚嗎？再 %@ 分多 $3', fmt(st - G.value)) : T('超標達成！')}</small>` : G.value >= t ? T('要收手，還是再拚一手？') : T('離過關還差 %@ 分', fmt(t - G.value)));
    for (const i of [0, 1]) { const c = q('#c' + i); c.classList.toggle('arm', ui.pick === i && !ui.ev); c.classList.toggle('dim', ui.pick >= 0 && ui.pick !== i) } }

  // ---- one pick
  function pick(i) {
    const c = G.pair[i], v0 = G.value, t = target(G); ui.busy = true; ui.pick = i; say(T(c.p >= .4 || c.fog ? '拚了……！' : '翻開吧……'), 'nerv'); draw();
    if (TM.tick && self.testSpeed === undefined) for (let s = 0; s <= c.d; s++) setTimeout(() => ui.pick === i && Sound.play('tick', s), s * TM.tick * 1000);
    later(() => {
      const peeked = ui.peek; if (!peeked) G.gut.push({ p: c.p, boom: c.boom, bold: c.fog || G.pair[1 - i].fog ? null : c.d > G.pair[1 - i].d });
      const s0 = G.streak, stage = G.stage, ev = pickCard(G, i), el = q('#c' + i), k = ev.kind, bk = el.querySelector('.bk'); ui.ev = ev; ui.peek = false; keep();
      if (k === 'safe' && !peeked) G.log.push({ stage, p: c.p, op: c.op, n: c.n, d: c.d, delta: ev.delta, to: G.value, hit: v0 < t && G.value >= t });
      bk.className = 'bk ' + (k === 'safe' ? 'ok' : k === 'boom' ? 'ng' : 'sv');
      put(bk, k === 'safe' ? `<span class="n">+${fmt(ev.delta)}</span>${c.p >= .5 ? `<span class="to">${T('神迴避！')}</span>` : ''}` : k === 'boom' ? `${face('miss')}<span class="to">${ev.lost ? T('落空 −%@', fmt(ev.lost)) : T('落空')}</span>` : `${face('cool')}<span class="to">${T(k === 'shield' ? '保命符擋下' : '勾銷成功')}</span>`);
      el.classList.add('open'); ui.seen ??= {};
      if (k === 'safe') { Sound.play('safe', G.streak); if (v0 < t && G.value >= t) Sound.play('goal'); setTimeout(() => burst(el, c.p >= .5 ? 34 : c.p >= .4 ? 20 : 10, ['#ffb21e', '#fffcf2', '#16d6a3']), calm ? 0 : 130);
        say(v0 < t && G.value >= t ? T('要收手，還是再拚一手？') : !ui.seen.ok ? T('中了！下面的條滿了就過關') : G.streak > 1 ? T('連中 %lld！下次得分 ×%@', G.streak, smult(G)) : T('中了！'), 'happy'); ui.seen.ok = 1 }
      else if (k === 'boom') { Sound.play('miss'); move(q('#stagebox'), [{ transform: 'none' }, { transform: 'translateX(-9px)' }, { transform: 'translateX(8px)' }, { transform: 'translateX(-4px)' }, { transform: 'none' }], 340);
        say(!ui.seen.ng ? T('只少了 1 手，還能繼續') : s0 > 1 ? `${T('連中')} ${s0} → ${G.streak}` : T('扣 1 手'), 'miss'); ui.seen.ng = 1 }
      else { Sound.play('shield'); say(T('不扣手數'), 'cool') }
      count(G.value); guard(250); draw(); later(deal, TM.deal);
    }, (c.d + 1) * TM.tick + TM.reveal + (c.p >= .5 ? TM.hold : c.p >= .4 ? TM.hold / 2 : 0)) }
  function lay(anim) { // deals the next two
    G.pair = genPair(G);
    for (const i of [0, 1]) { const el = q('#c' + i); el.classList.add('nt'); el.classList.remove('open'); el.offsetWidth; el.classList.remove('nt'); if (anim) move(el, [{ transform: 'translateY(46px) scale(.92)', opacity: 0 }, { transform: 'none', opacity: 1 }], { duration: 230, delay: i * 45, fill: 'backwards', easing: 'cubic-bezier(.2,1.2,.4,1)' }) }
    cards() }
  function deal() {
    tok++; ui.pick = -1; ui.ev = null; ui.peek = false; ui.busy = false;
    if (G.picks <= 0) { if (canClear(G)) return bank(); G.vals.push(G.value); failStage(G); Sound.play('fail'); return end() }
    lay(true); guard(200); const left = target(G) - G.value;
    say(left <= 0 ? T('要收手，還是再拚一手？') : G.picks === 1 ? T('最後 1 手，還差 %@ 分', fmt(left)) : G.picks === 2 ? T('剩 2 手，還差 %@ 分', fmt(left)) : ui.say, left <= 0 ? 'cool' : G.picks <= 2 ? 'nerv' : 'idle'); draw() }
  function bank() {
    if (ui.sheet || G.phase !== 'play' || !canClear(G)) return;
    G.vals.push(G.value); ui.rw = G.rw = clearStage(G); ui.busy = false; Sound.play('clear'); burst(q('#go'), 44, ['#ffb21e', '#fffcf2', '#16d6a3', '#ff8a75']);
    if (G.phase === 'win') end(); else { G.offer = shopOffer(G); open('shop') } keep() }

  // ---- the result: the first one per deck is kept, so opening the link again shows it instead of a second try
  const slot = o => `duel1-${o.daily ? 'd' : 'f'}-${o.seed}-${o.lv}`;
  const saved = o => { try { return Link.parse(localStorage.getItem(slot(o))) } catch { return null } };
  // The run being played is kept as well: a reload goes on where it was, it is no second first try.
  function keep() { if (!ui.practice && !ui.done) try { localStorage.setItem(slot({ daily: ui.daily, seed: G.seed, lv: G.lv }) + '-run', JSON.stringify({ G, peek: ui.peek })) } catch { } }
  function resume() {
    let s; try { s = JSON.parse(localStorage.getItem(slot({ daily: ui.daily, seed: G.seed, lv: G.lv }) + '-run')) } catch { }
    if (!s?.G || s.G.seed !== G.seed || s.G.lv !== G.lv || !['play', 'shop'].includes(s.G.phase)) return false;
    Object.assign(G, s.G); shown = G.value; q('.sc b').textContent = fmt(G.value); ui.seen = { ok: 1, ng: 1 };
    if (G.phase === 'shop') { ui.rw = s.G.rw; lay(false); draw(); open('shop') } else if (G.picks <= 0) deal(); else { ui.peek = !!s.peek; lay(true); say(T('目標 %@ 分，選一張吧', fmt(target(G))), 'idle'); draw() }
    return true }
  function end() { ui.done = mine(); if (!ui.practice) try { localStorage.setItem(slot(ui.done), Link.code(ui.done)); localStorage.removeItem(slot(ui.done) + '-run') } catch { } open('end') }
  function gut() { const a = G.gut; if (a.length < 5) return null; let d = [1]; for (const x of a) { const n = Array(d.length + 1).fill(0); d.forEach((v, k) => { n[k] += v * (1 - x.p); n[k + 1] += v * x.p }); d = n }
    const b = a.filter(x => x.boom).length, s = Math.min(99, Math.max(1, Math.round(100 * (d.slice(b + 1).reduce((s, v) => s + v, 0) + d[b] / 2)))), k = a.filter(x => x.bold !== null), sh = k.length ? k.filter(x => x.bold).length / k.length : .5;
    return { s, type: [sh >= .62 ? 2 : sh <= .38 ? 0 : 1, s >= 67 ? 2 : s >= 34 ? 1 : 0] } }
  // The pick of the run. The weights are DuelLog's in the app.
  const best = () => { let top = null, w = -1; for (const x of G.log) { const v = x.p * 100 + (x.hit ? 25 : 0) + Math.min(20, 20 * x.delta / targetOf(G, x.stage)); if (v > w) { w = v; top = x } } return top };
  const mine = () => ({ daily: ui.daily, seed: G.seed, lv: G.lv, vals: G.vals, marks: G.marks, best: best(), gut: gut() });
  const total = v => v.reduce((a, b) => a + b, 0), cleared = m => m.filter(Boolean).length;
  const play1 = b => b ? `<div class="one"><span class="card mini"><span class="fr">${front({ ...b, tag: null })}</span></span><p><b>${T('落空率 %lld%%，還是選了', pc(b.p))}<br><em>+${fmt(b.delta)}</em></b><br>${T(b.hit ? '第 %lld 關，靠這一手過關' : '第 %lld 關', b.stage)}</p></div>` : '';
  const marks = m => `<div class="marks">${[0, 1, 2, 3, 4, 5].map(i => `<i class="${m[i] === undefined ? '' : 'm' + m[i]}">${m[i] === undefined ? i + 1 : m[i] === 2 ? '★' : m[i] ? '✓' : '×'}</i>`).join('')}</div>`;
  // The App Store's campaign link: one of four fixed words says which way the player came.
  const from = (() => { const u = new URLSearchParams(location.search), s = u.get('s'); return s === 'share' || s === 'sns' ? s : u.has('c') ? 'friend' : 'page' })();
  const store = c => `<a class="${c} app" id="app" href="https://apps.apple.com/app/apple-store/id6744003417?pt=127727878&amp;ct=${from}&amp;mt=8">${T('getApp')}</a>`;
  function sheet() {
    if (ui.sheet === 'shop') {
      const r = rule(G.stage + 1), full = Object.keys(G.bl).length, f = ui.rival?.vals[G.stage - 1];
      const btn = (k, c) => { const no = !G.bl[k] && full >= 5; return `<button id="b-${k}" data-a="bless" data-k="${k}" ${no || G.coins < c ? 'disabled' : ''}>${no ? T('已滿') : G.coins < c ? T('還差 $%lld', c - G.coins) : '$' + c}</button>` };
      return `<div class="top"><h3>${T('過關')} +$${ui.rw}</h3><span class="coin">$${G.coins}</span></div>${f !== undefined ? `<p class="cmp"><b>${T('you')} ${fmt(G.value)}</b>　${T('friend')} ${fmt(f)}</p>` : ''}
<div class="nx ${r[0] ? 'boss' : ''}"><b>${T('下一關目標 ')}${fmt(targetOf(G, G.stage + 1))}</b><br>${r[1]}</div>
<p><b>${T('祝福（已有 %lld / %lld）', full, 5)}</b></p>${G.offer.map(k => k ? `<div class="buy"><span><b>${BLJ[k][0]}${G.bl[k] ? ` ×${G.bl[k]}` : ''}</b>${BLJ[k][1]}</span>${btn(k, price(G, BL[k][2]))}</div>` : `<div class="buy"><span>${T('已購買')}</span></div>`).join('')}
<p><b>${T('道具')}</b></p><div class="its">${Object.keys(ITEM).map(k => { const c = price(G, ITEM[k][2]), n = k === 'shield' ? G.shield : G.inv[k]; return `<button id="s-${k}" data-a="buyitem" data-k="${k}" ${G.coins < c ? 'disabled' : ''}>${ITEM[k][0]} $${c}${n ? `<small>　×${n}</small>` : ''}</button>` }).join('')}</div>
<div class="rowb"><button class="sec" id="re" data-a="reroll" ${G.coins < 1 ? 'disabled' : ''}>${T('換一批 $%lld', 1)}</button><button class="pri" id="nx" data-a="next">${T('前往第 %lld 關', G.stage + 1)}</button></div>` }
    const line = o => T('scoreLine', cleared(o.marks), fmt(total(o.vals)));
    if (ui.sheet === 'invite') { const R = ui.rival;
      return `<div class="hero">${face('cool')}<p>${T('invited')}</p><h3>${T(R.best ? '這一手，你敢跟嗎？' : 'yourTurn')}</h3></div>${play1(R.best)}<div class="cmp mid"><b>${line(R)}</b></div><p class="mid">${T('sameCards')}<br>${T('beat')}</p><button class="pri" id="acc" data-a="accept">${T('accept')}</button>` }
    // The end of a run, or a friend's answer (ui.sheet = 'answer': me = the sender, R = the friend who answered).
    const me = ui.sheet === 'answer' ? ui.sent : ui.done, R = ui.rival, g = me.gut, a = [cleared(me.marks), total(me.vals)], b = R && [cleared(R.marks), total(R.vals)], d = R && (a[0] - b[0] || a[1] - b[1]);
    const head = R ? T(d > 0 ? 'won' : d < 0 ? 'lost' : 'draw') : a[0] >= 6 ? T('六關全破') : T('止步第 %lld 關', a[0] + 1);
    return `<div class="hero"><h3>${head}</h3></div>${R ? `<div class="duel"><span><b>${fmt(a[1])}</b>${T('you')}<br>${T('clears', a[0])}</span><span><b>${fmt(b[1])}</b>${T('friend')}<br>${T('clears', b[0])}</span></div>` : ''}
${play1((ui.sheet === 'answer' ? R : me).best)}
${g ? `<div class="gut"><span>${T('直覺力')}<b>${g.s}</b></span><span>${TYPE[g.type[0]][g.type[1]]}<br><small>${T('50 是平均')}</small></span></div>` : ''}${marks(me.marks)}
<p class="mid foot" id="note" aria-live="polite">${ui.note || T('appNote')}</p>${ui.sheet === 'answer' ? `<button class="pri" id="rematch" data-a="rematch">${T('rematch')}</button>${store('sec')}` : `<button class="pri" id="send" data-a="send">${T(R ? 'reply' : '向朋友下戰帖')}</button>${store('sec')}`}${ui.sheet === 'answer' ? '' : `<button class="txt" id="again" data-a="again">${T('practice')}</button>`}` }
  // Everything under a sheet is out of reach, by touch, keyboard and screen reader; only the sound button stays.
  const cover = on => { for (const el of q('#stagebox').children) if (!el.querySelector('[data-a=snd]')) el.inert = on };
  function open(k) { ui.sheet = k; cover(true); guard(350); const s = q('#sheet'); s.hidden = false; s.scrollTop = 0; s._h = ''; put(s, sheet()); draw(); move(s, [{ transform: 'translateY(100%)' }, { transform: 'none' }], { duration: 340, easing: 'cubic-bezier(.2,.9,.25,1)' }) }
  function refresh() { const s = q('#sheet'), y = s.scrollTop, id = document.activeElement?.id; put(s, sheet()); s.scrollTop = y; if (id) s.querySelector('#' + id)?.focus({ preventScroll: true }); draw() }
  function close() { ui.sheet = ''; cover(false); const s = q('#sheet'); s.hidden = true; s._h = ''; s.innerHTML = '' }

  // ---- start
  const today = (() => { const d = new Date(); return d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate() })();
  function start(o = {}) {
    tok++; G = newG(o.seed ?? today, o.lv ?? 0); if (o.daily) G.tm = DAILY_TM; G.gut = []; G.log = []; G.vals = []; ui = { say: T('選一張喜歡的，按下去'), m: 'idle', pick: -1, ev: null, busy: false, sheet: '', daily: !!o.daily, rival: o.rival, practice: o.practice, lock: 0, seen: {} };
    close(); lay(true); count.id = (count.id || 0) + 1; shown = G.value; q('.sc b').textContent = fmt(G.value); draw() }
  // c = the challenge in the link, r = a friend's answer to it
  function run(c, r) {
    start(c ? { ...c, rival: c } : { daily: true });
    if (c && r) { ui.sent = c; ui.rival = r; return open('answer') }
    const old = saved({ daily: ui.daily, seed: G.seed, lv: G.lv }); if (old) { ui.done = old; return open('end') }
    if (resume()) return;
    if (c) open('invite') }
  async function send() {
    const R = ui.rival, u = new URL(location.pathname, BASE), me = Link.code(ui.done), b = ui.done.best;
    if (R) { u.searchParams.set('c', Link.code(R)); u.searchParams.set('r', me) } else u.searchParams.set('c', me);
    const text = 'INTUITION++ ' + (R ? T('replyText', cleared(ui.done.marks), fmt(total(ui.done.vals))) : b ? T('落空率 %lld%% 的牌，我選了，中了 +%@。這一手，你敢跟嗎？', pc(b.p), fmt(b.delta)) : T('我過了 %lld 關，拿了 %@ 分。同一副牌，換你了。', cleared(ui.done.marks), fmt(total(ui.done.vals))));
    try { if (navigator.share) return await navigator.share({ text, url: u.href }) } catch (e) { if (e.name === 'AbortError') return }
    try { await navigator.clipboard.writeText(text + '\n' + u.href); ui.note = T('copied') } catch { ui.note = `<input readonly value="${u.href}" onfocus="this.select()">` }
    refresh() }
  root.addEventListener('click', e => {
    const b = e.target.closest('[data-a]'), a = b?.dataset.a, k = b?.dataset.k;
    if (a === 'snd') { Sound.toggle(); return draw() }
    if (now() < ui.lock || (ui.sheet && !e.target.closest('#sheet'))) return;   // an open sheet covers the game
    if (ui.ev && !ui.sheet) return deal();          // a tap skips the result
    if (!b || b.disabled || (ui.busy && !ui.sheet)) return;
    if (a === 'pick') pick(+b.dataset.i);
    else if (a === 'bank') bank();
    else if (a === 'item') {
      if (k === 'shield') say(T('保命符擋下'));
      else if (k === 'peek' && !ui.peek) { G.inv.peek--; ui.peek = true; say(T('透視')) }
      else if (k === 'dbl' && !G.dbl) { G.inv.dbl--; G.dbl = true; say(T('下一張牌得分加倍')) }
      else if (k === 'roll') { G.inv.roll--; G.rr++; ui.peek = false; say(T('換一組牌')); lay(true) }
      if (k !== 'shield') Sound.play('item'); cards(); draw(); keep() }
    else if (a === 'bless') { if (buyBless(G, k)) { G.offer[G.offer.indexOf(k)] = null; Sound.play('coin'); refresh(); keep() } }
    else if (a === 'buyitem') { if (buyItem(G, k)) { Sound.play('coin'); refresh(); keep() } }
    else if (a === 'reroll') { if (G.coins > 0) { G.coins--; G.srr++; G.offer = shopOffer(G); Sound.play('item'); refresh(); keep() } }
    else if (a === 'next') { nextStage(G); close(); ui.peek = false; shown = 0; q('.sc b').textContent = 0; say(T(bossOf(G.stage) ? '魔王關！目標 %@ 分' : '目標 %@ 分，選一張吧', fmt(target(G))), 'idle'); guard(200); lay(true); draw(); keep() }
    else if (a === 'send') send();
    else if (a === 'accept') { close(); guard(200); draw() }
    // A new first try on new cards; its end offers to send it.
    else if (a === 'rematch') { const lv = ui.rival.lv; history.replaceState(null, '', location.pathname); start({ seed: Math.floor(Math.random() * 2 ** 31), lv }) }
    else if (a === 'again') start({ seed: Math.floor(Math.random() * 2 ** 31), practice: true })
  });
  return { run, start, get state() { return G }, get ui() { return ui } };
};

// The link format of the app's DuelLink, version 1. Everything read from a URL is matched, bounded and turned into numbers.
const Link = (() => {
  const b36 = n => Math.max(0, Math.round(n)).toString(36), num = s => parseInt(s, 36);
  function code(o) {
    const b = o.best, best = b ? [b.stage, b.d, b.p * 100].map(b36).join('.') + (b.op === '+' ? '.a.' : '.m.') + [b.n * 100, b.delta, b.to, b.hit ? 1 : 0].map(b36).join('.') : '0';
    return ['1', o.daily ? 'd' : 'f', b36(o.seed), o.lv, o.vals.map(b36).join('.'), o.marks.join(''), best].join('-') }
  function parse(s) {
    const m = /^1-([df])-([0-9a-z]{1,7})-([0-5])-([0-9a-z]{1,7}(?:\.[0-9a-z]{1,7}){0,5})-([12]{6}|[12]{0,5}0)-([0-9a-z.]{1,48})$/.exec(s || ''); if (!m) return null;
    const seed = num(m[2]), vals = m[4].split('.').map(num), marks = [...m[5]].map(Number), daily = m[1] === 'd';
    if (seed > 0xffffffff || vals.length !== marks.length || (daily && m[3] !== '0')) return null;
    const x = /^([1-6])\.([1-4])\.([0-9a-z]{1,2})\.([am])\.([0-9a-z]{1,5})\.([0-9a-z]{1,7})\.([0-9a-z]{1,7})\.([01])$/.exec(m[6]);
    const best = x && num(x[3]) <= 100 ? { stage: +x[1], d: +x[2], p: num(x[3]) / 100, op: x[4] === 'a' ? '+' : '×', n: num(x[5]) / 100, delta: num(x[6]), to: num(x[7]), hit: x[8] === '1' } : null;
    return { daily, seed, lv: +m[3], vals, marks, best } }
  return { code, parse };
})();
