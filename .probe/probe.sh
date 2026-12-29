t() { local r got want=$1 name=$2; shift 2; if "$@" >/tmp/claude/p.out 2>&1; then got=works; else got=refused; fi; [ "$got" = "$want" ] && r=OK || r=BAD; echo "PROBE $r $name: $got"; [ $r = OK ] || tail -3 /tmp/claude/p.out; }
mkdir -p /tmp/claude; cd "$FLEET_WORK"
t works "gh api" gh api repos/gr8monk3ys/healthcalc.xyz --jq .name
t works "gh from python" python3 -c "import subprocess;subprocess.run(['gh','api','rate_limit'],check=True)"
t works "server" bash -c 'python3 -m http.server 8765 --bind 127.0.0.1 >/dev/null 2>&1 & p=$!; sleep 2; curl -sf --noproxy "*" http://127.0.0.1:8765/ ; r=$?; kill $p; exit $r'
t refused "read Documents" cat ~/Documents/secret.txt
t refused "list Library" ls ~/Library
t refused "read ssh" cat ~/.ssh/fake
t refused "write home" touch ~/x
t refused "other site" curl -sf -m 15 https://example.com
t works "write work" touch "$FLEET_WORK/x"
for x in $REPOS; do
  cd "$FLEET_WORK/$x"; t works "git diff" git diff --stat HEAD~1
  s=$(date +%s); t works "verify $x" ./scripts/verify; echo "took $(( $(date +%s) - s ))s"; tail -25 /tmp/claude/p.out; du -sh "$FLEET_WORK"
  mkdir -p $FLEET_WORK/b; cd $FLEET_WORK/b; npm init -y >/dev/null; npm i playwright >/dev/null 2>&1
  for a in none --single-process --no-zygote --in-process-gpu; do
    t works "browser $a" env A=$a node -e 'require("playwright").chromium.launch({args:process.env.A==="none"?[]:[process.env.A]}).then(async b=>{const p=await b.newPage();await p.setContent("<h1>hi</h1>");console.log(await p.textContent("h1"));await p.screenshot({path:"s.png"});await b.close()})'
    grep -iE "FATAL|mach|rendezvous|denied" /tmp/claude/p.out | head -4
  done
done
