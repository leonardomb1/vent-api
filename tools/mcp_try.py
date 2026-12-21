"""Asks a vent's MCP server the four tools as an agent would and prints each
answer's size: mcp_try.py BASE_URL KEYFILE."""
import json
import sys
import urllib.request

base, key = sys.argv[1], open(sys.argv[2]).read().strip()


def ask(method, params=None):
    body = json.dumps({"jsonrpc": "2.0", "id": 1, "method": method, "params": params or {}}).encode()
    req = urllib.request.Request(base + "/mcp", body, {"Authorization": "Bearer " + key, "Content-Type": "application/json", "User-Agent": "curl/8"})
    raw = urllib.request.urlopen(req, timeout=60).read().decode()
    return len(raw), json.loads(raw)["result"]


n, r = ask("tools/list")
print("tools/list", n, "bytes", [t["name"] for t in r["tools"]])
for name, args in [
    ("find", {}),
    ("find", {"words": "fund quotes"}),
    ("describe", {"names": ["funds/[cnpj]/quotes", "cvm_fund_quotes"]}),
    ("run", {"name": "funds/[cnpj]/quotes", "params": {"cnpj": "07593972000186"}, "limit": 2}),
    ("run", {"name": "funds/07593972000186/quotes", "limit": 1}),
    ("sql", {"sql": "SELECT * FROM ptax ORDER BY date DESC LIMIT 100"}),
    ("sql", {"sql": "SELECT * FROM cvm_fund_classes LIMIT 100"}),
    ("sql", {"sql": "SELECT currency, date FROM ptax WHERE currency = $c", "params": {"c": "USD"}, "limit": 2}),
    ("sql", {"sql": "SELECT * FROM 'x.csv'"}),
]:
    n, r = ask("tools/call", {"name": name, "arguments": args})
    print(f"\n{name} {json.dumps(args)[:90]} -> {n} bytes, isError {r['isError']}\n  {r['content'][0]['text'][:330]}")
