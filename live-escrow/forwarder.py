import http.server, urllib.request, urllib.error, json, time
RPC="https://gnoland-onyx-rpc.hazennetworksolutions.com"
def fetch(req):
    last=None
    for i in range(5):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.status, r.read()
        except urllib.error.HTTPError as e:
            return e.code, e.read()
        except Exception as e:
            last=e; time.sleep(1.5)
            # rebuild request (body consumed)
            req=urllib.request.Request(req.full_url, data=req.data, headers=dict(req.headers))
    return 200, json.dumps({"jsonrpc":"2.0","id":"","error":{"code":-1,"message":str(last)}}).encode()
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def _reply(self,code,data):
        self.send_response(code); self.send_header("Content-Type","application/json"); self.send_header("Content-Length",str(len(data))); self.end_headers(); self.wfile.write(data)
    def do_POST(self):
        body=self.rfile.read(int(self.headers.get('Content-Length',0)))
        # never retry broadcasts: a dropped connection may still have landed
        try: method=json.loads(body).get("method","")
        except Exception: method=""
        req=urllib.request.Request(RPC, data=body, headers={"Content-Type":"application/json","User-Agent":"Mozilla/5.0","Accept":"application/json"})
        if method.startswith("broadcast"):
            try:
                with urllib.request.urlopen(req, timeout=60) as r: code,data=r.status,r.read()
            except urllib.error.HTTPError as e: code,data=e.code,e.read()
            except Exception as e: code,data=200,json.dumps({"jsonrpc":"2.0","id":"","error":{"code":-1,"message":str(e)}}).encode()
        else:
            code,data=fetch(req)
        self._reply(code,data)
    def do_GET(self):
        code,data=fetch(urllib.request.Request(RPC+self.path, headers={"User-Agent":"Mozilla/5.0","Accept":"application/json"}))
        self._reply(code,data)
http.server.ThreadingHTTPServer(("127.0.0.1",26658),H).serve_forever()
