"""Attacks on the commit receipt itself: python3 docs/cursor-work/server/commit_receipt_test.py"""
import copy, importlib.util, os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../.."))
sp = importlib.util.spec_from_file_location("cr", "docs/cursor-work/server/commit-receipt.py"); cr = importlib.util.module_from_spec(sp); sp.loader.exec_module(cr)
F = {"a.rs": "// uses tls thirteen\nfn real_tls_road() {}\n"}
GOOD = {"plan": "x" * 50, "checklist": ["CLAUDE.md"], "web_search": {"pages": ["https://a.b"]}, "technology": [{"name": "t", "file": "a.rs", "code": "fn real_tls_road"}],
        "demo": {"none_because": "the look does not change at all"}, "attacks": [{"tried": "a long real attack %d" % i, "result": "refused at once"} for i in range(3)], "files": {"a.rs": "h1"}}
def run(change, old=None):
    r = copy.deepcopy(GOOD); change(r); return cr.check(r, list(F), old or {}, read=F.get, sha=lambda f: "h1")
assert run(lambda r: None) == []
for name, ch, old in [
    ("no plan", lambda r: r.pop("plan"), None), ("a checklist that is not there", lambda r: r.update(checklist=["no/such.md"]), None),
    ("no web search and no reason", lambda r: r.update(web_search={}), None), ("technology only in a comment", lambda r: r["technology"][0].update(code="uses tls thirteen"), None),
    ("technology in a file of another commit", lambda r: r["technology"][0].update(file="z.rs"), None), ("two attacks", lambda r: r["attacks"].pop(), None),
    ("an attack that succeeded", lambda r: r["attacks"][0].update(result="it passed through"), None), ("the attacks of the last commit again", lambda r: None, GOOD),
    ("code changed after the receipt", lambda r: r.update(files={"a.rs": "h0"}), None), ("no demo word", lambda r: r.pop("demo"), None)]:
    assert run(ch, old), name + " was let through"
print("commit receipt: 10 attacks refused, the true receipt passes")
