#!/bin/bash
set -euo pipefail

# CVE-2026-8927: bookworm's curl packages do not yet include the upstream fix.
CURL_VERSION=8.21.0
CURL_SHA256=aa1b66a70eace83dc624508745646c08ae561de512ab403adffb93ac87fc72e6

curl_version_vulnerable() {
    local version="${1#*:}"
    dpkg --compare-versions "$version" ge 7.12.0 || return 1
    dpkg --compare-versions "$version" lt 8.21.0 || return 1
    if { dpkg --compare-versions "$version" ge 8.14.2 && dpkg --compare-versions "$version" lt 8.15.0; } ||
       { dpkg --compare-versions "$version" ge 8.16.1 && dpkg --compare-versions "$version" lt 8.17.0; } ||
       { dpkg --compare-versions "$version" ge 8.20.1 && dpkg --compare-versions "$version" lt 8.21.0; }; then
        return 1
    fi
    return 0
}

. /etc/os-release
if [ "${ID}" != debian ] || [ "${VERSION_CODENAME:-}" != bookworm ]; then
    echo "Not Debian bookworm; skipping curl patch."
    exit 0
fi

declare -A installed=()
while read -r name status version; do
    if [ "$status" = installed ]; then
        installed["${name%%:*}"]="$version"
    fi
done < <(dpkg-query -W -f='${binary:Package} ${db:Status-Status} ${Version}\n')

patch_openssl=false
patch_gnutls=false
patch_nss=false
for package in curl libcurl4 libcurl4-openssl-dev; do
    if [ -n "${installed[$package]:-}" ] && curl_version_vulnerable "${installed[$package]}"; then
        patch_openssl=true
    fi
done
if [ -n "${installed[libcurl3-gnutls]:-}" ] && curl_version_vulnerable "${installed[libcurl3-gnutls]}"; then
    patch_gnutls=true
fi
if [ -n "${installed[libcurl3-nss]:-}" ] && curl_version_vulnerable "${installed[libcurl3-nss]}"; then
    patch_nss=true
fi
for package in libcurl4-nss-dev libcurl4-gnutls-dev; do
    if [ -n "${installed[$package]:-}" ] && curl_version_vulnerable "${installed[$package]}"; then
        echo "Unsupported vulnerable curl package: $package" >&2
        exit 1
    fi
done
if ! $patch_openssl && ! $patch_gnutls && ! $patch_nss; then
    echo "No vulnerable bookworm curl packages installed; skipping curl patch."
    exit 0
fi

for package in curl libcurl4 libcurl4-openssl-dev; do
    if $patch_openssl && [ -n "${installed[$package]:-}" ] &&
       dpkg --compare-versions "${installed[$package]}" gt "${CURL_VERSION}-1local1"; then
        echo "Refusing to downgrade $package ${installed[$package]}." >&2
        exit 0
    fi
done
if $patch_nss && dpkg --compare-versions "${installed[libcurl3-nss]}" gt "${CURL_VERSION}-1local1"; then
    echo "Refusing to downgrade libcurl3-nss ${installed[libcurl3-nss]}." >&2
    exit 0
fi

export DEBIAN_FRONTEND=noninteractive
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
apt-mark showauto > "$workdir/auto"
dpkg-query -W -f='${binary:Package} ${db:Status-Status}\n' |
    awk '$2 == "installed" { print $1 }' > "$workdir/installed"
xargs -r apt-mark manual < "$workdir/installed" > /dev/null
apt-get update
apt-get install -y --no-install-recommends \
    build-essential pkg-config patchelf libssl-dev libgnutls28-dev libkrb5-dev \
    libldap2-dev libssh2-1-dev zlib1g-dev libnghttp2-dev \
    libidn2-dev libpsl-dev libbrotli-dev libzstd-dev ca-certificates wget xz-utils

