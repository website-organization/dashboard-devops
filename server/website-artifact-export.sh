set -eu
test "$(id -u)" = 0
public_key_file="$1"
ssh-keygen -l -f "$public_key_file" >/dev/null
test "$(wc -l < "$public_key_file")" = 1
public_key="$(cat "$public_key_file")"
case "$public_key" in
    ssh-ed25519\ *) ;;
    *) exit 1 ;;
esac
if ! id website-export >/dev/null 2>&1; then
    useradd --system --no-create-home --home-dir / --shell /sbin/nologin website-export
fi
usermod --lock website-export
install -d -m 0755 -o root -g root /srv/website-project/production-export
install -d -m 0755 -o 10001 -g 10001 /srv/website-project/production-export/artifacts
install -d -m 0755 -o root -g root /etc/ssh/authorized_keys
printf 'from="213.165.93.96",restrict %s\n' "$public_key" > /etc/ssh/authorized_keys/website-export
chown root:root /etc/ssh/authorized_keys/website-export
chmod 0644 /etc/ssh/authorized_keys/website-export
cat > /etc/ssh/sshd_config.d/website-export.conf <<'CONFIGURATION'
Match User website-export
    AuthorizedKeysFile /etc/ssh/authorized_keys/%u
    ChrootDirectory /srv/website-project/production-export
    ForceCommand internal-sftp -R
    PasswordAuthentication no
    KbdInteractiveAuthentication no
    DisableForwarding yes
    PermitTTY no
Match all
CONFIGURATION
sshd -t
restorecon -RF /etc/ssh/authorized_keys
semanage fcontext -a -t container_file_t '/srv/website-project/production-export/artifacts(/.*)?' \
    || semanage fcontext -m -t container_file_t '/srv/website-project/production-export/artifacts(/.*)?'
restorecon -RF /srv/website-project/production-export/artifacts
systemctl reload sshd
