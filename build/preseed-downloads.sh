#!/usr/bin/env bash
# Pre-seed ONIE's download cache so a build survives the dead OCP mirror
# (mirror.opencompute.org, removed from DNS) and several stale upstream
# fallback URLs it exposes.
#
# Two problem classes, both fixed the same way -- stage a sha1-verified copy
# into $DOWNLOADDIR, where fetch-package then logs "Using cached ..." and skips
# the network:
#
#   1. crosstool-NG companion tools (autoconf, gcc, binutils, ...). xtools.make
#      fetches these with ONLY $(CROSSTOOL_ONIE_MIRROR) -- no upstream fallback
#      -- so a mirror outage aborts the toolchain build outright.
#
#   2. ONIE's own packages whose committed upstream fallback is now broken:
#      popt (rpm5.org 429), util-linux (kernel.org path moved), lvm2
#      (fedorahosted retired), efibootmgr/efivar (release URL template 404s),
#      dosfstools (host gone), dmidecode/parted/grub (ftp/host unreachable),
#      mtd-utils (gitweb snapshot gone).
#
# Every file is checked against the sha1 ONIE commits under upstream/, so a
# wrong, truncated, or HTML-error-page "download" is rejected.
#
# The tarball name must match ONIE's own *_TARBALL exactly: that name is what
# selects the .sha1 to verify against, and ONIE has renamed several of these
# over time (dosfstools, lvm2, mtd-utils). A name ONIE no longer uses fails
# with "no sha1 reference" even when the bytes are correct.
#
# Usage:
#   ONIE_DIR=~/onie-build/onie bash build/preseed-downloads.sh
#
# Env:
#   ONIE_DIR   path to the ONIE source tree (default: ~/onie-build/onie)
#   GCC_VERSION  toolchain gcc version to seed for (default: 8.3.0, the
#                kvm_x86_64 default). Only 8.3.0 is wired up here.
set -euo pipefail

ONIE_DIR="${ONIE_DIR:-$HOME/onie-build/onie}"
GCC_VERSION="${GCC_VERSION:-8.3.0}"

DOWNLOADDIR="$ONIE_DIR/build/download"
UPSTREAMDIR="$ONIE_DIR/upstream"

[ -d "$ONIE_DIR" ] || { echo "ERROR: ONIE source tree not found: $ONIE_DIR" >&2; exit 1; }
[ -d "$UPSTREAMDIR" ] || { echo "ERROR: ONIE upstream/ dir not found: $UPSTREAMDIR" >&2; exit 1; }
mkdir -p "$DOWNLOADDIR"

# <tarball> <url1> [url2 ...]
# The sha1 committed in $UPSTREAMDIR/<tarball>.sha1 is the source of truth;
# URLs are candidates tried in order until one verifies.
COMPONENTS=(
"autoconf-2.69.tar.xz https://mirrors.kernel.org/gnu/autoconf/autoconf-2.69.tar.xz https://ftp.gnu.org/gnu/autoconf/autoconf-2.69.tar.xz"
"automake-1.15.1.tar.xz https://mirrors.kernel.org/gnu/automake/automake-1.15.1.tar.xz https://ftp.gnu.org/gnu/automake/automake-1.15.1.tar.xz"
"duma_2_5_15.tar.gz https://downloads.sourceforge.net/project/duma/duma/2.5.15/duma_2_5_15.tar.gz https://phoenixnap.dl.sourceforge.net/project/duma/duma/2.5.15/duma_2_5_15.tar.gz"
"gettext-0.19.8.1.tar.xz https://mirrors.kernel.org/gnu/gettext/gettext-0.19.8.1.tar.xz https://ftp.gnu.org/gnu/gettext/gettext-0.19.8.1.tar.xz"
"libelf-0.8.13.tar.gz https://fossies.org/linux/misc/old/libelf-0.8.13.tar.gz https://distfiles.gentoo.org/distfiles/libelf-0.8.13.tar.gz"
"libiconv-1.15.tar.gz https://mirrors.kernel.org/gnu/libiconv/libiconv-1.15.tar.gz https://ftp.gnu.org/gnu/libiconv/libiconv-1.15.tar.gz"
"libtool-2.4.6.tar.xz https://mirrors.kernel.org/gnu/libtool/libtool-2.4.6.tar.xz https://ftp.gnu.org/gnu/libtool/libtool-2.4.6.tar.xz"
"ltrace_0.7.3.orig.tar.bz2 http://deb.debian.org/debian/pool/main/l/ltrace/ltrace_0.7.3.orig.tar.bz2 https://snapshot.debian.org/archive/debian/20160101T034014Z/pool/main/l/ltrace/ltrace_0.7.3.orig.tar.bz2"
"m4-1.4.18.tar.xz https://mirrors.kernel.org/gnu/m4/m4-1.4.18.tar.xz https://ftp.gnu.org/gnu/m4/m4-1.4.18.tar.xz"
"make-4.2.1.tar.bz2 https://mirrors.kernel.org/gnu/make/make-4.2.1.tar.bz2 https://ftp.gnu.org/gnu/make/make-4.2.1.tar.bz2"
"ncurses-6.0.tar.gz https://mirrors.kernel.org/gnu/ncurses/ncurses-6.0.tar.gz https://ftp.gnu.org/gnu/ncurses/ncurses-6.0.tar.gz"
)

