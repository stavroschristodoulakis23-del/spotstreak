// Sends one queued notification. The caller only knows a random message number; the text, the phones and the key come from the database.
import { encrypt, newKey, vapid } from './webpush.ts';
const url = Deno.env.get('SUPABASE_URL')!, sk = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const rpc = async (f: string, a: unknown) => {
  const r = await fetch(`${url}/rest/v1/rpc/${f}`, { method: 'POST', headers: { apikey: sk, authorization: `Bearer ${sk}`, 'content-type': 'application/json' }, body: JSON.stringify(a) });
  const t = await r.text();
  if (!r.ok) throw new Error(`${f} ${r.status} ${t.slice(0, 200)}`);
  return t ? JSON.parse(t) : null;
};
Deno.serve(async (req) => {
  try {
    const { id, init } = await req.json().catch(() => ({}));
    if (init) {
      const k = await newKey();
      await rpc('push_init', { p_pub: k.pub, p_priv: k.priv }); // does nothing if a key exists
      return new Response('ok');
    }
    if (!/^[0-9a-f-]{36}$/.test(id ?? '')) return new Response('bad request', { status: 400 });
    const m = await rpc('push_take', { p_id: id });
    if (!m) return new Response('nothing to send');
    const text = JSON.stringify({ t: m.title, b: m.body, g: m.tag });
    const out = await Promise.all(m.subs.map(async (s: { endpoint: string; p256dh: string; auth: string }) => {
      const r = await fetch(s.endpoint, {
        method: 'POST', redirect: 'error', body: await encrypt(text, s.p256dh, s.auth),
        headers: { authorization: await vapid(s.endpoint, 'https://stavroschristodoulakis23-del.github.io/spotstreak/', m.key), 'content-encoding': 'aes128gcm', 'content-type': 'application/octet-stream', ttl: String(m.ttl), urgency: 'high' },
      }).catch(() => null);
      if (r && (r.status === 404 || r.status === 410)) await rpc('push_gone', { p_endpoint: s.endpoint });
      return r?.status ?? 0;
    }));
    console.log('push', m.tag, out.join(','));
    return new Response(out.join(','));
  } catch (e) {
    console.error(String(e));
    return new Response('failed', { status: 500 });
  }
});
