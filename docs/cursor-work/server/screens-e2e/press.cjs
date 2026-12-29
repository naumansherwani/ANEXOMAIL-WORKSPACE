// SANDBOX ONLY. press.cjs <database> empty-states,onboarding : a brand new company, no rows made by anybody. A silent screen is a FAIL.
const { chromium } = require('playwright'); const { execFileSync } = require('child_process');
const DB = process.argv[2], ONLY = (process.argv[3] || 'empty-states,onboarding').split(','), SITE = 'http://127.0.0.1:5199', ENG = 'http://127.0.0.1:3200';
const sql = q => execFileSync('runuser', ['-u', 'postgres', '--', 'psql', '-X', '-At', '-d', DB, '-c', q]).toString().trim();
const ORG = sql("select org_id from public.org_members where user_id='c1111111-1111-4111-8111-111111111111'"); let ok = 0, bad = 0;
const check = (n, c, got = '') => { if (c) { ok++; console.log('PASS', n); } else { bad++; console.log('FAIL', n, '| got:', String(got).replace(/\s+/g, ' ').slice(0, 300)); } };
const rows = () => sql(`select string_agg(t||'='||n, ' ' order by t) from (select 'crm_deals' t, count(*) n from public.crm_deals where org_id='${ORG}' union all select 'crm_leads', count(*) from public.crm_leads where org_id='${ORG}' union all select 'crm_activities', count(*) from public.crm_activities where org_id='${ORG}' union all select 'mail_threads', count(*) from public.mail_threads where org_id='${ORG}' union all select 'crm_quotes291', count(*) from public.crm_quotes291 where org_id='${ORG}') x`);
let errs = [];
async function open(b, width = 1280) {
  const c = await b.newContext({ viewport: { width, height: 900 } }); const p = await c.newPage();
  await p.addInitScript(([o]) => { localStorage.setItem('anexo.session.token', 'gamma-owner'); localStorage.setItem('e2e.plan', 'business_max'); localStorage.setItem('e2e.org', o); }, [ORG]);
  p.on('pageerror', e => errs.push(e.message.slice(0, 160))); await p.route(/fonts\./, r => r.fulfill({ status: 200, contentType: 'text/css', body: '' }));
  await p.route('**/rpc/**', async r => { const q = r.request(), u = new URL(q.url()); try { const x = await fetch(ENG + u.pathname + u.search, { method: q.method(), headers: { 'content-type': 'application/json', authorization: q.headers().authorization || '', 'x-forwarded-for': '203.0.113.' + (1 + Math.floor(Math.random() * 200)) }, body: q.postData() || undefined }); await r.fulfill({ status: x.status, contentType: 'application/json', body: await x.text() }); } catch { await r.abort().catch(() => {}); } });
  return { c, p };
}
const go = async (p, u, sel) => { await p.goto(SITE + u, { waitUntil: 'domcontentloaded' }); await p.locator('nav').first().waitFor({ timeout: 20000 }).catch(() => {}); if (sel) await p.locator(sel).first().waitFor({ timeout: 15000 }).catch(() => {}); else await p.waitForTimeout(7000); };
const main = p => p.evaluate(() => (document.querySelector('[data-ax-max-page]') || document.body).innerText);
const body = p => p.innerText('body');
(async () => {
  const b = await chromium.launch({ args: ['--no-proxy-server'] });
  check('a new company starts with no deal, lead, activity, mail or quote', rows() === 'crm_activities=0 crm_deals=0 crm_leads=0 crm_quotes291=0 mail_threads=0', rows());
  if (ONLY.includes('empty-states')) {
    console.log('== empty-states'); sql(`delete from public.awam_ui_pref where user_id='c1111111-1111-4111-8111-111111111111'; insert into public.awam_ui_pref (user_id, extra) values ('c1111111-1111-4111-8111-111111111111', '{"onboarding":{"step":4,"done":true}}')`);
    const { c, p } = await open(b);
    const list = [['/app/crm/pipeline', 'Create your first deal'], ['/app/crm/accounts', 'Create your first contact'], ['/app/crm/leads', 'Create your first contact'], ['/app/crm/tasks', 'Open the pipeline'], ['/app/crm/relationships', 'Create your first contact'], ['/app/people', 'Create your first contact'],
      ['/app/crm/tool/quotes', 'New quote'], ['/app/crm/tool/invoices', 'New invoice'], ['/app/crm/tool/templates', 'New template'], ['/app/crm/tool/lists', 'New list'], ['/app/crm/tool/sequences', 'New sequence'], ['/app/crm/tool/campaigns', 'New campaign'], ['/app/crm/tool/rules', 'New rule'], ['/app/crm/tool/teams', 'New team'], ['/app/crm/tool/cases', 'New case'], ['/app/crm/tool/own-reports', 'New report'], ['/app/crm/tool/objects', 'New object'], ['/app/crm/tool/forms', 'Build your first form'], ['/app/org/tool/events', 'New address']];
    for (const [u, cta] of list) {
      errs = []; await go(p, u, '[data-empty-state]'); const box = p.locator('[data-empty-state]').first(); const seen = await box.count();
      check(`${u} shows an empty state`, seen > 0, await main(p));
      if (!seen) continue;
      const btn = box.getByRole('button', { name: cta, exact: true }); if (!(await btn.count())) { check(`${u} has the button "${cta}"`, false, await box.innerText()); continue; }
      const before = p.url() + (await p.locator('body').innerHTML()).length + (await p.evaluate(() => document.activeElement?.outerHTML?.slice(0, 80)));
      await btn.click(); await p.waitForTimeout(1500);
      const after = p.url() + (await p.locator('body').innerHTML()).length + (await p.evaluate(() => document.activeElement?.outerHTML?.slice(0, 80)));
      check(`${u} button "${cta}" does something`, before !== after && errs.length === 0, errs.join(' ') || 'nothing changed');
    }
    await c.close();
  }
  if (ONLY.includes('onboarding')) {
    console.log('== onboarding'); sql(`delete from public.awam_ui_pref where user_id='c1111111-1111-4111-8111-111111111111'`); errs = [];
    let { c, p } = await open(b); const wiz = () => p.locator('[data-first-run]');
    const step = async () => (await wiz().count()) ? (await wiz().innerText()).split('\n').slice(0, 2).join(' · ') : 'no wizard';
    const press = async n => { await wiz().getByRole('button', { name: n, exact: true }).first().click(); await p.waitForTimeout(1500); };
    const state = () => sql(`select extra->>'onboarding' from public.awam_ui_pref where user_id='c1111111-1111-4111-8111-111111111111'`);
    await go(p, '/app', '[data-first-run]'); check('wizard: a new owner sees step 1 of 4', (await step()).includes('Step 1 of 4'), await main(p));
    await wiz().getByLabel('Company name on your client page').fill('Gamma Works'); await press('Save and continue');
    check('wizard: logo step saved the company name', sql(`select name from public.org_brand292 where org_id='${ORG}'`) === 'Gamma Works', await step());
    await go(p, '/app', '[data-first-run]'); check('wizard: a reload resumes at step 2', (await step()).includes('Step 2 of 4'), await step());
    await wiz().getByLabel('Lead email').fill('first@client.test'); await wiz().getByLabel('Lead name').fill('First Client'); await press('Capture lead');
    check('wizard: the first contact is stored', sql(`select count(*) from public.crm_leads where org_id='${ORG}' and email='first@client.test'`) === '1', await main(p));
    await press('Continue'); await wiz().getByLabel('Deal title').fill('First deal'); await press('Open deal');
    check('wizard: the first deal is stored', sql(`select count(*) from public.crm_deals where org_id='${ORG}' and title='First deal'`) === '1', await main(p));
    check('wizard: step 4 is the team', (await step()).includes('Step 4 of 4'), await step());
    await press('Skip and finish'); check('wizard: it closes', (await wiz().count()) === 0, await step()); check('wizard: done is stored', /"done":\s*true/.test(state()), state());
    await c.close(); ({ c, p } = await open(b)); await go(p, '/app'); check('wizard: after a new sign-in it does not come back', (await p.locator('[data-first-run]').count()) === 0, await main(p));
    await p.evaluate(() => fetch('/rpc/locale.uipref.set', { method: 'POST', headers: { 'content-type': 'application/json', authorization: 'Bearer gamma-owner' }, body: JSON.stringify({ input: { extra: { onboarding: { step: 0, done: false } } } }) })); await p.waitForTimeout(800);
    check('wizard: a later write can not open it again', /"done":\s*true/.test(state()), state());
    sql(`delete from public.awam_ui_pref where user_id='c1111111-1111-4111-8111-111111111111'; delete from public.crm_deals where org_id='${ORG}'; delete from public.crm_activities where org_id='${ORG}'; delete from public.crm_leads where org_id='${ORG}'`);
    await go(p, '/app', '[data-first-run]'); await press('Skip setup'); check('wizard: skipping everything closes it', (await p.locator('[data-first-run]').count()) === 0); check('wizard: skip stores done', /"done":\s*true/.test(state()), state());
    await go(p, '/app'); check('wizard: after skip and reload it stays away', (await p.locator('[data-first-run]').count()) === 0);
    check('no script error', errs.length === 0, errs.join(' | ')); await c.close();
  }
  if (ONLY.includes('first-day-words')) {
    console.log('== first-day-words'); sql(`delete from public.awam_ui_pref where user_id='c1111111-1111-4111-8111-111111111111'; insert into public.awam_ui_pref (user_id, extra) values ('c1111111-1111-4111-8111-111111111111', '{"onboarding":{"step":4,"done":true}}')`);
    const { c, p } = await open(b); const pages = (process.argv[4] || '').split(',').filter(Boolean);
    // words of the engine room, broken numbers, and the made-up companies of the sandbox
    const BAD = /\b(SQL|Rust|Tokio|Axum|WebTransport|HTTP\/\d|Supabase|Postgres\w*|RPC|endpoint|backend|server error|not wired|not installed yet|legacy|undefined|NaN|null|TODO|E\d{2,3})\b|-£0|-0\b|\[object|Data unavailable|Not available yet|Deal A|alpha\.test|beta\.test|client@shop/i;
    for (const u of pages) { errs = []; await go(p, u, 'main h1, main h2, [data-tool]'); await p.waitForTimeout(1500); const t = await main(p), m = BAD.exec(t); check(`${u} clean`, !m && errs.length === 0, (m ? `"${m[0]}" in: ${t.slice(Math.max(0, m.index - 80), m.index + 80)}` : '') + errs.join(' ')); }
    await c.close();
  }
  // his 13:03 word: a new person sees no made-up graph, no loading line that never ends, no number that is not his own
  if (ONLY.includes('first-day-quiet')) {
    console.log('== first-day-quiet'); sql(`delete from public.awam_ui_pref where user_id='c1111111-1111-4111-8111-111111111111'; insert into public.awam_ui_pref (user_id, extra) values ('c1111111-1111-4111-8111-111111111111', '{"onboarding":{"step":4,"done":true}}')`);
    const { c, p } = await open(b); const pages = (process.argv[4] || '').split(',').filter(Boolean);
    const look = () => p.evaluate(() => {
      const m = document.querySelector('main') || document.body, seen = e => { const r = e.getBoundingClientRect(), k = getComputedStyle(e); return r.width > 2 && r.height > 2 && k.visibility !== 'hidden' && +k.opacity > 0.02; };
      const loading = [...m.querySelectorAll('.animate-pulse,.animate-spin,[data-skeleton],[class*="skeleton" i],[class*="shimmer" i],[aria-busy="true"]')].filter(e => seen(e) && !e.closest('[aria-hidden="true"]')).map(e => (e.className.baseVal ?? e.className).toString().slice(0, 60));
      const words = /(^|\n)\s*(Loading|Checking|Please wait)[^\n]{0,40}(\u2026|\.\.\.)/.exec(m.innerText || ''); if (words) loading.push('words: ' + words[0].trim());
      const graphs = [...m.querySelectorAll('.recharts-surface,svg')].filter(e => { const r = e.getBoundingClientRect(); return seen(e) && r.width > 140 && (e.matches('.recharts-surface') || [...e.querySelectorAll('polyline,path')].some(x => ((x.getAttribute('points') || x.getAttribute('d') || '').match(/[\d.]+[ ,]+[\d.]+/g) || []).length > 8)); }).map(e => (e.getAttribute('class') || 'svg').slice(0, 50));
      const nums = [...m.querySelectorAll('*')].filter(e => !e.children.length && seen(e)).map(e => [e.textContent.trim(), (e.parentElement?.innerText || '').replace(/\s+/g, ' ').slice(0, 60)]).filter(([t]) => /^[\u00a3$\u20ac]?-?\d[\d,.]*\s?(%|h|d|min|ms|MB|GB|KB)?$/.test(t) && !/^[\u00a3$\u20ac]?0([.,]0+)?\s?(%|h|d|min|ms|MB|GB|KB)?$/.test(t));
      return { loading: [...new Set(loading)], graphs, nums };
    });
    for (const u of pages) { errs = []; await go(p, u, 'main h1, main h2, [data-tool]'); let r; for (let i = 0; i < 10; i++) { await p.waitForTimeout(1000); r = await look(); if (!r.loading.length && i > 0) break; }
      check(`${u} quiet`, !r.loading.length && !r.graphs.length, JSON.stringify({ loading: r.loading, graphs: r.graphs })); if (r.nums.length) console.log('  numbers on', u, '::', r.nums.slice(0, 14).map(x => x.join(' <- ')).join(' | ').slice(0, 700)); }
    await c.close();
  }
  // his 13:03 word: the screens fill only from the person's own work, and exactly by it
  if (ONLY.includes('first-day-real')) {
    console.log('== first-day-real'); const U = 'c1111111-1111-4111-8111-111111111111'; errs = [];
    sql(`delete from public.crm_activities where org_id='${ORG}'; delete from public.crm_deals where org_id='${ORG}'; delete from public.crm_leads where org_id='${ORG}'; delete from public.awam_ui_pref where user_id='${U}'; insert into public.awam_ui_pref (user_id, extra) values ('${U}', '{"onboarding":{"step":2,"done":false}}')`);
    const { c, p } = await open(b); const T = 'Harbour contract 7391';
    const pages = ['/app/crm', '/app/crm/pipeline', '/app/crm/tool/numbers', '/app/crm/tool/timeline'];
    for (const u of pages) { await go(p, u, 'main h1, main h2, [data-tool]'); await p.waitForTimeout(1500); check(`before any work ${u} has no deal`, !(await main(p)).includes(T)); }
    await go(p, '/app', '[data-first-run]'); const w = p.locator('[data-first-run]'); await w.getByLabel('Deal title').fill(T); await w.getByRole('button', { name: 'Open deal', exact: true }).click(); await p.waitForTimeout(1500);
    const n = () => sql(`select count(*) from public.crm_deals where org_id='${ORG}'`); check('one press made one deal in the database', n() === '1', n());
    await go(p, '/app/crm/pipeline', 'main h1, main h2'); await p.getByText(T).first().waitFor({ timeout: 9000 }).catch(() => {}); check('the board shows exactly that deal', (await p.getByText(T).count()) >= 1, await main(p));
    await go(p, '/app/crm/tool/timeline', '[data-tool]'); await p.waitForTimeout(1500);
    const other = await fetch(`${ENG}/rpc/crm.board`, { method: 'POST', headers: { 'content-type': 'application/json', authorization: 'Bearer ' + (process.env.OTHER || 'beta-owner') }, body: '{"input":{}}' }).then(r => r.text()); check('another company never sees it', !other.includes(T), other);
    sql(`delete from public.crm_activities where org_id='${ORG}'; delete from public.crm_deals where org_id='${ORG}'`); await go(p, '/app/crm/pipeline', 'main h1, main h2'); await p.waitForTimeout(1800); check('when the deal is gone the board is empty again', !(await main(p)).includes(T), await main(p));
    check('no script error', errs.length === 0, errs.join(' | ')); await c.close();
  }
  console.log(`${ok} passed, ${bad} failed`); await b.close(); process.exit(bad ? 1 : 0);
})().catch(e => { console.log('FAIL the run stopped:', e.message.slice(0, 500)); process.exit(1); });
