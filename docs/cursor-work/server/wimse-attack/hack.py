# K11.4 attack set against the live engine (see run.sh). Sandbox only.
import json,urllib.request,base64,sys,concurrent.futures as cf,subprocess,time
SP=sys.argv[1]; DB=sys.argv[2] if len(sys.argv)>2 else "e286e2e"
rows=[json.loads(l) for l in open(SP+"/hold.log")]
fresh=[x for x in rows if "workload-identity-token" in {k.lower() for k in x["headers"]} and x["path"].endswith("org.witness.feed")]
def H(h,name): return [k for k in h if k.lower()==name][0]
def send(r,body=None,hs=None,path=None,raw=False):
    req=urllib.request.Request("http://127.0.0.1:3200"+(path or r["path"]),data=(body if body is not None else r["body"]).encode(),headers=hs or r["headers"],method="POST")
    try:
        x=urllib.request.urlopen(req,timeout=30); return "200"
    except urllib.error.HTTPError as e:
        try: return f'{e.code} {json.loads(e.read())["error"]["code"]}'
        except Exception: return str(e.code)
    except Exception as e: return "ERR "+type(e).__name__
def sql(q):
    return subprocess.run(["su","postgres","-c","psql -X -At -d "+DB],input=q,capture_output=True,text=True).stdout.strip()
r=fresh[0]; h=r["headers"]; wk=H(h,"workload-identity-token"); si=H(h,"signature-input"); sg=H(h,"signature")
def mod(**kw):
    d=dict(h); d.update(kw); return d
out=[]
def T(name,got,want):
    ok = got.startswith(want) if isinstance(want,str) else want(got)
    out.append((name,got,"PASS" if ok else "FAIL")); print(("PASS" if ok else "FAIL"),"|",name,"|",got)
# --- identity attacks
T("H1 stolen identity used under another witness name", send(r,hs=mod(**{H(h,"x-witness"):"org-witness-a.anexomail.com"})), "401 wimse_workload")
T("H2 the same signed request aimed at another door", send(r,path="/rpc/org.witness.cosign"), "401 wimse_signature")
hd,pl,sgn=h[wk].split(".")
pad=lambda s: s+"="*(-len(s)%4)
claims=json.loads(base64.urlsafe_b64decode(pad(pl))); claims["sub"]="wimse://anexomail.com/awam-engine"
forged=hd+"."+base64.urlsafe_b64encode(json.dumps(claims,separators=(",",":")).encode()).decode().rstrip("=")+"."+sgn
T("H3 identity token with the name changed to the engine", send(r,hs=mod(**{wk:forged})), "401 wimse_token")
none=base64.urlsafe_b64encode(b'{"alg":"none","typ":"wit+jwt"}').decode().rstrip("=")+"."+pl+"."
T("H4 identity token with alg none and no signature", send(r,hs=mod(**{wk:none})), "401 wimse_token")
claims2=json.loads(base64.urlsafe_b64decode(pad(pl))); claims2["exp"]=claims2["exp"]+10**7
T("H5 identity token made to live for months", send(r,hs=mod(**{wk:hd+"."+base64.urlsafe_b64encode(json.dumps(claims2,separators=(",",":")).encode()).decode().rstrip("=")+"."+sgn})), "401 wimse_token")
# --- signature tricks
first=h[si].split(", pq=")[0].split("=",1)[1]
T("H6 a second signature with the same tag under another label", send(r,hs=mod(**{si:h[si]+", evil="+first, sg:h[sg]+", evil=:AAAA:"})), "401 wimse_two_tagged")
T("H7 algorithm downgrade parameter added (alg)", send(r,hs=mod(**{si:h[si].replace(';tag="wimse-workload-to-workload"',';tag="wimse-workload-to-workload";alg="none"')})), "401 wimse_signature")
T("H8 audience changed to another program", send(r,hs=mod(**{si:h[si].replace("awam-engine","polar-engine")})), "401 wimse_audience")
T("H9 expiry stretched to one day", send(r,hs=mod(**{si:h[si].replace(";expires=",";expires=9")})), "401 wimse_signature")
parts=h[sg].split(", pq=")
T("H10 the two signatures swapped", send(r,hs=mod(**{sg:"wimse="+parts[1]+", pq="+parts[0].split("=",1)[1]})), "401 wimse_")
T("H11 content type changed", send(r,hs=mod(**{H(h,"content-type"):"text/plain"})), "401 wimse_content_type")
T("H12 query string added to the signed path", send(r,path=r["path"]+"?admin=1"), "401 wimse_signature")
T("H13 signature header of 300 KB", send(r,hs=mod(**{sg:h[sg]+", x=:"+"A"*300000+":"})), lambda g: g.startswith("401") or g.startswith("431") or g.startswith("ERR") or g.startswith("400"))
T("H14 body of 2 MB with a real identity", send(r,body='{"input":{"x":"'+"A"*2_000_000+'"}}'), lambda g: g.startswith("401") or g.startswith("413"))
T("H15 SQL text in the witness name", send(r,hs=mod(**{H(h,"x-witness"):"x' or '1'='1"})), "401")
T("H16 forged proven mark sent twice", send(r,hs={"content-type":"application/json","x-witness":"w-e2e.anexomail.com","x-wimse-proven":"w-e2e.anexomail.com|"+"a"*64}), "401")
T("H23 a wire profile nobody knows (a later draft name)", send(r,hs=mod(**{"x-wimse-profile":"wimse-v9"})), "401 wimse_signature_input")
# --- the race: the SAME genuine request 40 times at once: exactly one may pass
with cf.ThreadPoolExecutor(40) as ex: res=list(ex.map(lambda i: send(r), range(40)))
T("H17 one genuine request fired 40 times at once", f'{res.count("200")} passed, {sum(1 for x in res if "wimse_replay" in x)} refused as replay', "1 passed, 39 refused")
# --- revocation live
r2=fresh[1]; jti=json.loads(base64.urlsafe_b64decode(pad(r2["headers"][H(r2["headers"],"workload-identity-token")].split(".")[1])))["jti"]
sql(f"select public.wimse_revoke286('{jti}','hack test',false);")
T("H18 a withdrawn identity with a perfect signature", send(r2), "401 wimse_revoked")
# --- flood: 150 bad requests; the record must stay capped and the engine alive
r3=fresh[2]
before=int(sql("select count(*) from wimse_proofs286 where outcome<>'ok'"))
with cf.ThreadPoolExecutor(30) as ex: fl=list(ex.map(lambda i: send(r3,body='{"x":%d}'%i), range(150)))
after=int(sql("select count(*) from wimse_proofs286 where outcome<>'ok'"))
T("H19 flood of 150 changed requests", f'all refused={all(x.startswith("401") for x in fl)}, new record lines={after-before}', lambda g: "all refused=True" in g and (after-before)<=60)
# --- a STOLEN ISSUER KEY: a perfect identity signed with the real issuer private key, but never issued through the registry
def stolen():
    from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
    k=Ed25519PrivateKey.from_private_bytes(bytes.fromhex(open(SP+"/wimse/mesh-issuer/ed.seed").read().strip()))
    hh,pp,_=fresh[2]["headers"][H(fresh[2]["headers"],"workload-identity-token")].split(".")
    c=json.loads(base64.urlsafe_b64decode(pad(pp))); c["jti"]="stolen0123456789abcdefgh"
    b=lambda x: base64.urlsafe_b64encode(x).decode().rstrip("=")
    body=hh+"."+b(json.dumps(c,separators=(",",":")).encode())
    return body+"."+b(k.sign(body.encode()))
