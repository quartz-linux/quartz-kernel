#!/bin/bash
# runs inside the fedora container: rebuilds fedora's kernel source package for
# aarch64 with the googlebook patches and config added. see build.sh.
set -euo pipefail

top=/work/rpmbuild
rm -rf "$top"
mkdir -p /work/srpm "$top"
cd /work/srpm
# KERNEL_VERSION picks a specific build, e.g. 7.3.11-300.fc45. default is the newest.
ls kernel-${KERNEL_VERSION:-}*.src.rpm > /dev/null 2>&1 || dnf -q -y download --source "kernel${KERNEL_VERSION:+-$KERNEL_VERSION}"
srpm=$(ls -v kernel-${KERNEL_VERSION:-}*.src.rpm | tail -n 1)
echo "building from $srpm"
rpm -i --define "_topdir $top" "$srpm" 2> /dev/null

# fedora leaves these two files empty as the place for local patches and config
# the community board patches first, then our own on top
# PATCHSET picks another directory of our patches, for trying a different
# approach without disturbing the main set (the release tag gets its name too)
set=${PATCHSET:-patches}
cat /patches/*.patch /kernel/$set/*.patch > "$top/SOURCES/linux-kernel-test.patch"
cat /kernel/kernel-local.quartz >> "$top/SOURCES/kernel-local"
# a release tag of our own, so the packages can't be mistaken for fedora's
# kernel/revision gets bumped by hand whenever the patches or config change, so
# a rebuild of the same fedora kernel installs as an update
rev=$(cat /kernel/revision)
[ "$set" = patches ] || rev=$rev$(echo "${set#patches-}" | tr -cd a-z0-9)
# not "quartz": fedora's kernel-install script takes any version containing
# "rt" for a realtime kernel and then won't make it the default boot entry
sed -i "s/^# define buildid .local/%define buildid .qz$rev/" "$top/SPECS/kernel.spec"
grep -q "^%define buildid .qz$rev" "$top/SPECS/kernel.spec"

# one kernel instead of six, and nothing that can't be cross-built. the uki and
# dtbloader steps run dracut and efi tools for the build machine's architecture.
opts=(--define "_topdir $top" --target aarch64 --with cross
      --without debug --without debuginfo --without doc --without perf --without tools
      --without libperf --without ynl --without selftests --without arm64_16k
      --without arm64_64k --without realtime --without kabichk --without headers
      --without cross_headers --without kernel_abi_stablelists --without efiuki
      --without dtbloader)

# rpmbuild knows the build dependencies for exactly these options and this
# target, so ask it what's missing until nothing is. dnf builddep on the spec
# would evaluate the arch conditionals for the build machine instead.
missing() {
    rpmbuild -br "${opts[@]}" "$top/SPECS/kernel.spec" 2>&1 | sed -n 's/^\t\(.*\) is needed by .*/\1/p'
}
while deps=$(missing); [ -n "$deps" ]; do
    echo "$deps" | xargs -d '\n' dnf -q -y install
done

rpmbuild -bb "${opts[@]}" "$top/SPECS/kernel.spec" > /work/build.log 2>&1
mkdir -p /out
cp "$top"/RPMS/aarch64/*.rpm /out/
ls -la /out
