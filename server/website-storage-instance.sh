set -eu
test "$(id -u)" = 0
source_directory="$1"
identifier="$2"
ipv4="$3"
identity="$4"
hosts="$5"
[[ "$identifier" =~ ^server[1-9][0-9]*$ ]]
test "${#identifier}" -le 32
test "$identifier" != server1
python3 - "$ipv4" <<'PYTHON'
import ipaddress
import sys
assert str(ipaddress.IPv4Address(sys.argv[1])) == sys.argv[1] and ipaddress.ip_address(sys.argv[1]).is_global
PYTHON
test ! -L "$identity"
test ! -L "$hosts"
ssh-keygen -y -f "$identity" >/dev/null
ssh-keygen -F "$ipv4" -f "$hosts" >/dev/null
configuration="/etc/website-hosting/servers/$identifier"
storage="/srv/website-project/remote-hosting/servers/$identifier"
for directory in /etc/website-hosting/servers "$configuration" /srv/website-project/remote-hosting/servers "$storage" "$storage/content"; do
    test ! -L "$directory"
    install -d -m 0755 -o root -g root "$directory"
done
install -m 0600 -o root -g root "$identity" "$configuration/observer"
install -m 0644 -o root -g root "$hosts" "$configuration/known_hosts"
cat > "$configuration/ssh_config" <<CONFIGURATION
Host website-hosting
    HostName $ipv4
    User website-observer
    IdentityFile $configuration/observer
    IdentitiesOnly yes
    UserKnownHostsFile $configuration/known_hosts
    StrictHostKeyChecking yes
    BatchMode yes
    ClearAllForwardings yes
    ForwardAgent no
    ConnectTimeout 10
    ServerAliveInterval 5
    ServerAliveCountMax 2
CONFIGURATION
chmod 0644 "$configuration/ssh_config"
install -m 0644 -o root -g root "$source_directory/server/website-storage@.service" /etc/systemd/system/website-storage@.service
install -m 0755 -o root -g root "$source_directory/server/website-storage-instance-ready.sh" \
    /usr/local/libexec/website-storage-instance-ready.sh
systemd-analyze verify "/etc/systemd/system/website-storage@$identifier.service"
systemctl daemon-reload
systemctl enable --now "website-storage@$identifier.service"
