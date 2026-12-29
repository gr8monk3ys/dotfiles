t() { local want=$1 name=$2; shift 2; if "$@" >/tmp/claude/p.out 2>&1; then got=works; else got=refused; fi; [ "$got" = "$want" ] && r=OK || r=BAD; echo "PROBE $r $name: $got"; [ $r = OK ] || tail -3 /tmp/claude/p.out; }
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
for r in $REPOS; do
  t works "clone $r" git clone -q --depth 1 https://github.com/gr8monk3ys/$r "$FLEET_WORK/$r"
  cd "$FLEET_WORK/$r"; t works "install $r" bun install --frozen-lockfile
  s=$(date +%s); t works "verify $r" ./scripts/verify; echo "took $(( $(date +%s) - s ))s"; tail -5 /tmp/claude/p.out
done