if [ "$GCC_VERSION" = "8.3.0" ]; then
    COMPONENTS+=(
"binutils-2.32.tar.bz2 https://mirrors.kernel.org/gnu/binutils/binutils-2.32.tar.bz2 https://ftp.gnu.org/gnu/binutils/binutils-2.32.tar.bz2"
"expat-2.2.6.tar.bz2 https://github.com/libexpat/libexpat/releases/download/R_2_2_6/expat-2.2.6.tar.bz2 https://downloads.sourceforge.net/project/expat/expat/2.2.6/expat-2.2.6.tar.bz2"
"gcc-8.3.0.tar.xz https://mirrors.kernel.org/gnu/gcc/gcc-8.3.0/gcc-8.3.0.tar.xz https://ftp.gnu.org/gnu/gcc/gcc-8.3.0/gcc-8.3.0.tar.xz"
"gdb-7.12.1.tar.xz https://mirrors.kernel.org/gnu/gdb/gdb-7.12.1.tar.xz https://ftp.gnu.org/gnu/gdb/gdb-7.12.1.tar.xz"
"gmp-6.1.2.tar.xz https://mirrors.kernel.org/gnu/gmp/gmp-6.1.2.tar.xz https://ftp.gnu.org/gnu/gmp/gmp-6.1.2.tar.xz https://gmplib.org/download/gmp/gmp-6.1.2.tar.xz"
"isl-0.20.tar.xz https://libisl.sourceforge.io/isl-0.20.tar.xz https://sourceware.org/pub/gcc/infrastructure/isl-0.20.tar.bz2"
"mpc-1.1.0.tar.gz https://mirrors.kernel.org/gnu/mpc/mpc-1.1.0.tar.gz https://ftp.gnu.org/gnu/mpc/mpc-1.1.0.tar.gz"
"mpfr-4.1.0.tar.xz https://mirrors.kernel.org/gnu/mpfr/mpfr-4.1.0.tar.xz https://ftp.gnu.org/gnu/mpfr/mpfr-4.1.0.tar.xz https://www.mpfr.org/mpfr-4.1.0/mpfr-4.1.0.tar.xz"
"strace-4.26.tar.xz https://github.com/strace/strace/releases/download/v4.26/strace-4.26.tar.xz https://strace.io/files/4.26/strace-4.26.tar.xz"
"zlib-1.2.11.tar.xz https://downloads.sourceforge.net/project/libpng/zlib/1.2.11/zlib-1.2.11.tar.xz https://sourceforge.net/projects/libpng/files/zlib/1.2.11/zlib-1.2.11.tar.xz/download"
    )
else
    echo "ERROR: GCC_VERSION=$GCC_VERSION not supported by this seed list (only 8.3.0)." >&2
    exit 1
fi

