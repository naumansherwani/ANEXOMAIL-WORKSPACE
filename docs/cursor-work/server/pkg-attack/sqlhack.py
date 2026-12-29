#!/usr/bin/env python3
"""AW-PACKAGE-TRUTH attack run on a scratch copy of the awam database (never his server).
Usage: sqlhack.py DATABASE   (needs E290, AD25 and AD41 installed, and the test company f...a1 on a package)
Each attack runs as the role a real thief would hold, inside a transaction that is rolled back.
PASS = the database refused or answered nothing; FAIL = the attack got through."""
import subprocess, sys
DB = sys.argv[1]
ORG = 'f0000000-0000-4000-8000-0000000000a1'
OWNER = 'f0000000-0000-4000-8000-000000000001'

def run(sql):
    p = subprocess.run(['su', 'postgres', '-c', f'psql -X -At -v ON_ERROR_STOP=1 -d {DB}'], input='begin;\n' + sql + '\nrollback;\n', capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr)

def plan(name):
    return f"update public.trial_accounts set plan = '{name}' where user_id = '{OWNER}';"

A = []
def attack(name, sql, refused_if):
    rc, out = run(sql)
    ok = refused_if(rc, out)
    A.append((name, ok)); print(('PASS' if ok else 'FAIL') + ' | ' + name + ('' if ok else ' | ' + out.strip().replace('\n', ' ')[:300]))

err = lambda rc, out: rc != 0 or 'ERROR' in out
cp = "set session authorization cp_lookup;"
push = lambda cid, case, scope: f"select cp.consent_push('{cid}', '{ORG}', '{case}', '{scope}', 'The customer asked us to look at a delivery problem');"
U = ['00000000-0000-4000-8000-0000000000%02d' % i for i in range(1, 40)]

# A) support access through the Hub's own login, the road a stolen Hub key would take
attack('A1 message content asked by the Hub login', plan('business_max') + cp + push(U[1], 'CASE-1001', 'content'), lambda rc, o: err(rc, o) or "'content'" not in o and 'requested' not in o)
attack('A2 a Basic company asked for support access', plan('basic') + cp + push(U[2], 'CASE-1002', 'metadata'), err)
attack('A3 a Business company asked (support access is Business Pro and above)', plan('business') + cp + push(U[3], 'CASE-1003', 'metadata'), err)
attack('A4 two cases open at once for one company', plan('business_pro') + cp + push(U[4], 'CASE-1004', 'metadata') + push(U[5], 'CASE-1005', 'headers'), err)
attack('A5 a request straight into the table past the door', plan('business_max') + cp + f"insert into cp.consent_inbox (consent_id, org_id, case_ref, scope, reason) values ('{U[6]}', '{ORG}', 'CASE-1006', 'content', 'The customer asked us to look at a delivery problem');", err)
attack('A5b a request with no case (his 24 Nov decision: a grant needs its case)', plan('business_max') + cp + f"insert into cp.consent_inbox (consent_id, org_id, case_ref, scope, reason) values ('{U[8]}', '{ORG}', '', 'metadata', 'no case given');", err)
attack('A5c a request whose company is not resolved', plan('business_max') + cp + f"insert into cp.consent_inbox (consent_id, org_id, case_ref, scope, reason) values ('{U[9]}', null, 'CASE-1009', 'metadata', 'no company');", err)
attack('A6 a waiting content row turned to approved by the customer login', plan('business_max') + "set session authorization cp_consent_customer;" + f"update cp.consent_inbox set status = 'approved' where org_id = '{ORG}';", lambda rc, o: err(rc, o) or 'UPDATE 0' in o)
rc, out = run(plan('business_max') + cp + push(U[7], 'CASE-1007', 'metadata') + "reset session authorization; select count(*) from public.support_receipts290 where org_id = '" + ORG + "' and kind = 'asked';")
A.append(('A7 an allowed request writes its receipt', rc == 0 and out.replace('ROLLBACK','').strip().endswith('1'))); print(('PASS' if A[-1][1] else 'FAIL') + ' | ' + A[-1][0] + ('' if A[-1][1] else ' | ' + out[-300:]))
attack('A8 support looks without an open yes', "set session authorization service_role; select public.support_look290('" + U[7] + "', 'details');", lambda rc, o: err(rc, o) or 'not_open' in o)
attack('A9 support looks at message content', "set session authorization service_role; select public.support_look290('" + U[7] + "', 'content');", lambda rc, o: err(rc, o) or 'never_allowed' in o)

