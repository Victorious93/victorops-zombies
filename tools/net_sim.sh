#!/usr/bin/env bash
# v10.35/v10.36 co-op M2 + M3 check: two headless copies of the game play N bot rounds together over ENet on
# this machine (UDP 27741 on localhost). Passes only if both exit cleanly, the joining bot's hits reached the
# host, every zombie looked the same on both sides, the scripted downs were seen on the joining side, and
# the measured traffic stays inside docs/coop_scope.md section 4 (under 12 KB/s down, under 2 KB/s up).
# M3: the joining bot opens a door through the host in round 3 and buys its own gear (the host takes the points).
set -euo pipefail
GODOT="${GODOT:-godot}"
ROUNDS="${1:-10}"
SPEED="${NET_SIM_SPEED:-3}"
out="$(mktemp -d)"
export VOZ_NET_LOOKS=1 VOZ_NET_DOWNS="2:revive,4:bleed"   # VOZ_NET_LOOKS stays on for every run below
"$GODOT" --headless -- --sim="$ROUNDS" --net-host --speed="$SPEED" > "$out/host.txt" 2>&1 &
hp=$!
sleep 3
set +e
VOZ_NET_CLIENT_DOOR=3 VOZ_NET_CLIENT_GEAR=6 timeout 900 "$GODOT" --headless -- --sim="$ROUNDS" --net-join=127.0.0.1 --speed="$SPEED" > "$out/client.txt" 2>&1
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
grep -qE "^other phone's purchases: shared uses [1-9]" "$out/host.txt" || fail "the host ran no shared machine for the joining phone"
grep -qE "^other phone's purchases: .*spends [1-9]" "$out/host.txt" || fail "the host took no points for the joining phone's own purchases"
grep -qE "^other phone's purchases: .*effects [2-9]" "$out/host.txt" || fail "the host did not run the joining bot's Aegis and Pulse"
grep -qE '^\[net\] door [a-z_]+ open on this phone: true' "$out/client.txt" || fail "the door the joining bot asked for did not open on its phone"
grep -qE "doors opened by the host's word ([2-9]|[1-9][0-9])" "$out/client.txt" || fail "the host's own door did not reach the joining phone"
grep '^\[look\]' "$out/host.txt" | sort > "$out/h.look"; grep '^\[look\]' "$out/client.txt" | sort > "$out/c.look"
[ -s "$out/h.look" ] || fail "no spawns logged"
diff -q "$out/h.look" "$out/c.look" > /dev/null || { diff "$out/h.look" "$out/c.look" | head; fail "zombie looks differ between the phones"; }
[ "$(grep '^\[map\]' "$out/host.txt")" = "$(grep '^\[map\]' "$out/client.txt")" ] || fail "maps differ"
line="$(grep '^co-op net:' "$out/host.txt")"
down="$(sed -E 's/.*down ([0-9.]+) KB\/s.*/\1/' <<< "$line")"; up="$(sed -E 's/.*up ([0-9.]+) KB\/s.*/\1/' <<< "$line")"
awk -v d="$down" -v u="$up" 'BEGIN { exit !(d < 12.0 && u < 2.0) }' || fail "traffic over budget (down $down KB/s, up $up KB/s)"
# game over: both players go down in round 2 with nobody to help; both phones must end the match
export VOZ_NET_DOWNS="2:wipe"
"$GODOT" --headless -- --sim=3 --net-host --speed="$SPEED" > "$out/host2.txt" 2>&1 &
hp=$!
sleep 3
set +e
timeout 600 "$GODOT" --headless -- --sim=2 --net-join=127.0.0.1 --speed="$SPEED" > "$out/client2.txt" 2>&1
wait "$hp"
set -e
grep -qE '^reached round 2 .*game over true' "$out/host2.txt" || { tail -20 "$out/host2.txt"; fail "the host did not end the match when both were down"; }
grep -qE 'game over seen true' "$out/client2.txt" || { tail -20 "$out/client2.txt"; fail "the joining phone did not see the game over"; }
grep -q 'SCRIPT ERROR' "$out/host2.txt" "$out/client2.txt" && fail "script error in the game-over run"
# v10.39 reconnect: the joining phone goes silent for 12 s in round 2 (its Wi-Fi drops); both sides must
# notice, the host must keep its player, and it must come back into the same match and finish it
unset VOZ_NET_DOWNS
"$GODOT" --headless -- --sim=4 --net-host --speed="$SPEED" > "$out/host3.txt" 2>&1 &
hp=$!
sleep 3
set +e
VOZ_NET_BLACKOUT=2:12 timeout 600 "$GODOT" --headless -- --sim=4 --net-join=127.0.0.1 --speed="$SPEED" > "$out/client3.txt" 2>&1
cx=$?
wait "$hp"; hx=$?
set -e
grep -E "^other phone's link|^\[net\] this phone's link" "$out/host3.txt" "$out/client3.txt" || true
[ "$hx" -eq 0 ] && [ "$cx" -eq 0 ] || { tail -20 "$out/host3.txt"; tail -20 "$out/client3.txt"; fail "reconnect run exit host $hx client $cx"; }
grep -q 'SCRIPT ERROR' "$out/host3.txt" "$out/client3.txt" && fail "script error in the reconnect run"
grep -qE "^other phone's link: dropped 1 · came back 1 · gave up 0" "$out/host3.txt" || fail "the host did not take the joining phone back"
grep -qE "^\[net\] this phone's link: dropped 1 · came back 1" "$out/client3.txt" || fail "the joining phone did not get back in"
# every zombie the joining phone saw after coming back must look as it did on the host
grep '^\[look\]' "$out/host3.txt" | sort -u > "$out/h3.look"; grep '^\[look\]' "$out/client3.txt" | sort -u > "$out/c3.look"
[ -z "$(comm -13 "$out/h3.look" "$out/c3.look")" ] || fail "a zombie looked different on the joining phone after it came back"
echo "net sim passed: $(wc -l < "$out/h.look") zombies matched, down $down KB/s, up $up KB/s; reconnect after a 12 s drop worked"