wget -q -O "$workdir/curl.tar.xz" "https://curl.se/download/curl-${CURL_VERSION}.tar.xz"
echo "${CURL_SHA256}  $workdir/curl.tar.xz" | sha256sum -c -
tar -xJf "$workdir/curl.tar.xz" -C "$workdir"
source_dir="$workdir/curl-${CURL_VERSION}"
multiarch="$(dpkg-architecture -qDEB_HOST_MULTIARCH)"
arch="$(dpkg --print-architecture)"
package_version="${CURL_VERSION}-1local1"
configure_args=(
    --prefix=/usr/local --with-zlib --with-nghttp2 --with-libidn2 --with-libpsl
    --with-brotli --with-zstd --with-gssapi --with-libssh2 --enable-smb --enable-ntlm
    --with-ca-bundle=/etc/ssl/certs/ca-certificates.crt --with-ca-path=/etc/ssl/certs
    --enable-versioned-symbols --enable-static --disable-docs
)

package_control() {
    local dir="$1" name="$2" depends="$3" multi_arch="$4"
    mkdir -p "$dir/DEBIAN" "$dir/usr/share/doc/$name"
    cp "$source_dir/COPYING" "$dir/usr/share/doc/$name/copyright"
    cat > "$dir/DEBIAN/control" <<EOF
Package: $name
Source: curl
Version: $package_version
Architecture: $arch
Multi-Arch: $multi_arch
Maintainer: Local build <root@localhost>
Depends: $depends
Description: Locally built curl $CURL_VERSION ($name)
 Built from upstream curl source to address CVE-2026-8927 on Debian bookworm.
EOF
}

shared_dependencies() {
    mkdir -p debian
    printf 'Source: curl\n\nPackage: local-curl\nArchitecture: any\nDescription: Local curl build\n' > debian/control
    dpkg-shlibdeps -O -e"$1" | sed -n 's/^shlibs:Depends=//p'
}

check_abi() {
    local old="$1" new="$2"
    objdump -T "$old" | awk '$NF ~ /^curl_/ { print $(NF-1), $NF }' | sort -u > "$workdir/old-symbols"
    objdump -T "$new" | awk '$NF ~ /^curl_/ { print $(NF-1), $NF }' | sort -u > "$workdir/new-symbols"
    comm -23 "$workdir/old-symbols" "$workdir/new-symbols" > "$workdir/missing-symbols"
    if [ -s "$workdir/missing-symbols" ]; then
        echo "Replacement library is missing Debian ABI symbols:" >&2
        cat "$workdir/missing-symbols" >&2
        exit 1
    fi
}

packages=()
if $patch_openssl; then
    test -n "${installed[libcurl4]:-}"
    mkdir "$workdir/openssl"
    cd "$workdir/openssl"
    "$source_dir/configure" "${configure_args[@]}" --with-openssl
    make -j"$(nproc)"
    make install DESTDIR="$workdir/stage"
    stage="$workdir/stage/usr/local"
    lib="$stage/lib/libcurl.so.4.8.0"
    check_abi "/usr/lib/$multiarch/libcurl.so.4" "$lib"
    depends="$(shared_dependencies "$lib")"
    test -n "$depends"
    dir="$workdir/pkg-libcurl4"
    package_control "$dir" libcurl4 "$depends" same
    mkdir -p "$dir/usr/lib/$multiarch" "$dir/usr/local/lib"
    install -m 755 "$lib" "$dir/usr/lib/$multiarch/libcurl.so.4.8.0"
    install -m 755 "$lib" "$dir/usr/local/lib/libcurl.so.4.8.0"
    ln -s libcurl.so.4.8.0 "$dir/usr/lib/$multiarch/libcurl.so.4"
    ln -s libcurl.so.4.8.0 "$dir/usr/local/lib/libcurl.so.4"
    echo "libcurl 4 libcurl4 (>= $CURL_VERSION)" > "$dir/DEBIAN/shlibs"
    echo "activate-noawait ldconfig" > "$dir/DEBIAN/triggers"
    dpkg-deb --build --root-owner-group "$dir" "$workdir/libcurl4.deb"
    packages+=("$workdir/libcurl4.deb")

    if [ -n "${installed[curl]:-}" ]; then
        dir="$workdir/pkg-curl"
        package_control "$dir" curl "libcurl4 (= $package_version), libc6, zlib1g" foreign
        mkdir -p "$dir/usr/bin" "$dir/usr/local/bin"
        install -m 755 "$stage/bin/curl" "$dir/usr/bin/curl"
        install -m 755 "$stage/bin/curl" "$dir/usr/local/bin/curl"
        dpkg-deb --build --root-owner-group "$dir" "$workdir/curl.deb"
        packages+=("$workdir/curl.deb")
    fi

    if [ -n "${installed[libcurl4-openssl-dev]:-}" ]; then
        dir="$workdir/pkg-libcurl4-openssl-dev"
        package_control "$dir" libcurl4-openssl-dev "libcurl4 (= $package_version)" same
        cat >> "$dir/DEBIAN/control" <<'EOF'
