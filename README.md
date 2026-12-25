# SpotStreak

See who can spot you in your gym right now. Installable web app, no build step.

Sign-in is Google, data and rules are on Supabase (`supabase/` has the SQL). The demo opens only at `demo/` (made from `index.html` by `python3 tools/demo.py`) and runs on sample people kept on the phone. The owner's page is at `?admin`. The brands are samples.

To release a change, raise the number in `sw.js` and in every `?v=` in `index.html`.
