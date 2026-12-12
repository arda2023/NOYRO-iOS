#!/bin/bash
# Test the app's signup and PKCE callback with a disposable local GoTrue + Mailpit.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p supabase/.build
work="$(mktemp -d "$PWD/supabase/.build/email.XXXXXXXX")"
project="noyro-mail-$(uuidgen | cut -c1-18 | tr '[:upper:]' '[:lower:]')"
cleanup() {
    (cd "$work" && supabase stop --project-id "$project" --no-backup >/dev/null 2>&1) || true
    rm -rf "$work"
}
trap cleanup EXIT
mkdir -p "$work/supabase"
cd "$work"
cat > supabase/config.toml <<TOML
project_id = "$project"
[api]
port = 59341
[db]
port = 59342
shadow_port = 59340
major_version = 17
[auth]
site_url = "de.noyro.focus://auth/callback"
additional_redirect_urls = ["de.noyro.focus://auth/callback"]
[auth.email]
enabled = true
enable_confirmations = true
[analytics]
enabled = false
[studio]
enabled = false
[local_smtp]
enabled = true
port = 59343
[storage]
enabled = false
[db.seed]
enabled = false
TOML
supabase start -x realtime,storage-api,imgproxy,postgres-meta,studio,edge-runtime,logflare,vector,supavisor \
    > /dev/null 2>&1 || { echo "Check Docker, Supabase CLI and ports 59340–59343." >&2; exit 1; }
key="$(supabase status -o json 2>/dev/null | jq -er '.PUBLISHABLE_KEY | select(startswith("sb_publishable_"))')"
NOYRO_LOCAL_KEY="$key" python3 - <<'PY'
import base64, hashlib, html, http.client, json, os, re, secrets, time
from urllib.parse import urlsplit, parse_qs

def request(path, data=None, port=59341, status=200):
    conn = http.client.HTTPConnection('127.0.0.1', port, timeout=8)
    headers = {'Content-Type':'application/json','apikey':os.environ['NOYRO_LOCAL_KEY']} if data else {}
    conn.request('POST' if data else 'GET', path, json.dumps(data) if data else None, headers)
    response = conn.getresponse()
    content = response.read()
    conn.close()
    if response.status != status:
        raise RuntimeError(f'{path.split("?")[0]} returned {response.status}, expected {status}')
    if status == 303: return response.getheader('Location')
    return json.loads(content)

user = {'email':secrets.token_hex(10)+'@example.invalid','password':secrets.token_urlsafe(24)}
verifier = secrets.token_urlsafe(32)
challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).decode().rstrip('=')
first = request('/auth/v1/signup', dict(user, code_challenge=challenge,code_challenge_method='s256'))
assert first['id'] and not first.get('access_token')
for i in range(40):
    inbox = request('/api/v1/messages',port=59343)['messages']
    if inbox: break
    time.sleep(.25)
assert len(inbox) == 1
body = request('/api/v1/message/'+inbox[0]['ID'], port=59343)['HTML']
link = urlsplit(html.unescape(re.search(r'href="([^"]+/auth/v1/verify[^"]+)"',body)[1]))
assert link.hostname in ('localhost','127.0.0.1') and link.port == 59341 and link.path == '/auth/v1/verify'
target = urlsplit(request(link.path+'?'+link.query, status=303))
assert (target.scheme,target.netloc,target.path,target.fragment) == ('de.noyro.focus','auth','/callback','')
query = parse_qs(target.query, keep_blank_values=True)
assert list(query) == ['code'] and len(query['code']) == 1 and query['code'][0]
session = request('/auth/v1/token?grant_type=pkce', {'auth_code':query['code'][0],'code_verifier':verifier})
assert session['user']['id'] == first['id'] and session['access_token'] and session['user']['email_confirmed_at']
assert request('/auth/v1/token?grant_type=password',user)['user']['id'] == first['id']
print("Local confirmation email, callback, PKCE exchange and password login passed.")
PY
