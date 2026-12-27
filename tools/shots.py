"""Makes img/how/*.webp: the pictures of the steps, with the place to press in red.
Needs the site at localhost:8096. Run: python3 tools/shots.py"""
import io, os
from PIL import Image
from playwright.sync_api import sync_playwright
W, H = 360, 400
os.makedirs('img/how', exist_ok=True)
RING = '''([x,y,w,h,up,say])=>{const d=document.createElement('div');d.id='rr';d.style.cssText=`position:fixed;z-index:99999;left:${x-7}px;top:${y-7}px;width:${w+14}px;height:${h+14}px;border:5px solid #ff2b2b;border-radius:${Math.min(24,(h+14)/2)}px;box-shadow:0 0 0 3px #fff,0 0 26px #ff2b2b;pointer-events:none`;
const t=document.createElement('div');t.id='rt';t.textContent=say||'ΠΑΤΑ ΕΔΩ';t.style.cssText=`position:fixed;z-index:99999;background:#ff2b2b;color:#fff;font:800 17px M,Arial,sans-serif;letter-spacing:0;padding:7px 14px;border-radius:12px;border:3px solid #fff;white-space:nowrap;pointer-events:none`;document.body.append(d,t);
const cx=Math.max(8,Math.min(innerWidth-t.offsetWidth-8,x+w/2-t.offsetWidth/2));t.style.left=cx+'px';t.style.top=(up?y-t.offsetHeight-15:y+h+15)+'px'}'''
FONT = "@font-face{font-family:M;src:url(/fonts/manrope-latin.woff2);font-weight:200 800;unicode-range:U+0000-00FF,U+2000-206F}@font-face{font-family:M;src:url(/fonts/manrope-greek.woff2);font-weight:200 800;unicode-range:U+0370-03FF}"
ICON = '/icons/icon-192.png'
line = lambda w, h=9, c='#d6d8df': f'<i style="display:block;width:{w};height:{h}px;border-radius:9px;background:{c}"></i>'
SH = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#111" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 15V3.5M8.500 6.800 12 3.300l3.500 3.500M8 10H5.500v10.500h13V10H16"/></svg>'
PL = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#111" stroke-width="2" stroke-linecap="round"><rect x="3.500" y="3.500" width="17" height="17" rx="4"/><path d="M12 8v8M8 12h8"/></svg>'
row = lambda ic, t, i='', c='#111': f'<div id="{i}" style="display:flex;align-items:center;justify-content:space-between;background:#fff;border-radius:14px;padding:0 16px;height:56px;font-weight:700;font-size:17px;color:{c}"><span>{t}</span>{ic}</div>'
grey = lambda w: row(line('22px', 22), line(w))
page_bg = f'<div style="padding:22px 20px;display:grid;gap:14px"><b style="font-size:24px;color:#fff">Spot<b style="color:#ff9430">Streak</b></b>{line("80%", 12, "#ffffff2b")}{line("62%", 12, "#ffffff2b")}{line("72%", 12, "#ffffff2b")}</div>'
dots = '<span style="font-size:30px;line-height:0;letter-spacing:1px;position:relative;top:-7px">...</span>'
app = lambda s, me='': f'<div {me} style="text-align:center;font-size:13px;color:#fff;font-weight:600"><div style="width:64px;height:64px;border-radius:17px;background:{s};margin:0 auto 6px"></div>{"SpotStreak" if me else "&nbsp;"}</div>'
DRAWN = {
 'chrome': (f'''{page_bg}<div style="position:absolute;inset:0;background:#0008"></div><div style="position:absolute;left:20px;right:20px;top:96px;background:#fff;border-radius:28px;padding:24px;color:#111"><b style="font-size:21px">Εγκατάσταση εφαρμογής</b><div style="display:flex;gap:14px;align-items:center;margin:20px 0 26px"><img src="{ICON}" width="54" style="border-radius:14px"><div><b style="font-size:18px">SpotStreak</b><div style="color:#666;font-size:15px">spotstreak.com</div></div></div><div style="display:flex;justify-content:flex-end;gap:26px;font-weight:800;font-size:17px;color:#1a5fd0"><span style="color:#777">Ακύρωση</span><span id="t">Εγκατάσταση</span></div></div>''', 0),
 'dots': (f'''<div style="background:#fff;height:62px;display:flex;align-items:center;gap:14px;padding:0 14px;color:#111"><div style="flex:1;background:#eceef2;border-radius:20px;height:40px;line-height:40px;padding:0 16px;font-size:16px">spotstreak.com</div><svg id="t" width="26" height="30" viewBox="0 0 26 30" fill="#111"><circle cx="13" cy="6" r="3"/><circle cx="13" cy="15" r="3"/><circle cx="13" cy="24" r="3"/></svg></div>{page_bg}''', 0),
 'menu': (f'''<div style="background:#fff;height:62px"></div>{page_bg}<div style="position:absolute;right:8px;top:8px;width:312px;box-shadow:0 0 0 1px #0002,0 8px 30px #000a;background:#fff;border-radius:18px;padding:12px;display:grid;gap:2px"><div style="display:flex;justify-content:space-around;padding:8px 0 12px">{line("22px", 22)*5}</div>{grey("120px")}{grey("90px")}{row("", "Προσθήκη στην αρχική οθόνη", "t").replace("font-size:17px", "font-size:16px")}{grey("110px")}</div>''', 0),
 'home': (f'''<div style="position:absolute;inset:0;background:linear-gradient(160deg,#26436e,#5b3a72 60%,#a2543f);padding:34px 22px;display:grid;grid-template-columns:repeat(4,1fr);gap:26px 8px;align-content:start">{app("#ffffff40")*5}{app(f"url({ICON}) center/cover", 'id="t"')}{app("#ffffff40")*6}</div>''', 0),
 'ios1': (f'''{page_bg}<div style="position:absolute;left:0;right:0;bottom:0;padding:16px 16px 26px;display:flex;gap:12px;align-items:center;color:#111"><div style="width:50px;height:50px;border-radius:50%;background:#f3f3f6;display:grid;place-items:center;font-size:26px">‹</div><div style="flex:1;height:50px;border-radius:25px;background:#f3f3f6;text-align:center;line-height:50px;font-size:16px">spotstreak.com</div><div id="t" style="width:50px;height:50px;border-radius:50%;background:#f3f3f6;display:grid;place-items:center">{dots}</div></div>''', 1),
 'ios1low': (f'''{page_bg}<div style="position:absolute;left:0;right:0;bottom:0;background:#f3f3f6;height:78px;display:flex;justify-content:space-around;align-items:center;color:#111;padding-bottom:10px">{line("20px", 20, "#c3c6cf")}{line("20px", 20, "#c3c6cf")}<span id="t" style="padding:4px 10px;transform:scale(1.2)">{SH}</span>{line("20px", 20, "#c3c6cf")}{line("20px", 20, "#c3c6cf")}</div>''', 1),
 'ios1high': (f'''<div style="background:#f3f3f6;height:66px;display:flex;align-items:center;gap:14px;padding:0 14px;color:#111"><div style="flex:1;background:#fff;border-radius:20px;height:42px;line-height:42px;padding:0 16px;font-size:16px">spotstreak.com</div><span id="t" style="height:24px">{SH}</span></div>{page_bg}''', 0),
 'ios2': (f'''{page_bg}<div style="position:absolute;right:14px;bottom:22px;width:270px;background:#f3f3f6;border-radius:26px;padding:10px;display:grid;gap:4px">{row(SH, "Κοινή χρήση", "t")}{grey("120px")}{grey("90px")}{grey("130px")}</div>''', 1),
 'ios3': (f'''<div style="position:absolute;inset:30px 0 0;background:#e9eaf0;border-radius:26px 26px 0 0;padding:16px;color:#111"><div style="display:flex;gap:12px;align-items:center;margin-bottom:16px"><img src="{ICON}" width="46" style="border-radius:12px"><div><b style="font-size:17px">SpotStreak</b><div style="color:#666;font-size:14px">spotstreak.com</div></div></div><div style="display:grid;gap:8px">{grey("120px")}{grey("150px")}{row(PL, "Προσθήκη στην οθόνη Αφετηρίας", "t").replace("font-size:17px", "font-size:16px")}{grey("100px")}</div></div>''', 1),
 'ios4': (f'''<div style="position:absolute;inset:30px 0 0;background:#f3f3f6;border-radius:26px 26px 0 0;padding:20px 18px;color:#111"><div style="display:flex;justify-content:space-between;align-items:center;font-size:17px"><span style="color:#777">Ακύρωση</span><b id="t" style="background:#1677ff;color:#fff;padding:9px 16px;border-radius:20px">Προσθήκη</b></div><div style="display:flex;gap:14px;align-items:center;background:#fff;border-radius:18px;padding:16px;margin-top:92px"><img src="{ICON}" width="60" style="border-radius:15px"><div><b style="font-size:19px">SpotStreak</b><div style="color:#666;font-size:15px">spotstreak.com</div></div></div></div>''', 0)}