Provides: libcurl-dev, libcurl-ssl-dev, libcurl3-dev, libcurl3-openssl-dev, libcurl4-dev
Conflicts: libcurl4-gnutls-dev, libcurl4-nss-dev
EOF
        mkdir -p "$dir/usr/bin" "$dir/usr/include/$multiarch" "$dir/usr/lib/$multiarch/pkgconfig" "$dir/usr/local"
        cp -a "$stage/include/curl" "$dir/usr/include/$multiarch/"
        mkdir -p "$dir/usr/local/include"
        ln -s "/usr/include/$multiarch/curl" "$dir/usr/local/include/curl"
        mkdir -p "$dir/usr/local/bin" "$dir/usr/local/lib/pkgconfig"
        install -m 755 "$stage/bin/curl-config" "$dir/usr/bin/curl-config"
        install -m 755 "$stage/bin/curl-config" "$dir/usr/local/bin/curl-config"
        install -m 644 "$stage/lib/libcurl.a" "$dir/usr/lib/$multiarch/libcurl.a"
        install -m 644 "$stage/lib/libcurl.a" "$dir/usr/local/lib/libcurl.a"
        # Match Debian's pkg-config metadata: private dependencies are represented by Libs.private.
        sed '/^Requires.private:/d' "$stage/lib/pkgconfig/libcurl.pc" > "$dir/usr/lib/$multiarch/pkgconfig/libcurl.pc"
        install -m 644 "$dir/usr/lib/$multiarch/pkgconfig/libcurl.pc" "$dir/usr/local/lib/pkgconfig/libcurl.pc"
        ln -s libcurl.so.4 "$dir/usr/lib/$multiarch/libcurl.so"
        ln -s libcurl.so.4 "$dir/usr/local/lib/libcurl.so"
        dpkg-deb --build --root-owner-group "$dir" "$workdir/libcurl4-openssl-dev.deb"
        packages+=("$workdir/libcurl4-openssl-dev.deb")
    fi
fi

if $patch_gnutls; then
    mkdir "$workdir/gnutls"
    cd "$workdir/gnutls"
    "$source_dir/configure" "${configure_args[@]}" --with-gnutls --without-openssl
    # Debian retains the GnuTLS symbol namespace from SONAME 3 even with SONAME 4.
    grep -x CURL_GNUTLS_4 lib/libcurl.vers
    sed -i 's/^CURL_GNUTLS_4$/CURL_GNUTLS_3/' lib/libcurl.vers
    make -j"$(nproc)"
    ./src/curl --version | grep "^curl ${CURL_VERSION} .*libcurl/${CURL_VERSION} GnuTLS/"
    lib="$workdir/gnutls/lib/.libs/libcurl.so.4.8.0"
    check_abi "/usr/lib/$multiarch/libcurl-gnutls.so.4" "$lib"
    depends="$(shared_dependencies "$lib")"
    test -n "$depends"
    dir="$workdir/pkg-libcurl3-gnutls"
    package_control "$dir" libcurl3-gnutls "$depends" same
    mkdir -p "$dir/usr/lib/$multiarch"
    install -m 755 "$lib" "$dir/usr/lib/$multiarch/libcurl-gnutls.so.4.8.0"
    patchelf --set-soname libcurl-gnutls.so.4 "$dir/usr/lib/$multiarch/libcurl-gnutls.so.4.8.0"
    ln -s libcurl-gnutls.so.4.8.0 "$dir/usr/lib/$multiarch/libcurl-gnutls.so.4"
    ln -s libcurl-gnutls.so.4.8.0 "$dir/usr/lib/$multiarch/libcurl-gnutls.so.3"
    echo "libcurl-gnutls 4 libcurl3-gnutls (>= $CURL_VERSION)" > "$dir/DEBIAN/shlibs"
    echo "activate-noawait ldconfig" > "$dir/DEBIAN/triggers"
    dpkg-deb --build --root-owner-group "$dir" "$workdir/libcurl3-gnutls.deb"
    packages+=("$workdir/libcurl3-gnutls.deb")
