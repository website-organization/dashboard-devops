set -eu
root=/srv/website-project/remote-hosting/content
for attempt in $(seq 1 100); do
    if mountpoint -q "$root" && test -d "$root/websites" && test -d "$root/domain-status"; then
        exit 0
    fi
    sleep 0.2
done
exit 1
