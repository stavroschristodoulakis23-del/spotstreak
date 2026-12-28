# The app lives at spotstreak.com. The old github.io address still answers, so every page sends its visitor on, with the gym or the friend still in the link.
# Run last, after legal.py, pages.py and demo.py.
import glob
M = '<meta charset="utf-8">'
S = r"""<script>/\.github\.io$/.test(location.hostname)&&location.replace('https://spotstreak.com'+location.pathname.replace(/^\/spotstreak/,'')+location.search+(/id_token/.test(location.hash)?'':location.hash))</script>"""
for f in glob.glob('*.html') + glob.glob('*/index.html'):
    s = open(f).read()
    if S not in s:
        assert s.count(M) == 1, f
        open(f, 'w').write(s.replace(M, M + S))