fi

if $patch_nss; then
    echo "Replacing libcurl3-nss with an OpenSSL-backed compatibility library."
    mkdir "$workdir/nss"
    cd "$workdir/nss"
    "$source_dir/configure" "${configure_args[@]}" --with-openssl
    # Upstream removed NSS; retain Debian's symbol namespace with the OpenSSL backend.
    grep -x CURL_OPENSSL_4 lib/libcurl.vers
    sed -i 's/^CURL_OPENSSL_4$/CURL_NSS_3/' lib/libcurl.vers
    make -j"$(nproc)"
    ./src/curl --version | grep "^curl ${CURL_VERSION} .*libcurl/${CURL_VERSION} OpenSSL/"
    lib="$workdir/nss/lib/.libs/libcurl.so.4.8.0"
    check_abi "/usr/lib/$multiarch/libcurl-nss.so.4" "$lib"
    depends="$(shared_dependencies "$lib")"
    test -n "$depends"
    dir="$workdir/pkg-libcurl3-nss"
    package_control "$dir" libcurl3-nss "$depends" same
    echo " This compatibility build uses OpenSSL because upstream removed NSS support." >> "$dir/DEBIAN/control"
    mkdir -p "$dir/usr/lib/$multiarch"
    install -m 755 "$lib" "$dir/usr/lib/$multiarch/libcurl-nss.so.4.8.0"
    patchelf --set-soname libcurl-nss.so.4 "$dir/usr/lib/$multiarch/libcurl-nss.so.4.8.0"
    ln -s libcurl-nss.so.4.8.0 "$dir/usr/lib/$multiarch/libcurl-nss.so.4"
    ln -s libcurl-nss.so.4 "$dir/usr/lib/$multiarch/libcurl-nss.so.3"
    echo "libcurl-nss 4 libcurl3-nss (>= $CURL_VERSION)" > "$dir/DEBIAN/shlibs"
    echo "activate-noawait ldconfig" > "$dir/DEBIAN/triggers"
    dpkg-deb --build --root-owner-group "$dir" "$workdir/libcurl3-nss.deb"
    packages+=("$workdir/libcurl3-nss.deb")
fi

dpkg -i "${packages[@]}"
ldconfig
if [ -n "$(dpkg --audit)" ]; then
    echo "Package installation left dpkg in an inconsistent state." >&2
    dpkg --audit >&2
    exit 1
fi
apt-get check
comm -13 <(sort "$workdir/installed") \
    <(dpkg-query -W -f='${binary:Package} ${db:Status-Status}\n' | awk '$2 == "installed" { print $1 }' | sort) \
    > "$workdir/new-packages"
xargs -r apt-mark auto < "$workdir/new-packages" > /dev/null
apt-get autoremove -y --purge
xargs -r apt-mark auto < "$workdir/auto" > /dev/null
rm -rf /var/lib/apt/lists/*

if $patch_openssl && [ -n "${installed[curl]:-}" ]; then
    curl --version | grep "^curl ${CURL_VERSION} .*libcurl/${CURL_VERSION} "
fi
echo "Patched vulnerable bookworm curl packages."
