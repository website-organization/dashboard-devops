set -eu
test "$(id -u)" = 0
source_directory="$1"
for path in /srv /srv/website-project /srv/website-project/mock-browser; do
    test ! -L "$path"
done
python3 "$source_directory/profile.py" /var/lib/kubelet
install -d -m 0750 -o root -g 10001 /srv/website-project/mock-browser
install -d -m 0750 -o 10001 -g 10001 /srv/website-project/mock-browser/requests
install -d -m 0750 -o 10002 -g 10001 /srv/website-project/mock-browser/responses
semanage fcontext -a -t container_file_t '/srv/website-project/mock-browser(/.*)?' \
    || semanage fcontext -m -t container_file_t '/srv/website-project/mock-browser(/.*)?'
restorecon -R /srv/website-project/mock-browser /var/lib/kubelet/seccomp/website-project
test "$(getenforce)" = Enforcing
