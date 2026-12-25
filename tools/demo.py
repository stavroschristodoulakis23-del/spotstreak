# The demo has its own address (demo/), so a phone can install it next to the real app. Run after every change of index.html.
s = open('index.html').read()
s = s.replace('<head><meta charset="utf-8">', '<head><meta charset="utf-8"><base href="../"><meta name="robots" content="noindex">', 1).replace('<title>SpotStreak</title>', '<title>SpotStreak Demo</title>', 1)
s = s.replace('href="manifest.webmanifest"', 'href="demo/manifest.webmanifest"', 1).replace('href="icons/icon-192.png"', 'href="icons/demo-192.png"', 1).replace('href="icons/apple-180.png"', 'href="icons/demo-192.png"', 1).replace('content="SpotStreak"', 'content="Spot Demo"', 1)
i = s.index('<script>/* The owner'); j = s.index('</script>', i) + 9
open('demo/index.html', 'w').write(s[:i] + s[j:])

# An open demo reloads itself only when its worker changes, so the worker carries the version.
import re, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
v = re.search(r'spotstreak-(\d+)', (root / 'sw.js').read_text()).group(1)
w = root / 'demo' / 'sw.js'
w.write_text(re.sub(r'^// v\d+\.', f'// v{v}.', w.read_text()))