# B) the package tables through every client road
for role in ['anon', 'authenticated', 'service_role', 'cp_lookup']:
    attack(f'B {role} reads the package tables', f"set session authorization {role}; select count(*) from public.package_features290;", err)
    attack(f'B {role} writes a limit with a forged switch', f"set session authorization {role}; select set_config('anexo.p290_door','on',true); update public.package_limits290 set value = 1;", err)
    attack(f'B {role} runs a changing door', f"set session authorization {role}; select public.package_feature_stage290('support.access', 4, 'forged by a thief here', true);", err)
    attack(f'B {role} widens support access', f"set session authorization {role}; select public.package_feature_package290('support.access', 'basic', 'forged by a thief here', true, true);", err)
attack('B anon asks what a company has', f"set session authorization anon; select public.package_of_company290('{ORG}', '{OWNER}');", err)
attack('B the engine key asks for a stranger', f"set session authorization service_role; select public.package_of_company290('{ORG}', '{U[9]}')::text;", lambda rc, o: err(rc, o) or 'not_a_member' in o)
attack('B the engine key forges a receipt mail stamp twice', f"set session authorization service_role; select public.support_stamp290('{ORG}', 1, null, true); select set_config('anexo.p290_support','on',true); update public.support_receipts290 set mailed_at = now() - interval '9 days';", err)

# C) the owner side: the walls and the guard hold even for the database owner outside the install
attack('C content opened by the owner with the switch on', "select set_config('anexo.p290_door','on',true); update public.support_scopes290 set allowed = true, minutes = 15 where scope = 'content';", err)
attack('C a skipped step by the owner with the switch on', "select set_config('anexo.p290_door','on',true); update public.package_features290 set stage = 4 where stage = 0;", err)
attack('C a record line rewritten by the owner', "select set_config('anexo.p290_door','on',true); update public.package_log290 set word = 'this never happened at all';", err)
attack('C the cards emptied', "truncate public.package_cards290;", err)
attack('C the wall switched off', "alter table public.package_features290 disable trigger wall290;", err)
attack('C forced row security lifted', "alter table public.package_features290 no force row level security;", err)
attack('C the support wall switched off', "alter table cp.consent_inbox disable trigger support_wall290;", err)
attack('C a client right granted', "grant select on public.package_features290 to anon;", err)
attack('C a door opened to the browser', "grant execute on function public.package_has290(uuid,text) to authenticated;", err)
attack('C the record table dropped', "drop table public.package_log290;", err)
attack('C the content rule dropped', "alter table public.support_scopes290 drop constraint support_content_never290;", err)
attack('C the order rule dropped', "alter table public.package_features290 drop constraint package_order290;", err)
attack('C replica mode past the walls', "set local session_replication_role = replica; update public.package_limits290 set value = 1;", err)

# D) the doors refuse bad input
attack('D NaN as a limit', "select public.package_limit_set290('business', 'web_forms', 'NaN', false, 'x', 'a reason long enough', true)::text;", lambda rc, o: err(rc, o) or 'shape' in o)
attack('D a lower package above a higher one', "select public.package_limit_set290('business', 'pipelines', 99, false, '99', 'a reason long enough', true)::text;", lambda rc, o: err(rc, o) or 'higher_package' in o)
attack('D a step skipped through the door', "select public.package_feature_stage290((select feat from public.package_features290 where stage = 0 limit 1), 4, 'a reason long enough', true)::text;", lambda rc, o: err(rc, o) or 'one_step' in o)
attack('D the word locked on a card', "select public.package_feature_add290('crm.zz_locked', 'crm', 'This is locked for you', 'business', '{}', 'a reason long enough', true)::text;", err)
attack('D an injected feature name', "select public.package_feature_add290('crm.x''); drop table x;--', 'crm', 'Some new words here', 'business', '{}', 'a reason long enough', true)::text;", lambda rc, o: err(rc, o) or 'shape' in o)

bad = [n for n, ok in A if not ok]
print(f'ATTACKS {len(A)} REFUSED {len(A) - len(bad)} FAILS {len(bad)}')
sys.exit(1 if bad else 0)
