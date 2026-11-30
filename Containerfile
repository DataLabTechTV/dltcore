ARG BASE_TAG=stable


FROM registry.fedoraproject.org/fedora-minimal:45 AS builder

RUN microdnf install -y checkpolicy policycoreutils && \
    microdnf clean all

WORKDIR /src
COPY system_files/usr/share/selinux/packages/sshd_libvirt.te .

RUN checkmodule -M -m -o sshd_libvirt.mod sshd_libvirt.te && \
    semodule_package -o sshd_libvirt.pp -m sshd_libvirt.mod


FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files
COPY --from=builder /src/sshd_libvirt.pp \
    /system_files/usr/share/selinux/packages/sshd_libvirt.pp


FROM ghcr.io/ublue-os/ucore-hci:${BASE_TAG}

COPY cosign.pub /etc/pki/containers/datalabtechtv.pub

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

RUN semodule -i /usr/share/selinux/packages/sshd_libvirt.pp

RUN bootc container lint
