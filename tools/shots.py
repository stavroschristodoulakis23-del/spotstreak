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
FOG = [('#3a2a22', '#c99574', '#3d4a63', 110), ('#1d1a1c', '#e0b192', '#8a2f2a', 84), ('#26201c', '#a8734f', '#3d4a63', 124)]
fog = ''.join(f'<div style="background:#17181e;border:1px solid #ffffff1c;border-radius:20px;padding:10px 13px;margin-bottom:9px"><div style="filter:blur(4.500px);display:flex;gap:13px;align-items:center"><div style="width:44px;height:44px;border-radius:50%;background:radial-gradient(circle at 50% 46%,{f} 27%,#0000 29%),radial-gradient(circle at 50% 36%,{h} 36%,#0000 38%),radial-gradient(circle at 50% 104%,{c} 40%,#0000 42%),#70747e"></div><div style="flex:1;display:grid;gap:9px">{line(f"{w}px", 11, "#c9ccd6")}{line(f"{w + 20}px", 8, "#71747f")}</div><div style="width:66px;height:34px;border-radius:12px;background:#b8671f"></div></div></div>' for h, f, c, w in FOG)
DRAWN = {
 'first': (f'''<div style="padding:16px 18px;color:#fff"><b style="font-size:21px">Spot<b style="color:#ff9430">Streak</b></b><div id="t" style="display:flex;gap:15px;align-items:center;background:#1c1d24;border-radius:22px;padding:14px;margin:20px 0 74px"><img src="/img/stavros.jpg" style="width:78px;height:78px;border-radius:50%;border:3px solid #ff9430;padding:2px"><div style="line-height:1.35"><b style="font-size:21px">Το όνομά σου</b><br><b style="color:#ff9430;font-size:17px">Captain</b><br><span style="color:#4be08a;font-size:16px;font-weight:600">Here now</span></div></div>{fog}</div>''', 0),
 'chrome': (f'''{page_bg}<div style="position:absolute;inset:0;background:#0008"></div><div style="position:absolute;left:20px;right:20px;top:96px;background:#fff;border-radius:28px;padding:24px;color:#111"><b style="font-size:21px">Εγκατάσταση εφαρμογής</b><div style="display:flex;gap:14px;align-items:center;margin:20px 0 26px"><img src="{ICON}" width="54" style="border-radius:14px"><div><b style="font-size:18px">SpotStreak</b><div style="color:#666;font-size:15px">spotstreak.com</div></div></div><div style="display:flex;justify-content:flex-end;gap:26px;font-weight:800;font-size:17px;color:#1a5fd0"><span style="color:#777">Ακύρωση</span><span id="t">Εγκατάσταση</span></div></div>''', 0),
 'dots': (f'''<div style="background:#fff;height:62px;display:flex;align-items:center;gap:14px;padding:0 14px;color:#111"><div style="flex:1;background:#eceef2;border-radius:20px;height:40px;line-height:40px;padding:0 16px;font-size:16px">spotstreak.com</div><svg id="t" width="26" height="30" viewBox="0 0 26 30" fill="#111"><circle cx="13" cy="6" r="3"/><circle cx="13" cy="15" r="3"/><circle cx="13" cy="24" r="3"/></svg></div>{page_bg}''', 0),
 'menu': (f'''<div style="background:#fff;height:62px"></div>{page_bg}<div style="position:absolute;right:8px;top:8px;width:290px;background:#fff;border-radius:16px;padding:14px;display:grid;gap:4px">{grey("120px")}{grey("90px")}{row("", "Προσθήκη στην αρχική οθόνη", "t")}{grey("110px")}{grey("80px")}</div>''', 0),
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
        g.set_content(f'<base href="http://localhost:8096/"><style>{FONT}*{{box-sizing:border-box}}body{{margin:0;height:{H}px;overflow:hidden;position:relative;background:#0a0b0e;font-family:M,Arial;letter-spacing:-.02em}}</style>{x}'); g.wait_for_timeout(350); save(g, n, '#t', up, 0, say='ΕΔΩ ΕΙΣΑΙ ΕΣΥ' if n == 'first' else '')
    k = lambda a, v=None: (g.tap(f'[data-a="{a}"]' + (f'[data-v="{v}"]' if v else '') + ' >> nth=0', timeout=6000), g.wait_for_timeout(500))
    g = new(''); save(g, 'login', '[data-a=google]', 1)
    g = new('demo/'); k('demo'); save(g, 'gym', '[data-a=gympick]', 0, 90); k('gympick', 'd0')
    size = lambda h: (g.set_viewport_size({'width': W, 'height': h}), g.wait_for_timeout(400))
    g.fill('#nm', 'Nina'); k('year'); k('yearok'); k('chk', 'rules'); g.evaluate('document.activeElement.blur()'); size(600); save(g, 'name', '[data-a=named]', 1, 196); k('named'); k('sample'); g.wait_for_timeout(900)
    size(600); save(g, 'photo', '[data-a=savephoto]', 1, 142); k('savephoto'); g.wait_for_timeout(700); k('phonedone'); g.wait_for_timeout(700)
    size(560); save(g, 'yes', '[data-a=tellyes]', 1, 100); k('tellno'); size(700); g.wait_for_timeout(4200); save(g, 'done', None, 0, 70, 215)
    k('capme'); k('capnext'); k('capok'); g.wait_for_timeout(3500); k('myqr'); g.wait_for_timeout(600); save(g, 'qr', '#box .qr', 0, 70, say='ΣΚΑΝΑΡΟΥΝ ΕΔΩ', mid=True); k('scandemo'); g.wait_for_timeout(700); k('scandemo'); g.wait_for_timeout(700); save(g, 'qrlive', '#box .lvr', 0, 50, say='ΝΑ ΓΙΝΟΥΝ ΠΡΑΣΙΝΑ')
    b.close()
