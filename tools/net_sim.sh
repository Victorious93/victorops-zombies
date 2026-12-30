#!/usr/bin/env bash
# v10.34 co-op M2 check: two headless copies of the game play N bot rounds against each other over ENet on
# this machine (UDP 27741 on localhost). Passes only if both exit cleanly, the joining bot's hits reached the
# host, every zombie looked the same on both sides, the scripted downs were seen on the joining side, and
# the measured traffic stays inside docs/coop_scope.md section 4 (under 12 KB/s down, under 2 KB/s up).
set -euo pipefail
GODOT="${GODOT:-godot}"
ROUNDS="${1:-10}"
SPEED="${NET_SIM_SPEED:-3}"
out="$(mktemp -d)"
export VOZ_NET_LOOKS=1 VOZ_NET_DOWNS="2:revive,4:bleed"
"$GODOT" --headless -- --sim="$ROUNDS" --net-host --speed="$SPEED" > "$out/host.txt" 2>&1 &
hp=$!
sleep 3
set +e
timeout 900 "$GODOT" --headless -- --sim="$ROUNDS" --net-join=127.0.0.1 --speed="$SPEED" > "$out/client.txt" 2>&1
cx=$?
wait "$hp"; hx=$?
set -e
grep -E '^\[net\]|^reached|^co-op' "$out/host.txt" || true
grep -E '^\[net\]' "$out/client.txt" || true
fail() { echo "net sim FAILED: $1"; tail -40 "$out/host.txt"; echo ----; tail -40 "$out/client.txt"; exit 1; }
[ "$hx" -eq 0 ] || fail "host exit $hx"
[ "$cx" -eq 0 ] || fail "client exit $cx"
if grep -q 'SCRIPT ERROR' "$out/host.txt" "$out/client.txt"; then grep -m3 -A3 'SCRIPT ERROR' "$out/host.txt" "$out/client.txt"; fail "script error"; fi
grep -qE 'remote hits applied [1-9]' "$out/host.txt" || fail "no hits from the joining bot reached the host"
# the scripted downs guarantee at least one revive and one bleed-out; the bots may add more on their own,
# so the joining phone must report the same history for its player as the host keeps for it
hc="$(sed -nE "s/^other phone's player: (.*)/\1/p" "$out/host.txt")"
cc="$(sed -nE "s/^\[net\] this phone's player: (.*)/\1/p" "$out/client.txt")"
[[ "$hc" =~ revived\ [1-9].*bled\ out\ [1-9] ]] || fail "the host did not see a revive and a bleed-out ($hc)"
[ "$hc" = "$cc" ] || fail "joining side saw '$cc', host saw '$hc'"
grep '^\[look\]' "$out/host.txt" | sort > "$out/h.look"; grep '^\[look\]' "$out/client.txt" | sort > "$out/c.look"
[ -s "$out/h.look" ] || fail "no spawns logged"
diff -q "$out/h.look" "$out/c.look" > /dev/null || { diff "$out/h.look" "$out/c.look" | head; fail "zombie looks differ between the phones"; }
[ "$(grep '^\[map\]' "$out/host.txt")" = "$(grep '^\[map\]' "$out/client.txt")" ] || fail "maps differ"
line="$(grep '^co-op net:' "$out/host.txt")"
down="$(sed -E 's/.*down ([0-9.]+) KB\/s.*/\1/' <<< "$line")"; up="$(sed -E 's/.*up ([0-9.]+) KB\/s.*/\1/' <<< "$line")"
awk -v d="$down" -v u="$up" 'BEGIN { exit !(d < 12.0 && u < 2.0) }' || fail "traffic over budget (down $down KB/s, up $up KB/s)"
echo "net sim passed: $(wc -l < "$out/h.look") zombies matched, down $down KB/s, up $up KB/s"
