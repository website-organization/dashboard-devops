set -eu
for attempt in $(seq 1 60); do
    if ip -4 -o addr show dev cni0 2>/dev/null | grep -q 'inet 10.42.0.1/24'; then
        exit 0
    fi
    sleep 1
done
exit 1