with sync_playwright() as p:
    b = p.chromium.launch()
    new = lambda path: (lambda g: (g.goto('http://localhost:8096/' + path), g.wait_for_timeout(1300), g)[2])(b.new_context(viewport={'width': W, 'height': 700}, device_scale_factor=2, service_workers='block', has_touch=True, is_mobile=True).new_page())
    def save(g, name, sel=None, up=0, y=None, h=H, pad=70, say='', mid=False):
        """Cuts h pixels of the screen: from y, or so that what to press is near the end."""
        r = None
        if sel:
            r = g.locator(sel + ' >> visible=true').first.bounding_box(); r = [r['x'], r['y'], r['width'], r['height'], up, say]; g.evaluate(RING, r)
            if mid: g.evaluate('y=>document.getElementById("rt").style.top=y+"px"', r[1] + r[3] / 2 - 20)
        vh = g.viewport_size['height']
        if y is None: y = max(0, min(vh - h, (r[1] + r[3] + pad - h) if r else 0))
        im = Image.open(io.BytesIO(g.screenshot(clip={'x': 0, 'y': y, 'width': W, 'height': h}))).convert('RGB'); im.save(f'img/how/{name}.webp', quality=82, method=6)
        g.evaluate("document.querySelectorAll('#rr,#rt').forEach(e=>e.remove())")
    g = new('captain/'); g.set_viewport_size({'width': W, 'height': H})
    for n, (x, up) in DRAWN.items():
        g.set_content(f'<base href="http://localhost:8096/"><style>{FONT}*{{box-sizing:border-box}}body{{margin:0;height:{H}px;overflow:hidden;position:relative;background:#0a0b0e;font-family:M,Arial;letter-spacing:-.02em}}</style>{x}'); g.wait_for_timeout(350); save(g, n, '#t', up, 0)
    b.close()
