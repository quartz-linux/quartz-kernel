#!/bin/sh
# cross-builds the patched fedora kernel rpms for the googlebook in a container.
# usage: kernel/build.sh            newest fedora kernel
#        KERNEL_VERSION=7.3.11-300.fc45 kernel/build.sh
# rpms land in kernel/out, logs and the build tree in kernel/work.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
# the board patches still come from the community repo's tree
patches=${QUARTZ_REF:-$here/../../ref/hp-googlebook-linux}/gentoo/etc/portage/patches/sys-kernel/gentoo-kernel

podman build -q -t quartz-kernel-build "$here" > /dev/null
mkdir -p "$here/work" "$here/out"
podman run --rm \
	-e KERNEL_VERSION="${KERNEL_VERSION:-}" \
	-e PATCHSET="${PATCHSET:-}" \
	-v "$here:/kernel:ro" -v "$patches:/patches:ro" \
	-v "$here/work:/work" -v "$here/out:/out" \
	quartz-kernel-build bash /kernel/build-in-container.sh
