#!/usr/bin/env python3
"""The attack receipt as a PDF, made ONLY from the log of a real run (run.sh writes <work>/run.log).
Usage: report.py <run.log> <out.pdf> <commit>"""
import datetime, hashlib, html, json, os, re, sys
from playwright.sync_api import sync_playwright

LOG, OUT, COMMIT = sys.argv[1], sys.argv[2], sys.argv[3]
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../.."))
W = {  # id: (what the attacker does, what must happen)
 "B1": ("Purana witness token, naye tareeqe se pehle", "Chalna chahiye (abhi move nahi hua)"),
 "B2": ("Jaali andaruni 'saabit ho chuka' nishan, bina token", "Band"),
 "B3": ("Kachra pehchaan ke saath sahi purana token (bachne ki chaal)", "Band"),
 "B4": ("Witness ka pehla sach-much raabta", "Pehchaan mile aur engine ki chabiyan pin hon"),
 "H1": ("Churai hui pehchaan doosre witness ke naam par", "Band"),
 "H2": ("Sahi signed request doosre darwaze par bhejna", "Band"),
 "H3": ("Pehchaan mein naam badal kar 'engine' likhna", "Band"),
 "H4": ("Bina signature wali pehchaan (alg none)", "Band"),
 "H5": ("Pehchaan ki umar mahino tak barhana", "Band"),
 "H6": ("Usi nishan ka doosra signature chupke se jorna", "Band"),
 "H7": ("Kamzor algorithm chunne ka hukm jorna", "Band"),
 "H8": ("Request ko kisi aur program ke liye badalna", "Band"),
 "H9": ("Signature ki muddat ek din tak khinchna", "Band"),
 "H10": ("Dono signatures ki jagah adal badal", "Band"),
 "H11": ("Content type badalna", "Band"),
 "H12": ("Address ke aakhir mein ?admin=1 jorna", "Band"),
 "H13": ("300 KB ka bhari signature header", "Band, engine na gire"),
 "H14": ("Sahi pehchaan ke saath 2 MB ka bhari matn", "Band"),
 "H15": ("Witness ke naam mein SQL injection", "Band"),
 "H16": ("Jaali nishan dobara bhejna", "Band"),
 "H21": ("Churai hui issuer chabi se bani bilkul sahi pehchaan", "Band (register mein nahi)"),
 "H22": ("Internet se 200 pehchaan maangne wali requests, phir muqami", "Bahar sab band, andar ki had kharch na ho"),
 "H23": ("Anjaan wire profile (aainda ka naam)", "Band"),
 "G1": ("Awam engine ki do signature wali checkout call, asli checkout engine par", "Qabool ho"),
 "G2": ("Mushtarka pcp chabi chura li, engine ki pehchaan nahi", "Band"),
 "G3": ("Checkout darwaze par internet se call", "Band"),
 "G4": ("Purana ek signature wala tareeqa, naye ke ek din baad", "Band"),
 "H17": ("Ek hi asli request ek saath 40 dafa (race + replay)", "Sirf 1 guzray, 39 band"),
 "H18": ("Wapas li hui pehchaan, signature bilkul sahi", "Band"),
 "H19": ("150 badli hui requests ka sailab", "Sab band, record had mein"),
 "H20": ("Jaali pehchaan maangne ki 80 koshishein", "Koi pehchaan na bane, raftaar ruke"),
 "C1": ("Lagatar sahi saboot ke baad witness naye tareeqe par", "Move ho"),
 "C2": ("Move ke baad purana token", "Band"),
 "C3": ("Database mein mushtarka token ki haalat", "Zinda token 0"),
 "C4": ("Move ke baad witness ka apna kaam", "Chalta rahay"),
 "D1": ("Nakli engine 404 de taake witness token bhej de (downgrade)", "Token kabhi na jaye"),
 "D2": ("Engine ka jawab raaste mein badalna (man in the middle)", "Witness pakray aur radd karay"),
 "E1": ("Move ke waqt 50 login ek saath (race)", "Move ke baad token wali koi line na bane"),
 "E2": ("Retire kiya hua witness dobara aaye", "Band"),
 "F1": ("Sab hamlon ke baad dono record (SHA-256 aur SHA-512)", "Sahi hon"),
 "F2": ("Sab hamlon ke baad engine", "Zinda ho"),
}
log = open(LOG, errors="ignore").read()
run = re.search(r"^RUN (\S+) engine_sha256=(\S+) witness_sha256=(\S+) postgresql=(\S+)", log, re.M)
rows = [(m.group(1), m.group(2), m.group(4)) for m in re.finditer(r"^(PASS|FAIL) \| ([BCDEFGH]\d+) (.*?) \| (.*)$", log, re.M)]
done = re.search(r"^ATTACK RUN: passes=(\d+) fails=(\d+)", log, re.M)
if not run or not done or len(rows) != int(done.group(1)) + int(done.group(2)) or any(r[1] not in W for r in rows):
    sys.exit("report.py: the log is not a complete attack run; no report is made")
