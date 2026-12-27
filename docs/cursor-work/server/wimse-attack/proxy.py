import sys,json,urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
MODE=sys.argv[2]; LOG=sys.argv[3]
class H(BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_POST(self):
        body=self.rfile.read(int(self.headers.get("content-length","0")))
        hs={k:v for k,v in self.headers.items() if k.lower() not in("host","content-length")}
        with open(LOG,"a") as f: f.write(json.dumps({"path":self.path,"headers":hs,"body":body.decode()})+"\n")
        if MODE=="404":
            d=b'{"error":{"code":"not_found"}}'; self.send_response(404); self.send_header("content-type","application/json"); self.send_header("content-length",str(len(d))); self.end_headers(); self.wfile.write(d); return
        if MODE=="hold" and not self.path.endswith("wimse.wit"):
            d=b'{"error":{"code":"held"}}'; self.send_response(503); self.send_header("content-type","application/json"); self.send_header("content-length",str(len(d))); self.end_headers(); self.wfile.write(d); return
        req=urllib.request.Request("http://127.0.0.1:3200"+self.path,data=body,headers=hs,method="POST")
        try: r=urllib.request.urlopen(req,timeout=20); code=r.status
        except urllib.error.HTTPError as e: r=e; code=e.code
        d=r.read()
        if MODE=="tamper" and b"heads" in d: d=d.replace(b'"heads"',b'"hEads"')
        self.send_response(code)
        for k,v in r.headers.items():
            if k.lower() not in("transfer-encoding","content-length","connection"): self.send_header(k,v)
        self.send_header("content-length",str(len(d))); self.end_headers(); self.wfile.write(d)
ThreadingHTTPServer(("127.0.0.1",int(sys.argv[1])),H).serve_forever()
