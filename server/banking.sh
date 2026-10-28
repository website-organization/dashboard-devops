set -eu
test "$(id -u)" -eq 0
banking_directory=/srv/website-project/dashboard-banking
for directory in /srv /srv/website-project "$banking_directory" "$banking_directory/aqbanking"; do
    test ! -L "$directory"
    test ! -e "$directory" || test -d "$directory"
done
install -d -m 0700 -o 10001 -g 10001 "$banking_directory" "$banking_directory/aqbanking"
semanage fcontext -a -t container_file_t "$banking_directory(/.*)?" \
    || semanage fcontext -m -t container_file_t "$banking_directory(/.*)?"
restorecon -R "$banking_directory"
test "$(getenforce)" = Enforcing
printf '%s\n' 'Private persistente AqBanking-Verzeichnisse vorbereitet; Zugangsdaten noch nicht eingerichtet.'
