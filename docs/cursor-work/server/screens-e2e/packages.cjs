// SANDBOX ONLY. packages.cjs <database>: the same new company on each package. Its own parts are drawn and work, nothing says "locked", and a part of a bigger package is refused by the engine too.
const { chromium } = require('playwright'); const { execFileSync } = require('child_process');
const DB = process.argv[2], SITE = 'http://127.0.0.1:5199', ENG = 'http://127.0.0.1:3200', U = 'c1111111-1111-4111-8111-111111111111';
const sql = q => execFileSync('runuser', ['-u', 'postgres', '--', 'psql', '-X', '-At', '-d', DB, '-c', q]).toString().trim();
const ORG = sql(`select org_id from public.org_members where user_id='${U}'`); let ok = 0, bad = 0;
const check = (n, c, got = '') => { if (c) { ok++; console.log('PASS', n); } else { bad++; console.log('FAIL', n, '| got:', String(got).replace(/\s+/g, ' ').slice(0, 260)); } };
const ask = async (d, input = {}) => { const r = await fetch(`${ENG}/rpc/${d}`, { method: 'POST', headers: { 'content-type': 'application/json', authorization: 'Bearer gamma-owner', 'x-forwarded-for': '203.0.113.' + (1 + Math.floor(Math.random() * 200)) }, body: JSON.stringify({ input }) }); return { s: r.status, j: await r.json().catch(() => null) }; };
(async () => {
  const b = await chromium.launch({ args: ['--no-proxy-server'] }); const counts = {};
  sql(`insert into public.awam_ui_pref (user_id, extra) values ('${U}', '{"onboarding":{"step":4,"done":true}}') on conflict (user_id) do update set extra = excluded.extra`);
  for (const plan of ['business', 'business_pro', 'business_premium', 'business_max']) {
    sql(`update public.trial_accounts set plan='${plan}' where user_id='${U}'`); await new Promise(r => setTimeout(r, 1200));
    const c = await b.newContext({ viewport: { width: 1280, height: 900 } }); const p = await c.newPage(); const errs = [];
    await p.addInitScript(([o, pl]) => { localStorage.setItem('anexo.session.token', 'gamma-owner'); localStorage.setItem('e2e.plan', pl); localStorage.setItem('e2e.org', o); }, [ORG, plan]);
    p.on('pageerror', e => errs.push(e.message.slice(0, 120))); await p.route(/fonts\./, r => r.fulfill({ status: 200, contentType: 'text/css', body: '' }));
    await p.route('**/rpc/**', async r => { const q = r.request(), u = new URL(q.url()); try { const x = await fetch(ENG + u.pathname, { method: q.method(), headers: { 'content-type': 'application/json', authorization: 'Bearer gamma-owner', 'x-forwarded-for': '203.0.113.' + (1 + Math.floor(Math.random() * 200)) }, body: q.postData() || undefined }); await r.fulfill({ status: x.status, contentType: 'application/json', body: await x.text() }); } catch { await r.abort().catch(() => {}); } });
    await p.goto(SITE + '/app/crm', { waitUntil: 'domcontentloaded' }); await p.locator('a[href*="/app/crm/tool/"]').first().waitFor({ timeout: 25000 }).catch(() => {});
    await p.waitForTimeout(1500); const seen = await p.evaluate(() => [...new Set([...document.querySelectorAll('a[href*="/app/crm/tool/"]')].map(a => a.getAttribute('href').split('/').pop()))]); counts[plan] = seen;
    check(`${plan}: tools are drawn (${seen.length})`, seen.length > 0, await p.innerText('body'));
    let locks = 0, empty = [];
    for (const k of seen) { await p.goto(`${SITE}/app/crm/tool/${k}`, { waitUntil: 'domcontentloaded' }); await p.locator('[data-tool], [data-upgrade-offer]').first().waitFor({ timeout: 15000 }).catch(() => {}); await p.waitForTimeout(900); const t = await p.innerText('body'); const offer = await p.locator('[data-upgrade-offer]').count(); if ((offer ? /locked|not in your (plan|package)|not part of your/i : /upgrade to|locked|not in your (plan|package)|not part of your/i).test(t.split('Loading')[0])) { locks++; empty.push(k + ' says: ' + (/.{0,60}(upgrade to|locked|not in your|not part of your).{0,60}/i.exec(t) || [''])[0]); } if (!(await p.locator('[data-tool], [data-upgrade-offer]').count())) empty.push(k + ' has no page'); }
    check(`${plan}: every drawn tool opens and nothing says locked`, locks === 0 && empty.length === 0, empty.join(' ; ')); check(`${plan}: no script error`, errs.length === 0, errs.join(' ')); await c.close();
  }
  const o = ['business', 'business_pro', 'business_premium', 'business_max'];
  for (let i = 1; i < 4; i++) check(`${o[i]} has everything of ${o[i - 1]}`, counts[o[i - 1]].every(k => counts[o[i]].includes(k)), counts[o[i - 1]].filter(k => !counts[o[i]].includes(k)).join());
  sql(`update public.trial_accounts set plan='business' where user_id='${U}'`); await new Promise(r => setTimeout(r, 1200));
  for (const [d, i] of [['crm.sequences.list', {}], ['crm.objects', {}], ['org.api.keys', {}], ['org.companies', {}]]) { const r = await ask(d, i); check(`business asking ${d} by hand is refused by the engine`, r.s >= 400, JSON.stringify(r.j)); }
  console.log(Object.entries(counts).map(([k, v]) => `${k}: ${v.join(' ')}`).join('\n')); console.log(`${ok} passed, ${bad} failed`); await b.close(); process.exit(bad ? 1 : 0);
})().catch(e => { console.log('FAIL the run stopped:', e.message.slice(0, 400)); process.exit(1); });