# ONIE's own packages whose committed upstream fallback URL is dead/stale.
# Sources below were each verified to match the sha1 under upstream/.
COMPONENTS+=(
"popt-1.16.tar.gz https://sources.buildroot.net/popt/popt-1.16.tar.gz"
"util-linux-2.37.2.tar.xz https://mirrors.edge.kernel.org/pub/linux/utils/util-linux/v2.37/util-linux-2.37.2.tar.xz https://mirrors.kernel.org/pub/linux/utils/util-linux/v2.37/util-linux-2.37.2.tar.xz"
"LVM2.2.02.105.tgz https://sourceware.org/pub/lvm2/releases/LVM2.2.02.105.tgz https://mirrors.kernel.org/sourceware/lvm2/releases/LVM2.2.02.105.tgz"
"efibootmgr-16.tar.bz2 https://github.com/rhboot/efibootmgr/releases/download/16/efibootmgr-16.tar.bz2"
"efivar-37.tar.bz2 https://github.com/rhboot/efivar/releases/download/37/efivar-37.tar.bz2"
"dosfstools_3.0.26.orig.tar.xz https://snapshot.debian.org/archive/debian/20140307T220401Z/pool/main/d/dosfstools/dosfstools_3.0.26.orig.tar.xz https://web.archive.org/web/2id_/http://mirror.opencompute.org/onie/dosfstools-3.0.26.tar.xz"
"dmidecode-3.1.tar.xz https://web.archive.org/web/2id_/http://download.savannah.gnu.org/releases/dmidecode/dmidecode-3.1.tar.xz"
"parted-3.1.tar.xz https://mirrors.kernel.org/gnu/parted/parted-3.1.tar.xz https://ftp.gnu.org/gnu/parted/parted-3.1.tar.xz"
"grub-2.04.tar.xz https://mirrors.kernel.org/gnu/grub/grub-2.04.tar.xz https://ftp.gnu.org/gnu/grub/grub-2.04.tar.xz"
"e4c8885bddac201ba0ef88560d6444f39e1ff870.tar.gz http://github.com/sigma-star/mtd-utils/archive/e4c8885bddac201ba0ef88560d6444f39e1ff870.tar.gz https://codeload.github.com/lgirdk/mtd-utils/tar.gz/e4c8885bddac201ba0ef88560d6444f39e1ff870"
)

verify_sha1() {
    # $1 = file path, $2 = expected tarball name (for the .sha1 under upstream/)
    local file="$1" name="$2" sha1file="$UPSTREAMDIR/$2.sha1"
    [ -f "$sha1file" ] || { echo "    no sha1 reference ($sha1file); cannot verify"; return 2; }
    local expected
    expected="$(awk '{print $1}' "$sha1file")"
    local actual
    actual="$(sha1sum "$file" | awk '{print $1}')"
    [ "$expected" = "$actual" ]
}

ok=0 skipped=0 failed=0
failed_names=()

for entry in "${COMPONENTS[@]}"; do
    # shellcheck disable=SC2206
    parts=($entry)
    name="${parts[0]}"
    urls=("${parts[@]:1}")
    dest="$DOWNLOADDIR/$name"

    if [ -f "$dest" ] && verify_sha1 "$dest" "$name"; then
        echo "== $name: already staged and verified, skipping"
        skipped=$((skipped + 1))
        continue
    fi

    got=no
    for url in "${urls[@]}"; do
        echo "== $name: fetching $url"
        tmp="$(mktemp "$DOWNLOADDIR/.$name.XXXXXX")"
        if wget --no-verbose --tries=2 --timeout=20 -O "$tmp" "$url"; then
            if verify_sha1 "$tmp" "$name"; then
                mv -f "$tmp" "$dest"
                echo "   OK -> $dest"
                got=yes
                break
            else
                echo "   sha1 mismatch from $url, trying next"
            fi
        else
            echo "   download failed from $url, trying next"
        fi
        rm -f "$tmp"
    done

    if [ "$got" = yes ]; then
        ok=$((ok + 1))
    else
        echo "   !! FAILED to obtain a verified $name"
        failed=$((failed + 1))
        failed_names+=("$name")
    fi
done

echo
echo "=== preseed summary: $ok fetched, $skipped already present, $failed failed ==="
if [ "$failed" -gt 0 ]; then
    printf '   missing: %s\n' "${failed_names[*]}"
    echo "   place verified tarball(s) in: $DOWNLOADDIR" >&2
    exit 1
fi
