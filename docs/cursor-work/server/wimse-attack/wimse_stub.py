import json,subprocess,sys,re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
DB=sys.argv[1]; PORT=int(sys.argv[2])
OK=re.compile(r'^(wimse_[a-z_]+286|org_witness_[a-z_]+225|org_witness_feed225)$')
def lit(v):
    if v is None: return "null"
    if isinstance(v,bool): return "true" if v else "false"
    if isinstance(v,(int,float)): return str(v)
    if isinstance(v,(dict,list)): return "'"+json.dumps(v).replace("'","''")+"'::jsonb"
    return "'"+str(v).replace("'","''")+"'"
class H(BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def reply(self,code,out):
        d=out.encode(); self.send_response(code); self.send_header("content-type","application/json"); self.send_header("content-length",str(len(d))); self.end_headers(); self.wfile.write(d)
    def do_GET(self): self.reply(200,"[]")
    def do_POST(self):
        b=json.loads(self.rfile.read(int(self.headers.get("content-length","0"))) or b"{}")
        fn=self.path.split("?")[0].split("/")[-1]
        if not OK.match(fn):
            return self.reply(404,json.dumps({"code":"PGRST202","message":"Could not find the function public."+fn}))
        args=", ".join(f"{k} => {lit(v)}" for k,v in b.items())
        sql=f"set role service_role; select coalesce(to_jsonb(public.{fn}({args})),'null'::jsonb);"
        r=subprocess.run(["su","postgres","-c",f"psql -X -At -v ON_ERROR_STOP=1 -d {DB}"],input=sql,capture_output=True,text=True)
        with open(sys.argv[3],"a") as f: f.write(fn+" -> "+(r.stdout.strip().splitlines() or [r.stderr.strip()[:200]])[-1][:200]+"\n")
        if r.returncode!=0: return self.reply(400,json.dumps({"code":"XX","message":r.stderr.strip()[:200]}))
        self.reply(200,[l for l in r.stdout.splitlines() if l and l!="SET"][-1])
ThreadingHTTPServer(("127.0.0.1",PORT),H).serve_forever()
