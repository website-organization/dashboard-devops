set -eu
identifier="$1"
[[ "$identifier" =~ ^server[1-9][0-9]*$ ]]
test "${#identifier}" -le 32
root="/srv/website-project/remote-hosting/servers/$identifier/content"
for attempt in $(seq 1 100); do
    if mountpoint -q "$root" && test -d "$root/production-websites" && test -d "$root/domain-status" \
        && test -f "$root/hosting-metrics/status.json"; then
        exit 0
    fi
    sleep 0.2
done
exit 1
