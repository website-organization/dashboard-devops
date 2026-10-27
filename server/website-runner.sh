set -eu
test "$(id -u)" -eq 0
runner_directory=/srv/website-project/dashboard-runner
for directory in /srv /srv/website-project "$runner_directory" "$runner_directory/git" "$runner_directory/codex"; do
    test ! -L "$directory"
    test ! -e "$directory" || test -d "$directory"
done
install -d -m 0750 -o root -g 10001 "$runner_directory" "$runner_directory/git"
install -d -m 0700 -o 10001 -g 10001 "$runner_directory/codex"
credentials="$runner_directory/git/credentials.json"
test ! -L "$credentials"
test ! -L "$runner_directory/codex/auth.json"
if test -e "$credentials"; then
    test -f "$credentials"
    chown 10001:10001 "$credentials"
    chmod 0600 "$credentials"
fi
if test -e "$runner_directory/codex/auth.json"; then
    test -f "$runner_directory/codex/auth.json"
    chown 10001:10001 "$runner_directory/codex/auth.json"
    chmod 0600 "$runner_directory/codex/auth.json"
fi
semanage fcontext -a -t container_file_t "$runner_directory(/.*)?" \
    || semanage fcontext -m -t container_file_t "$runner_directory(/.*)?"
restorecon -R "$runner_directory"
test "$(getenforce)" = Enforcing
printf '%s\n' 'Private Runner-Verzeichnisse vorbereitet; vorhandene Git-Zugangsdaten und ChatGPT-Anmeldung erhalten.'