when = datetime.datetime.strptime(run.group(1), "%Y-%m-%dT%H:%M:%SZ") + datetime.timedelta(hours=5)
receipt = json.load(open(os.path.join(ROOT, "docs/claude/state/WIMSE-ATTACK.json")))
selftest = re.search(r"^E286 selftest: (.*)$", log, re.M).group(1)
check = re.search(r"^SQL CHECK: (.*)$", log, re.M).group(1)
E = html.escape
fixed = ["Client role ko WIMSE function ka haq diya ja sakta tha", "Retire witness ki pehchaan zinda rehti thi", "Anjaan darwaze par 'ok' line likhi ja sakti thi",
 "Ek hi saboot par move: witness install palatne par witness ruk jata", "Move ke waqt login ki race", "Record be-had barhta",
 "Nakli 404 se witness token par wapas ja sakta tha (pehle imtehan mein FAIL hua, phir theek)", "Renewal nakaam hone par sahi pehchaan phenk di jati",
 "Pehchaan wale darwaze par raftaar ki had nahi thi", "Move ke baad bhi mushtarka token zinda rehta", "Muddat khatam one-time values saaf nahi hoti thin",
 "'Function maloom nahi' ko hamesha 'install nahi' samjha ja sakta tha", "Nayi shared file par witness dobara nahi banta tha, aur chabiyan jaanch se pehle pin hoti thin",
 "Pehchaan wala darwaza internet se pahunchta tha aur bahar wala us ki raftaar had khatam kar sakta tha (Aap ke browser se saabit)",
 "Hamle ki script beech mein gir jati to nakaami gini nahi jati thi", "Purana test program port par reh jata to run ghalat database se jaanchta",
 "REPO: E270 aur E284 ke guard ek data baat par har aglay SQL install ko rok sakte thay", "Hamle ki raseed na parkhe hue code par bhi ban sakti thi"]
