#!/usr/bin/env bash
# ANEXOMAIL AWAM, BL-AWAM-BASE step BASE-19 (13 Dec 2026, his 20:37 word: BUSINESS ACCOUNT KO BHI DEKHO).
# What does EACH package's account get told by the live doors its screens ask after sign-in: the company name and
# domain line of the dashboard, the Domains page, the Organisation overview, the billing card. Is the word axonetis
# anywhere in those answers?
# READ ONLY for the product: no password, nothing of the account is changed. It opens one server-side session per
# account the same way max-account.sh and login-probe.sh do (admin sign-in link), asks the doors and prints only the
# HTTP code and the company, domain, plan and count fields. Never a token, key, password or another person's address.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/account-screen-look.sh) 2>&1 | tail -70
set -uo pipefail
SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"
command -v curl >/dev/null && command -v python3 >/dev/null || { echo "FAIL: curl ya python3 nahi"; exit 2; }
envv(){ for f in /opt/anexomail/.env "$SYNC_ENV"; do [ -r "$f" ] && grep -m1 -E "^$1=" "$f" | cut -d= -f2- | sed -e "s/^[\"']//" -e "s/[\"']$//"; done | head -1; }
URL="$(envv SUPABASE4_URL)"; [ -n "$URL" ] || URL="$(envv SUPABASE_URL)"
KEY="$(envv SUPABASE4_SERVICE_ROLE_KEY)"; [ -n "$KEY" ] || KEY="$(envv SUPABASE_SERVICE_ROLE_KEY)"
[ -n "$URL" ] && [ -n "$KEY" ] || { echo "FAIL: service key nahi mili"; exit 2; }
URL="${URL%/}"; RUST="${RUST:-http://127.0.0.1:3200}"
ACCTS="${ACCTS:-basic.buyer pro.buyer business.buyer bpro.buyer business.premium.test business.max.test}"
DOORS="dashboard.summary mail.domains.list org.overview billing.subscription"
NEEDLE="${NEEDLE:-axonetis}"
HITS=0
for a in $ACCTS; do
  case "$a" in *[!a-z0-9.]*) echo "$a: bad name, skipped"; continue;; esac
  em="$a@anexomail.com"
  LINK="$(curl -s -m 20 -H "apikey: $KEY" -H "authorization: Bearer $KEY" -H 'content-type: application/json' -d "{\"type\":\"magiclink\",\"email\":\"$em\"}" "$URL/auth/v1/admin/generate_link")"
  HASH="$(printf '%s' "$LINK" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("hashed_token",""))
except Exception: print("")')"
  [ -n "$HASH" ] || { echo "== $a: account not found (no sign-in link)"; continue; }
  SESS="$(curl -s -m 20 -H "apikey: $KEY" -H 'content-type: application/json' -d "{\"type\":\"magiclink\",\"token_hash\":\"$HASH\"}" "$URL/auth/v1/verify")"
  TOK="$(printf '%s' "$SESS" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("access_token",""))
except Exception: print("")')"
  [ -n "$TOK" ] || { echo "== $a: no session"; continue; }
  echo "== $a"
  for d in $DOORS; do
    R="$(curl -s -m 25 -w '\n%{http_code}' -X POST "$RUST/rpc/$d" -H "authorization: Bearer $TOK" -H 'content-type: application/json' -d '{"input":{}}')"
    printf '%s' "$R" | python3 -c '
import sys,json,re
door,needle,me=sys.argv[1],sys.argv[2].lower(),sys.argv[3]
raw=sys.stdin.read(); body,_,code=raw.rpartition("\n")
hit = needle in body.lower()
want=("domain","verified","company","organisation","organization","org_name","workspace","display_name","plan","seats","members","users","user_cap","storage","price","state","status","error","code")
bad=("token","secret","key","hash","password","cookie","sig","mac")
out=[]
def clean(v):
    s=str(v)
    s=re.sub(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+", lambda m: m.group(0) if m.group(0).lower()==me else "<address>", s)
    return s[:60]
def walk(o,dep,pre):
    if isinstance(o,dict):
        for k,v in o.items():
            kl=k.lower()
            if any(b in kl for b in bad): continue
            if isinstance(v,(str,int,float,bool)) or v is None:
                if any(w in kl for w in want): out.append("%s%s=%s"%(pre,k,clean(v)))
            elif dep<3: walk(v,dep+1,pre+k+".")
    elif isinstance(o,list):
        out.append("%s[%d rows]"%(pre,len(o)))
        for i,x in enumerate(o[:3]): walk(x,dep+1,pre+str(i)+".")
try: walk(json.loads(body),0,"")
except Exception: out.append("answer is not JSON: "+body[:60].replace("\n"," "))
print("   %s HTTP %s | %s names %s | %s"%(door,code,"!! ANSWER" if hit else "answer never",needle,", ".join(out[:16]) if out else "no company or domain field"))
sys.exit(3 if hit else 0)' "$d" "$NEEDLE" "$em"
    [ $? -eq 3 ] && HITS=1
  done
  unset TOK SESS LINK HASH
done
unset KEY
echo "== VERDICT"
if [ "$HITS" = "0" ]; then echo "CLEAN: no door answer of any account names '$NEEDLE'."; else echo "NOT CLEAN: a door answer names '$NEEDLE' (the !! lines above)."; fi
echo "DONE: no password, nothing of the accounts was changed"
