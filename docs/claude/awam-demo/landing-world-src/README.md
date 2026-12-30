# Sources of the landing world (demo V2, 31 Dec 2026)
1. Pictures: Blender 5.3 as a Python module. `terr.py` makes the mountains, `sc.py` the scene and the cameras, `post.py` the light and the depth mask, `all.sh` runs every picture (about 4 minutes each).
2. Page: `build.py <out file>` joins `cap.json` (the real landing page, words and styles), `extra.css`, `world.js` and the pictures into one file.
Demo only. The site is unchanged.

## Demo V3 (31 Dec 2026)
`cap-pages.cjs` takes the real About, Security and Ownership pages and one stylesheet (`cap3.json`); `build3.py <out file>` joins them, `pages.css`, the Workspace page and the new menu order to the V2 page.
