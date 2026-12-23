'use strict';
{
const $ = id => document.getElementById(id);
const PLACES = ['Bench press', 'Squat rack', 'Smith machine', 'Dumbbells', 'Cables', 'Somewhere else'];
const KEY = 'spotstreak-home-1';
const monday = () => { const d = new Date(); d.setHours(12, 0, 0, 0); d.setDate(d.getDate() - (d.getDay() + 6) % 7); return d.getFullYear() + '-' + (d.getMonth() + 1) + '-' + d.getDate(); };
const esc = s => String(s).replace(/[&<>"']/g, c => '&#' + c.charCodeAt(0) + ';');

let S = { week: monday(), met: ['elena'], streak: 3, discount: 15, spots: 14, helped: 7, live: false, active: null };
try { S = { ...S, ...JSON.parse(localStorage.getItem(KEY)) }; } catch {}
if (S.week !== monday()) {              // a new week started since the last visit
  if (S.met.length < 2) { S.streak = 0; S.discount = Math.max(0, S.discount - 5); }
  S.met = []; S.week = monday(); S.live = false; S.active = null;
}
if (S.active) S.active = null;          // a spot does not survive closing the app
let people = [], away = [], sheet = null, opener = null, toastTimer;

const save = () => { try { localStorage.setItem(KEY, JSON.stringify(S)); } catch {} };
const buzz = p => { try { navigator.vibrate?.(p); } catch {} };
const say = t => { $('to').textContent = t; clearTimeout(toastTimer); toastTimer = setTimeout(() => $('to').textContent = '', 3200); };
const who = id => people.find(p => p.id === id);
const spots = n => n ? n + (n === 1 ? ' spot' : ' spots') : 'New here';
const shield = s => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" aria-hidden="true"><use href="#sh"/></svg>`;
const hi = t => `<b style="color:#ffa03d;font-weight:740">${t}</b>`;

function draw() {
  const n = Math.min(2, S.met.length), left = 2 - n, next = S.discount + 5;
  $('me').textContent = S.spots;
  $('wk').textContent = 'Week ' + (left ? S.streak + 1 : S.streak);
  $('n').textContent = n;
  $('tr').firstChild.style.width = n * 50 + '%'; $('tr').setAttribute('aria-valuenow', n);
  $('hp').textContent = S.helped + ' helped';
  $('ds').innerHTML = (S.discount ? hi(S.discount + '% off now.') + ' ' : '') +
    (S.discount >= 20 ? 'Use it any time' : left ? `${left} more ${left > 1 ? 'make' : 'makes'} it ${hi(next + '%')}` : `Next week makes it ${hi(next + '%')}`);

  const a = S.active, p = a && who(a.id);
  $('live').innerHTML = p ? `<section class="act" aria-live="polite"><div class="r" style="gap:13px"><img class="${a.step === 'ask' ? 'pul' : ''}" src="img/${p.id}.jpg" alt="" width="58" height="58" style="border-radius:50%;flex:none"><div style="flex:1"><div style="font-size:20px;font-weight:780;letter-spacing:-.025em;line-height:1.2">${a.step === 'ask' ? 'Asking ' + esc(p.name) : esc(p.name) + ' is on the way'}</div><div style="font-size:14.5px;color:#dccfc6;margin-top:2px">${a.step === 'ask' ? 'You’re at: ' : 'Stay at: '}${a.place}</div></div></div>${a.step === 'ask' ? '' : `<button class="big" style="margin-top:14px" data-a="done" ${a.step === 'confirm' ? 'disabled' : ''}>${a.step === 'confirm' ? 'Waiting for ' + esc(p.name) : 'Spot done'}</button>`}${a.step === 'confirm' ? '' : `<button class="x" style="margin-top:4px" data-a="cancel">${a.step === 'ask' ? 'Cancel' : 'Can’t make it'}</button>`}</section>`
    : `<button class="gl r ${S.live ? 'on' : ''}" role="switch" aria-checked="${S.live}" data-a="live"><svg width="40" height="40" viewBox="0 0 24 24" aria-hidden="true" style="filter:drop-shadow(0 0 6px ${S.live ? '#1fdc7499) hue-rotate(118deg' : '#ff6a0099'})"><use href="#sh"/></svg><span style="flex:1"><span class="t" style="display:block;font-size:21px;font-weight:780;letter-spacing:-.025em;line-height:1.2">${S.live ? 'You’re live' : 'Go live'}</span><span style="font-size:14px;color:${S.live ? '#c5dccf' : '#dccfc6'}">${S.live ? 'Others can see you' : 'I can spot right now'}</span></span><span class="tg"></span></button>`;

  const list = people.filter(x => !away.includes(x.id) && x.id !== a?.id).sort((x, y) => (y.together > 1) - (x.together > 1));
  $('c').textContent = list.length ? list.length + ' now' : '';
  $('l').innerHTML = list.map(x => `<div class="o gb r"><div class="f"><img src="img/${x.id}.jpg" alt=""><i class="dot"></i></div><div><div class="n">${esc(x.name)}<span>${spots(x.spots)}</span></div><div class="s r m">${shield(17)}${S.met.includes(x.id) ? 'Counted this week' : x.together > 1 ? '<b style="color:#fff;font-weight:650">In your crew</b>' : 'Ready to spot'}</div></div><button class="b" data-a="in" data-v="${x.id}" aria-label="I’m in, ${esc(x.name)}" ${a ? 'disabled style="opacity:.35"' : ''}>I’m in</button></div>`).join('') ||
    '<div class="o gb" style="height:auto;padding:22px 18px"><b style="font-size:18px">Be the first one live</b><div class="m" style="margin-top:4px">Go live and others will follow.</div></div>';
  save();
}
function open(html) {
  opener = document.activeElement; sheet = true;
  $('ov').innerHTML = '<div id="bk"><div id="box" role="dialog" aria-modal="true" aria-labelledby="stt"></div></div>';
  $('box').innerHTML = html; document.querySelector('main').inert = document.querySelector('nav').inert = true;
  document.body.style.overflow = 'hidden'; $('stt').focus({ preventScroll: true });
}
function close() {
  sheet = null; $('ov').innerHTML = ''; document.querySelector('main').inert = document.querySelector('nav').inert = false;
  document.body.style.overflow = ''; if (opener?.isConnected) opener.focus({ preventScroll: true });
}
const face = p => `<img src="img/${p.id}.jpg" alt="" width="58" height="58" style="border-radius:50%;flex:none">`;

async function ask(id, place) {
  close(); const mine = S.active = { id, place, step: 'ask' }; draw(); scrollTo({ top: 0, behavior: 'smooth' });
  const yes = await api.ask(id);
  if (S.active !== mine) return;        // cancelled while waiting
  if (yes) { mine.step = 'go'; buzz(80); draw(); return; }
  S.active = null; away.push(id); draw();
  const p = who(id), n = people.find(x => !away.includes(x.id) && !S.met.includes(x.id));
  open(`<h2 id="stt" tabindex="-1">${esc(p.name)} is mid-set</h2><p class="m" style="margin:6px 0 18px;font-size:16px">${n ? esc(n.name) + ' is ready now.' : 'Try again in a minute.'}</p>${n ? `<button class="big" data-a="next" data-v="${n.id}" data-p="${place}">Ask ${esc(n.name)}</button>` : ''}<button class="x2" data-a="close">Back to the list</button>`);
}
const A = {
  top: () => scrollTo({ top: 0, behavior: 'smooth' }),
  soon: v => say(v + ' is the next screen we build'),
  async live() { S.live = await api.setLive(!S.live); buzz(35); draw(); $('live').firstChild.focus({ preventScroll: true }); },
  in(id) { const p = who(id); open(`<div class="r" style="gap:13px">${face(p)}<div><h2 id="stt" tabindex="-1">Where are you?</h2><div class="m">Only ${esc(p.name)} will see it</div></div></div><div class="pl">${PLACES.map(x => `<button data-a="at" data-v="${id}" data-p="${x}">${x}</button>`).join('')}</div><button class="x2" data-a="close">Cancel</button>`); },
  at: (id, p) => ask(id, p), next: (id, p) => ask(id, p), close,
  cancel() { const p = who(S.active.id); S.active = null; draw(); say('We told ' + p.name); },
  async done() {
    const mine = S.active; mine.step = 'confirm'; draw(); await api.confirm(); if (S.active !== mine) return;
    const p = who(mine.id), full = S.met.length > 1, again = S.met.includes(p.id);
    S.active = null; S.spots++; p.together++;
    if (!full && !again) S.met.push(p.id);
    const closed = !full && !again && S.met.length === 2;
    if (closed) { S.streak++; S.discount = Math.min(20, S.discount + 5); }
    buzz([40, 50, 120]); draw();
    open(`<div class="r" style="gap:13px">${face(p)}<div><h2 id="stt" tabindex="-1">Spot done</h2><div class="m">${esc(p.name)} had your back</div></div></div><p style="font-size:17px;margin:18px 0">${closed ? `Week ${S.streak} is done. Your discount is now ${hi(S.discount + '%')}.` : full ? 'Your week was already done. This one adds to your total.' : again ? `You and ${esc(p.name)} already counted this week. Someone new finishes it.` : 'One more spot finishes your week.'}</p><button class="big" data-a="close">${closed ? 'Great' : 'All good'}</button>`);
  },
};
document.addEventListener('click', e => {
  if (e.target.id === 'bk') return close();
  const b = e.target.closest('[data-a]'); if (b && !b.disabled) A[b.dataset.a](b.dataset.v, b.dataset.p);
});
document.addEventListener('keydown', e => {
  if (!sheet) return; if (e.key === 'Escape') close();
  if (e.key === 'Tab') { const f = [...$('box').querySelectorAll('button')], a = document.activeElement; if (e.shiftKey ? a === f[0] || a.id === 'stt' : a === f.at(-1)) { e.preventDefault(); (e.shiftKey ? f.at(-1) : f[0]).focus(); } }
});
addEventListener('offline', () => say('You’re offline. Offers may be out of date'));
api.offers().then(p => { people = p; draw(); });
if ('serviceWorker' in navigator && (location.protocol === 'https:' || location.hostname === 'localhost')) {
  const had = !!navigator.serviceWorker.controller; let once = false;
  navigator.serviceWorker.register('sw.js', { updateViaCache: 'none' }).then(r => {
    document.addEventListener('visibilitychange', () => { if (!document.hidden) r.update().catch(() => {}); });
  }).catch(() => {});
  // A new version took over: show it, unless a spot is running.
  navigator.serviceWorker.addEventListener('controllerchange', () => { if (had && !once && !S.active && !sheet) { once = true; location.reload(); } });
}
}