trs = "".join(f"<tr><td class=id>{i}</td><td>{E(W[i][0])}</td><td>{E(W[i][1])}</td><td class=got>{E(got)}</td><td class={s.lower()}>{'RUKA / THEEK' if s=='PASS' else 'NAKAAM'}</td></tr>" for s, i, got in rows)
files = "".join(f"<tr><td>{E(f)}</td><td class=h>{h}</td></tr>" for f, h in receipt["sha256"].items())
page = f"""<meta charset=utf-8><style>
body{{font:10.5px/1.45 'DejaVu Sans',Arial,sans-serif;color:#14213d;margin:0}} h1{{font-size:21px;margin:0 0 2px}} h2{{font-size:13px;border-bottom:2px solid #1b2f66;padding-bottom:3px;margin:16px 0 6px}}
table{{width:100%;border-collapse:collapse}} th,td{{border:1px solid #c9d2e3;padding:3px 5px;text-align:left;vertical-align:top}} th{{background:#1b2f66;color:#fff}} tr{{break-inside:avoid}}
.id{{width:26px;font-weight:700}} .got{{font-family:'DejaVu Sans Mono',monospace;font-size:8.5px;width:150px}} .pass{{color:#0a6b2d;font-weight:700;width:74px}} .fail{{color:#a40000;font-weight:700}}
.big{{font-size:17px;font-weight:700;color:#0a6b2d;border:2px solid #0a6b2d;padding:8px 12px;display:inline-block;margin:8px 0}} .h{{font-family:'DejaVu Sans Mono',monospace;font-size:7px;white-space:nowrap}} table.files{{table-layout:fixed}} table.files th:first-child,table.files td:first-child{{width:40%;font-size:8px;word-break:break-all}}
.note{{background:#fff5d6;border:1px solid #d9b44a;padding:7px 10px}} pre{{font:7.6px/1.35 'DejaVu Sans Mono',monospace;white-space:pre-wrap;word-break:break-all;background:#f3f5fa;padding:8px}}</style>
<h1>ANEXOMAIL: WIMSE hamlon ki raseed</h1>
<div>Phase P7 K11.4 (AWAM). Run: {when:%d %b %Y, %H:%M} PKT. Commit: <b>{E(COMMIT)}</b>. PostgreSQL {E(run.group(4))}.</div>
<div class=big>{done.group(1)} mein se {done.group(1)} imtehan pass, {done.group(2)} nakaam</div>
<div class=note><b>Is raseed ki had (sach):</b> yeh hamle Claude ne apne <b>sandbox</b> mein chalaye: asli engine program (test build), asli witness program, asli SQL E286,
aur Supabase ki jagah ek muqami database. <b>Aap ka live server nahi chheraa gaya aur yeh code abhi install nahi hua.</b> Yeh bahar ki kisi company ka penetration test nahi,
aur koi test yeh daawa nahi kar sakta ke aainda kabhi koi loophole nahi niklega.</div>
<h2>Database ki jaanch</h2><div>SQL E286 selftest: {E(selftest)}.<br>CHECK_E286: {E(check)}.</div>
<h2>Har hamla aur asli jawab</h2><table><tr><th>No.</th><th>Hamlawar kya karta hai</th><th>Kya hona chahiye</th><th>Asli jawab</th><th>Nateeja</th></tr>{trs}</table>
<h2>Kaam ke dauran mile loopholes, sab theek kiye</h2><ol>{"".join(f"<li>{E(x)}</li>" for x in fixed)}</ol>
<h2>Jo test NAHI hua ya abhi baqi hai</h2><ul>
<li>Aap ka live server, asli Supabase, Caddy aur internet wala raasta.</li><li>Server par kisi ka root ban jana: issuer ki chabi engine ki chabiyon wale folder mein hai.</li>
<li>Bohat bara DDoS hamla.</li><li>Polar company se koi call nahi chalayi gayi: checkout engine baghair token ke chala, sirf darwaza jaancha gaya.</li></ul>
<h2>Muhar: kin files par hamle hue (SHA-256)</h2><table class=files><tr><th>File</th><th>SHA-256</th></tr>{files}
<tr><td>engine program (test build)</td><td class=h>{run.group(2)}</td></tr><tr><td>witness program</td><td class=h>{run.group(3)}</td></tr></table>
<h2>Asli log, lafz ba lafz</h2><pre>{E(log)}</pre>
<div>Dobara chalane ki script: docs/cursor-work/server/wimse-attack/run.sh</div>"""
with sync_playwright() as p:
    b = p.chromium.launch(); g = b.new_page(); g.set_content(page)
    g.pdf(path=OUT, format="A4", print_background=True, margin={"top": "12mm", "bottom": "14mm", "left": "10mm", "right": "10mm"},
          display_header_footer=True, header_template="<span></span>",
          footer_template="<div style='font-size:8px;width:100%;text-align:center'>Anexomail WIMSE raseed, safha <span class=pageNumber></span> / <span class=totalPages></span></div>")
    b.close()
print(OUT, hashlib.sha256(open(OUT, "rb").read()).hexdigest())
