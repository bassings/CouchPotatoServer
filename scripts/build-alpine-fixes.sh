#!/bin/sh
# Temporary Alpine 3.25 fallback. The packager's home is a BuildKit tmpfs.
set -eu
mkdir -p /fixes/keys
[ "$(apk --print-arch)" = aarch64 ] || exit 0

apk add --no-cache --upgrade busybox busybox-binsh ssl_client sqlite-libs
if apk --repositories-file /dev/null info -e 'busybox>=1.38.0-r13' &&
    apk --repositories-file /dev/null info -e 'busybox-binsh>=1.38.0-r13' &&
    apk --repositories-file /dev/null info -e 'ssl_client>=1.38.0-r13' &&
    apk --repositories-file /dev/null info -e 'sqlite-libs>=3.54.1-r1'; then
    exit 0
fi

apk add --no-cache alpine-sdk linux-headers openssl-dev utmps-dev utmps-static perl zip readline-dev curl
adduser -D -H -G abuild packager
cd /home/packager
mkdir -p aports /var/cache/distfiles
rev=6237f7c2daa1e39a746a51cc3901a4545d61e3a5
curl -fsSL --retry 3 "https://codeload.github.com/alpinelinux/aports/tar.gz/$rev" -o aports.tar.gz
echo 'abb411f3a7bf8136a925db26ff6506bea64b9ed27d6e35c5a2cda2c11e5370d2  aports.tar.gz' | sha256sum -c -
tar -xzf aports.tar.gz --strip-components=1 -C aports "aports-$rev/main/busybox" "aports-$rev/main/sqlite"
for file in busybox-1.38.0.tar.bz2 sqlite-autoconf-3540100.tar.gz sqlite-src-3540100.zip; do
    curl -fsSL --retry 3 "https://distfiles.alpinelinux.org/distfiles/v3.25/$file" -o "/var/cache/distfiles/$file"
done
chown -R packager:abuild /home/packager /var/cache/distfiles
export PACKAGER="Local Builder <builder@example.invalid>" JOBS=4
su packager -c 'abuild-keygen -an'
cp .config/abuild/*.pub /etc/apk/keys/
cp .config/abuild/*.pub /fixes/keys/
for recipe in busybox sqlite; do
    su packager -c "cd /home/packager/aports/main/$recipe && abuild verify && abuild"
done
cd .local/share/abuild/main/aarch64
cp busybox-1.38.0-r13.apk busybox-binsh-1.38.0-r13.apk ssl_client-1.38.0-r13.apk sqlite-libs-3.54.1-r1.apk /fixes/
