set -eu
test "$(id -u)" -eq 0
identity="$1"
hosts="$2"
test -f "$identity" && test ! -L "$identity"
test -f "$hosts" && test ! -L "$hosts"
test "$(stat -c %s "$identity")" -le 65536
test "$(stat -c %s "$hosts")" -le 65536
test "$(stat -c %a "$identity")" = 600
ssh-keygen -y -f "$identity" >/dev/null
ssh-keygen -F 31.70.152.194 -f "$hosts" >/dev/null
directory=/srv/website-project/dashboard-runner/publisher
for path in /srv /srv/website-project /srv/website-project/dashboard-runner "$directory"; do
    test ! -L "$path"
    test ! -e "$path" || test -d "$path"
done
install -d -m 0700 -o 10001 -g 10001 "$directory"
test ! -L "$directory/identity"
test ! -L "$directory/known_hosts"
if test -e "$directory/identity"; then
    cmp -s "$identity" "$directory/identity"
fi
if test -e "$directory/known_hosts"; then
    cmp -s "$hosts" "$directory/known_hosts"
fi
install -m 0600 -o 10001 -g 10001 "$identity" "$directory/identity"
install -m 0600 -o 10001 -g 10001 "$hosts" "$directory/known_hosts"
restorecon -RF "$directory"
test "$(getenforce)" = Enforcing
printf '%s\n' 'Publisher-Zugang für den direkten Vorschau-Build vorbereitet; vorhandene Vorschauen unverändert.'
