# Sources of the landing world (demo V2, 31 Dec 2026)
1. Pictures: Blender 5.3 as a Python module. `terr.py` makes the mountains, `sc.py` the scene and the cameras, `post.py` the light and the depth mask, `all.sh` runs every picture (about 4 minutes each).
2. Page: `build.py <out file>` joins `cap.json` (the real landing page, words and styles), `extra.css`, `world.js` and the pictures into one file.
Demo only. The site is unchanged.

## Demo V3 (31 Dec 2026)
`cap-pages.cjs` takes the real About, Security and Ownership pages and one stylesheet (`cap3.json`); `build3.py <out file>` joins them, `pages.css`, the Workspace page and the new menu order to the V2 page.

## Demo V4 (31 Dec 2026)
`scm.py` is the scene with ONE joined line round the A, a closed tip, and for the road picture the open middle, the bridge and the welcome sign (`sign.html`, `sign.cjs`); `spr.py` makes the trucks and the cars; `mig.sh` runs every picture, `spo.sh` only the trucks and cars (folder spn_*). `build4.py <out file>` joins them with `v4.js` and `v4.css` (Migration page, New Year) to the V3 page.
