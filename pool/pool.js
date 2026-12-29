// Talks to the server. A phone at a pool often loses its signal, so every question gives up after eight seconds.
const L = window.POOL_API, SB = L || 'https://xzrcdqmdutdnhxuxftil.supabase.co/rest/v1/rpc/', SK = 'sb_publishable_lWdQKttNw4DOU4daCxdsww_f4De1Kiy';
const rpc = async (f, a) => { const s = new AbortController, t = setTimeout(() => s.abort(), 8000);
  try { const r = await fetch(SB + f, { method: 'POST', signal: s.signal, headers: { apikey: SK, 'content-type': 'application/json' }, body: JSON.stringify(a) }), j = await r.json(); if (!r.ok) throw Object.assign(new Error(j.message), { said: r.status < 500 }); return j; } finally { clearTimeout(t); } };
