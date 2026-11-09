import hashlib
import json
import os
import sys
import urllib.request
from pathlib import Path

source_url = "https://raw.githubusercontent.com/microsoft/playwright/v1.64.1/utils/docker/seccomp_profile.json"
source_sha256 = "cc3e61cabda6bbc1e53e54d27ba4d55a9d3be829b6dd1a596f4a7b31b1cc7849"
profile_sha256 = "b92c943ef4ab081a0fd6ce9fd553f9d8e1775ce64420243190694fa4811aa880"


def profile_document():
    with urllib.request.urlopen(source_url, timeout=30) as response:
        content = response.read(65537)
    if len(content) > 65536 or hashlib.sha256(content).hexdigest() != source_sha256:
        raise ValueError("Offizielles Browser-Sandboxprofil besitzt nicht die festgelegte Prüfsumme")
    value = json.loads(content)
    value["syscalls"].append({"names": ["chroot"], "action": "SCMP_ACT_ALLOW", "args": []})
    content = json.dumps(value).encode()
    if hashlib.sha256(content).hexdigest() != profile_sha256:
        raise ValueError("Abgeleitetes Browser-Sandboxprofil besitzt nicht die geprüfte Fassung")
    return content


def install_profile(kubelet_root):
    if os.geteuid() != 0 or kubelet_root != Path("/var/lib/kubelet"):
        raise ValueError("Root-Installation ausschließlich unter dem geprüften Kubelet-Verzeichnis erforderlich")
    if kubelet_root.is_symlink() or not kubelet_root.is_dir() or kubelet_root.stat().st_uid != 0 or kubelet_root.stat().st_mode & 0o022:
        raise ValueError("Kubelet-Verzeichnis ist nicht geschützt")
    content = profile_document()
    directory = kubelet_root
    for name in ("seccomp", "website-project"):
        directory = directory / name
        if directory.is_symlink():
            raise ValueError("Sandboxprofil-Verzeichnis darf keine Verknüpfung sein")
        directory.mkdir(mode=0o755, exist_ok=True)
        if directory.stat().st_uid != 0 or directory.stat().st_mode & 0o022:
            raise ValueError("Sandboxprofil benötigt geschützte Root-Verzeichnisse")
    target = directory / "mock-browser.json"
    temporary = directory / ".next-mock-browser.json"
    for path in (target, temporary):
        if path.is_symlink() or path.exists() and (not path.is_file() or path.stat().st_uid != 0 or path.stat().st_mode & 0o022):
            raise ValueError("Sandboxprofil enthält einen fremden oder ungeschützten Dateipfad")
    temporary.unlink(missing_ok=True)
    descriptor = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o644)
    with os.fdopen(descriptor, "wb") as output:
        output.write(content)
        output.flush()
        os.fsync(output.fileno())
    os.replace(temporary, target)
    descriptor = os.open(directory, os.O_RDONLY | os.O_DIRECTORY)
    try:
        os.fsync(descriptor)
    finally:
        os.close(descriptor)
    print(json.dumps({"profile": str(target), "sha256": profile_sha256, "chromium_sandbox": True}))


if __name__ == "__main__":
    install_profile(Path(sys.argv[1]))
