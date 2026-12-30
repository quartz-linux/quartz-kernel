FROM registry.fedoraproject.org/fedora:45
# the kernel's own build dependencies are installed by the build script, since
# they come from whichever kernel source package is being built
RUN dnf -y install rpm-build rpmdevtools dnf-plugins-core openssl \
        gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu && dnf clean all