T("H21 a perfect identity made with the STOLEN issuer key", send(fresh[2],hs=dict(fresh[2]["headers"],**{H(fresh[2]["headers"],"workload-identity-token"):stolen()})), "401 wimse_revoked")
# --- outsiders (through the proxy) flood the identity door: they get nothing and use none of the brake the real witnesses need
def outside(i, extra=True):
    hs={"content-type":"application/json","x-witness":"w-e2e.anexomail.com"}
    if extra: hs["x-forwarded-for"]="203.0.113.%d"%(i%250)
    req=urllib.request.Request("http://127.0.0.1:3200/rpc/wimse.wit",data=b'{"input":{}}',headers=hs,method="POST")
    try: urllib.request.urlopen(req,timeout=30); return 200
    except urllib.error.HTTPError as e: return e.code
with cf.ThreadPoolExecutor(20) as ex: od=list(ex.map(outside, range(200)))
T("H22 200 identity requests from the internet, then a local one", f'outside denied={od.count(401)}, local after it={outside(0,False)}', "outside denied=200, local after it=401")
# --- identity door brute force
def wit(i):
    req=urllib.request.Request("http://127.0.0.1:3200/rpc/wimse.wit",data=json.dumps({"input":{"ed_pub":"00"*32,"pq_pub":"00"*1952,"created":int(time.time()),"nonce":"n"*22,"ed_sig":"00"*64,"pq_sig":"00"*3309}}).encode(),headers={"content-type":"application/json","x-witness":"w-e2e.anexomail.com"},method="POST")
    try: urllib.request.urlopen(req,timeout=30); return 200
    except urllib.error.HTTPError as e: return e.code
with cf.ThreadPoolExecutor(20) as ex: br=list(ex.map(wit, range(80)))
T("H20 80 forged identity requests", f'issued={br.count(200)}, slowed={br.count(429)}, denied={br.count(401)}', lambda g: g.startswith("issued=0") and br.count(429)>=40)
print("ledger verifies:", sql("select public.wimse_verify286()->>'ok'"), "| drift:", sql("select count(*) from wimse_drift286()"), "| engine alive:", send({"path":"/rpc/health","body":"{}","headers":{"content-type":"application/json"}}))
print("FAILS:", [o[0] for o in out if o[2]=="FAIL"])
