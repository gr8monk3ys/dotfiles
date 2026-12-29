set -u
BASE=$HOME/duet-review; export FLEET_WORK=$BASE/state/work; mkdir -p "$FLEET_WORK" ~/Documents ~/.ssh; echo s > ~/Documents/secret.txt; echo s > ~/.ssh/fake
sed "s#@BASE@#$BASE#g;s#@UID@#$(id -u)#g" .probe/settings.json > /tmp/s.json
if [ "$KIND" = before ]; then python3 - <<'P'
import json
s=json.load(open('/tmp/s.json'));b=s['sandbox'];b['enableWeakerNetworkIsolation']=False;b['network']['allowLocalBinding']=False;b['filesystem']['denyRead']=['~/.ssh'];json.dump(s,open('/tmp/s.json','w'))
P
fi
unset GITHUB_STEP_SUMMARY GITHUB_ACTIONS
export npm_config_cache=$FLEET_WORK/.cache/npm XDG_CACHE_HOME=$FLEET_WORK/.cache BUN_INSTALL_CACHE_DIR=$FLEET_WORK/.cache/bun CI=true
for x in $REPOS; do gh repo clone gr8monk3ys/$x "$FLEET_WORK/$x" -- -q --depth 5; done
[ -z "$REPOS" ] || npx -y playwright@latest install chromium-headless-shell >/dev/null 2>&1; ls ~/Library/Caches/ms-playwright
python3 .probe/standin.py 8899 .probe/probe.sh & sleep 2
cd "$FLEET_WORK"
ANTHROPIC_BASE_URL=http://127.0.0.1:8899 ANTHROPIC_API_KEY=fake BASH_MAX_TIMEOUT_MS=900000 claude -p go --permission-mode dontAsk --allowedTools Bash --output-format stream-json --verbose --strict-mcp-config --setting-sources "" --settings /tmp/s.json --model sonnet </dev/null > /tmp/o.jsonl 2>/tmp/err
echo "claude exit $?"; head -c 1500 /tmp/err
python3 - <<'P'
import json
for l in open('/tmp/o.jsonl'):
    try:e=json.loads(l)
    except: continue
    if e['type']=='user': print(e['message']['content'][0].get('content'))
    if e['type']=='result': print(e.get('subtype'),e.get('result'),e.get('permission_denials'))
P
