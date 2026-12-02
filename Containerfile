ARG BASE_TAG=stable


FROM registry.fedoraproject.org/fedora-minimal:45 AS builder

RUN microdnf install -y checkpolicy policycoreutils && \
    microdnf clean all

WORKDIR /src

COPY build_files/sshd_libvirt.te .

RUN checkmodule -M -m -o sshd_libvirt.mod sshd_libvirt.te && \
    semodule_package -o sshd_libvirt.pp -m sshd_libvirt.mod

RUN checkmodule -M -m -o pcp_nsresource.mod pcp_nsresource.te && \
    semodule_package -o pcp_nsresource.pp -m pcp_nsresource.mod

FROM scratch AS ctx

COPY build_files /
COPY system_files /system_files

COPY --from=builder /src/*.pp /system_files/usr/share/selinux/packages


FROM ghcr.io/ublue-os/ucore-hci:${BASE_TAG}

COPY cosign.pub /etc/pki/containers/datalabtechtv.pub

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

RUN semodule -i /usr/share/selinux/packages/sshd_libvirt.pp
RUN semodule -i /usr/share/selinux/packages/pcp_nsresource.pp

RUN bootc container lint
