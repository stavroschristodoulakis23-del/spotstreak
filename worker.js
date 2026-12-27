// Files are served as they are. Only a folder address and www come here.
export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (u.hostname.startsWith('www.')) { u.hostname = u.hostname.slice(4); return Response.redirect(u.href, 301); }
    if (['/demo', '/captain', '/app', '/android', '/iphone'].includes(u.pathname)) { u.pathname += '/'; return Response.redirect(u.href, 301); }
    if (u.pathname.endsWith('/')) { u.pathname += 'index.html'; return env.ASSETS.fetch(new Request(u, req)); }
    return new Response('Not found', { status: 404 });
  }
};
