// SANDBOX ONLY: the real screens, pressed, against the real engine and a scratch database. A silent page is a FAIL: every check names what must be seen or stored.
const { chromium } = require('playwright'); const { execFileSync } = require('child_process');
const DB = process.argv[2], SITE = process.argv[3] || 'http://127.0.0.1:5199', ENG = 'http://127.0.0.1:3200';
const sql = q => execFileSync('runuser', ['-u', 'postgres', '--', 'psql', '-X', '-At', '-d', DB, '-c', q]).toString().trim();
const O = "'a0000000-0000-4000-8000-0000000000a1'"; let ok = 0, bad = 0, down = false;
const check = (name, cond, got = '') => { if (cond) { ok++; console.log('PASS', name); } else { bad++; console.log('FAIL', name, '| got:', String(got).slice(0, 300)); } };
(async () => {
  const b = await chromium.launch({ args: ['--no-proxy-server'] }); const c = await b.newContext({ viewport: { width: 1280, height: 900 } }); const p = await c.newPage();
  await p.addInitScript(() => { localStorage.setItem('anexo.session.token', 'alpha-owner'); localStorage.setItem('e2e.plan', 'business_max'); });
  const errs = []; p.on('pageerror', e => errs.push(e.message.slice(0, 160))); await p.route(/fonts\./, r => r.fulfill({ status: 200, contentType: 'text/css', body: '' }));
  await p.route('**/rpc/**', async r => { if (down) return r.abort('internetdisconnected'); const q = r.request(), u = new URL(q.url()); try { const x = await fetch(ENG + u.pathname + u.search, { method: q.method(), headers: { 'content-type': 'application/json', authorization: q.headers().authorization || '', 'x-forwarded-for': '203.0.113.' + (1 + Math.floor(Math.random() * 200)) }, body: q.postData() || undefined }); await r.fulfill({ status: x.status, contentType: 'application/json', body: await x.text() }); } catch { await r.abort().catch(() => {}); } });
  const T = () => p.locator('[data-tool]');
  const go = async (u) => { await p.goto(SITE + u, { waitUntil: 'domcontentloaded' }); await T().waitFor({ timeout: 20000 }); await p.waitForTimeout(1200); };
  const L = (l) => T().getByLabel(l).first(), press = async (n) => { await T().getByRole('button', { name: n, exact: true }).first().click(); await p.waitForTimeout(900); };
  const text = () => T().innerText();

  await go('/app/crm/tool/cases'); await press('New case'); await L("Client's email").fill('client@shop.test'); await L('Subject').fill('Door will not open');
  const chip = await T().getByRole('button', { name: 'seller@alpha.test', exact: true }).count(); check('cases: company people are offered', chip > 0, await text());
  await press('seller@alpha.test'); check('cases: a tap fills the owner', (await L("Owner's email").inputValue()) === 'seller@alpha.test'); await L('What it is about').fill('Since Monday.'); await press('Open case');
  check('cases: stored with that owner', sql(`select count(*) from public.crm_tickets291 where org_id=${O} and subject='Door will not open' and owner='seller@alpha.test'`) === '1', await text());
  check('cases: the case is listed', (await text()).includes('Door will not open'), await text());

  await go('/app/crm/tool/teams'); await press('New team'); await L('Name').fill('North team'); await press('seller@alpha.test'); await press('owner@alpha.test'); await press('Save');
  check('teams: two people stored', sql(`select cardinality(people) from public.crm_groups291 where org_id=${O} and name='North team'`) === '2', await text());
  await L('Address, for example sales@').fill('sales@alpha.test'); await T().locator('label').filter({ hasText: /^Team/ }).locator('select').first().selectOption({ label: 'North team' }); await press('Share it');
  check('teams: the mailbox is shared with the team', sql(`select count(*) from public.crm_inbox291 where org_id=${O} and address='sales@alpha.test' and group_id is not null`) === '1', await text());

  await go('/app/crm/tool/shared-inbox'); check('shared inbox: the waiting mail is shown with no owner', (await text()).includes('Price question from a client') && (await text()).includes('nobody yet'), await text());
  await T().getByLabel('Give to, email').first().fill('seller@alpha.test'); await T().locator('li').filter({ hasText: 'Price question' }).getByRole('button').first().click(); await p.waitForTimeout(1200);
  check('shared inbox: owner stored', sql(`select owner from public.crm_inbox_owners291 where org_id=${O} and thread_id='7e4d0000-0000-4000-8000-000000000001'`) === 'seller@alpha.test', await text());
  check('shared inbox: owner shown', (await text()).includes('owner seller@alpha.test'), await text());

  await go('/app/crm/tool/own-reports'); await press('New report'); await L('Name').fill('Deals by stage'); await press('owner@alpha.test'); await press('Save');
  check('reports: saved with the Monday address', sql(`select array_to_string(monday_to,',') from public.crm_reports291 where org_id=${O} and name='Deals by stage'`) === 'owner@alpha.test', await text());

  await go('/app/crm/tool/sequences'); await press('New sequence'); await L('Name').fill('Price page follow up'); await L('Starts when somebody opens').fill('https://www.shop.test/price_list-v2.html?utm=x');
  await L('Subject').fill('Hello'); await L('Text').fill('One short line.'); await press('Save');
  check('sequences: a pasted web address becomes the page', sql(`select start_page from public.crm_sequences291 where org_id=${O} and name='Price page follow up'`) === '/price_list-v2.html', await text());

  await go('/app/crm/tool/objects'); await press('New object'); await L('Name').fill('Vehicles'); await L('Field 1').fill('گاڑی'); await press('Add a field'); await L('Field 2').fill('گاڑی'); await press('Save');
  check('objects: two equal names get a plain warning', (await text()).includes('Two fields have the same name'), await text());
  await L('Field 2').fill('2024 price'); await press('Save');
  const keys = sql(`select string_agg(x->>'key', ',') from public.crm_objects292 o, jsonb_array_elements(o.fields) x where o.org_id=${O} and o.name='Vehicles'`);
  check('objects: Urdu and number names are stored', keys.split(',').length === 2 && new Set(keys.split(',')).size === 2, keys || await text());

  await go('/app/crm/tool/teams'); await L('Deal').selectOption({ index: 1 }); await L('From team').selectOption({ label: 'North team' }); await press('Give it');
  check('teams: the deal went to a person of the team', /^(seller|owner)@alpha\.test$/.test(sql(`select owner from public.crm_deals where org_id=${O} order by updated_at desc limit 1`)) && (await text()).includes('was told'), await text());

  await go('/app/crm/tool/timeline'); await L("Client's email").fill('client@shop.test'); await press('Show'); await c.setOffline(true); down = true;
  await L('Note').fill('Written on the train @seller@alpha.test'); await press('Add note'); await p.waitForTimeout(800);
  check('note offline: it waits on the device', (await text()).includes('1 note waits on this device'), await text());
  check('note offline: nothing is in the database yet', sql(`select count(*) from public.crm_notes291 where org_id=${O} and body like 'Written on the train%'`) === '0');
  down = false; await c.setOffline(false); await p.waitForTimeout(2500);
  check('note offline: sent by itself when online, once, with the colleague named', sql(`select count(*)||'|'||coalesce(max(array_to_string(mentions,',')),'') from public.crm_notes291 where org_id=${O} and body like 'Written on the train%'`) === '1|seller@alpha.test', await text());
  check('note offline: nothing waits any more', !(await text()).includes('waits on this device'), await text());

  sql(`update public.crm_deals set value=5000, probability=40, currency='GBP', stage='new' where id='d0000000-0000-4000-8000-0000000000d1'`);
  await go('/app/crm/tool/numbers');
  const want = sql(`select sum(d.value)::numeric(20,2)||'|'||sum(d.value*coalesce(d.probability,0)/100)::numeric(20,2) from public.crm_deals d where org_id=${O} and currency='GBP' and stage not in ('won','lost')`).split('|');
  const money = v => '£' + Number(v).toLocaleString('en-GB', { minimumFractionDigits: 2 });
  const t = await text(); check('numbers: open money equals the database', t.includes('Open, GBP') && t.includes(money(want[0])), money(want[0]) + ' / ' + t); check('numbers: weighted money equals the database', t.includes(money(want[1])), money(want[1]) + ' / ' + t);

  check('no script error on any page', errs.length === 0, errs.join(' | '));
  console.log(`${ok} passed, ${bad} failed`); await b.close(); process.exit(bad ? 1 : 0);
})().catch(e => { console.log('FAIL the run stopped:', e.message.slice(0, 500)); process.exit(1); });
