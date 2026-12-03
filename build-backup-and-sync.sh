#!/usr/bin/env bash
set -euxo pipefail

podman build -f Containerfile-build-backup -t hugo-build-backup .
podman rm blogbackup || true
podman create --name blogbackup localhost/hugo-build-backup
test -d site/public_backup && rm -r site/public_backup/
mkdir -p site/public_backup/
podman cp blogbackup:/opt/site/public/. site/public_backup/
rsync -avsh -e 'ssh -i ~/.ssh/id_ed25519_Primary' --delete site/public_backup/ root@[2a11:f2c0:ffcc::107]:/var/www/lighttpd/
