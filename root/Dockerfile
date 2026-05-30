FROM ghcr.io/k0sproject/k0s:v1.32.2-k0s.0 AS k0s

FROM ghcr.io/void-linux/void-glibc-full:20260501r1 AS builder

###########################################################
# Image BUILDER
###########################################################

RUN xbps-install -Sy
RUN xbps-install -uy xbps
RUN xbps-install -Sy bash dosfstools e2fsprogs mtools util-linux

COPY ./mkimg.sh /usr/local/bin/mkimg
RUN chmod +x /usr/local/bin/mkimg


###########################################################
# Base RPI Void Root
###########################################################

FROM ghcr.io/void-linux/void-glibc-full:20260501r1 AS controller

ARG GITHUB_USER=rtgnx

RUN xbps-install -Sy
RUN xbps-install -uy xbps

RUN xbps-install -Sy \
    base-system rpi4-base rpi4-kernel rpi-firmware linux-firmware-broadcom \
    e2fsprogs parted iproute2 net-tools iputils openssh wpa_supplicant dhcpcd \
    dnsmasq nfs-utils kmod \
    ca-certificates vsv bash git vim curl docker \
    python3-RPi.GPIO python3-smbus python3-usb python3-pyudev python3-pyroute2


WORKDIR /root/.ssh
ADD --chown=root:root --chmod=0600 \
    "https://github.com/${GITHUB_USER}.keys" \
    /root/.ssh/authorized_keys
RUN ssh-keygen -t ed25519 -C 'pi-cluster' -N '' -f ~/.ssh/id_ed25519
RUN cat $HOME/.ssh/id_ed25519.pub >> $HOME/.ssh/authorized_keys

COPY --from=k0s /usr/local/bin/k0s /usr/bin/k0s


RUN rm -rf /var/cache/xbps/*

RUN echo "pi4b.lab" > /etc/hostname
ADD --chown=root:root --chmod=0755 \
    https://raw.githubusercontent.com/burtyb/clusterhat-image/refs/heads/master/files/usr/sbin/clusterctrl \
    /usr/bin/clusterctrl

ADD --chown=root:root --chmod=0644 \
    https://raw.githubusercontent.com/burtyb/clusterhat-image/refs/heads/master/files/usr/share/clusterctrl/python/xra1200.py \
    /usr/share/clusterctrl/python/xra1200.py

COPY ./controller/etc/ /etc/
COPY ./controller/usr/ /usr/
COPY ./controller/boot/ /boot/
COPY ./common/etc/ /etc/

RUN find /etc/sv \( -name run -o -name check -o -name finish \) -type f -exec chmod +x {} +
RUN find /etc/sv -mindepth 1 -maxdepth 1 -type d -exec ln -sf {} /etc/runit/runsvdir/default/ \;
RUN rm /etc/runit/runsvdir/default/ip6tables
RUN rm /etc/runit/runsvdir/default/iptables
RUN rm /etc/runit/runsvdir/default/rpcblkmapd
RUN rm /etc/runit/runsvdir/default/rpcsvcgssd
RUN rm /etc/runit/runsvdir/default/agetty-console
RUN rm /etc/runit/runsvdir/default/agetty-generic
RUN rm /etc/runit/runsvdir/default/agetty-hvc0
RUN rm /etc/runit/runsvdir/default/agetty-hvsi0
RUN rm /etc/runit/runsvdir/default/agetty-serial
RUN rm /etc/runit/runsvdir/default/agetty-tty1
RUN rm /etc/runit/runsvdir/default/agetty-tty2
RUN rm /etc/runit/runsvdir/default/agetty-tty3
RUN rm /etc/runit/runsvdir/default/agetty-tty4
RUN rm /etc/runit/runsvdir/default/agetty-tty5
RUN rm /etc/runit/runsvdir/default/agetty-tty6
RUN rm /etc/runit/runsvdir/default/agetty-ttyAMA0
RUN rm /etc/runit/runsvdir/default/agetty-ttyS0
RUN rm /etc/runit/runsvdir/default/agetty-ttyUSB0

###################################################



FROM ghcr.io/void-linux/void-glibc-full:20260501r1 AS worker

ARG GITHUB_USER=rtgnx

RUN xbps-install -Sy
RUN xbps-install -uy xbps

RUN xbps-install -Sy \
    base-system rpi4-base rpi4-kernel rpi-firmware linux-firmware-broadcom \
    e2fsprogs parted iproute2 net-tools iputils openssh wpa_supplicant dhcpcd \
    nfs-utils kmod ca-certificates vsv bash git vim curl docker


WORKDIR /root/.ssh
ADD --chown=root:root --chmod=0600 \
    "https://github.com/${GITHUB_USER}.keys" \
    /root/.ssh/authorized_keys

COPY --from=k0s /usr/local/bin/k0s /usr/bin/k0s

COPY --from=controller /root/.ssh/id_ed25519.pub /root/.ssh/controller.pub
COPY --from=controller /root/.ssh/id_ed25519 /root/.ssh/cluster

RUN cat /root/.ssh/controller.pub >> /root/.ssh/authorized_keys

COPY ./worker/etc/ /etc/
COPY ./worker/boot/ /boot/
COPY ./common/etc/ /etc/

RUN find /etc/sv \( -name run -o -name check -o -name finish \) -type f -exec chmod +x {} +
RUN find /etc/sv -mindepth 1 -maxdepth 1 -type d -exec ln -sf {} /etc/runit/runsvdir/default/ \;

RUN rm /etc/runit/runsvdir/default/ip6tables
RUN rm /etc/runit/runsvdir/default/iptables
RUN rm /etc/runit/runsvdir/default/rpcblkmapd
RUN rm /etc/runit/runsvdir/default/rpcsvcgssd
RUN rm /etc/runit/runsvdir/default/agetty-console
RUN rm /etc/runit/runsvdir/default/agetty-generic
RUN rm /etc/runit/runsvdir/default/agetty-hvc0
RUN rm /etc/runit/runsvdir/default/agetty-hvsi0
RUN rm /etc/runit/runsvdir/default/agetty-serial
RUN rm /etc/runit/runsvdir/default/agetty-tty1
RUN rm /etc/runit/runsvdir/default/agetty-tty2
RUN rm /etc/runit/runsvdir/default/agetty-tty3
RUN rm /etc/runit/runsvdir/default/agetty-tty4
RUN rm /etc/runit/runsvdir/default/agetty-tty5
RUN rm /etc/runit/runsvdir/default/agetty-tty6
RUN rm /etc/runit/runsvdir/default/agetty-ttyAMA0
RUN rm /etc/runit/runsvdir/default/agetty-ttyS0
RUN rm /etc/runit/runsvdir/default/agetty-ttyUSB0

RUN rm -rf /var/cache/xbps/*



###################################################




FROM builder AS controller-image

ARG IMAGE_SIZE=1610612736
RUN mkdir -p /src/controller
COPY --from=controller / /src/controller/

#RUN du -h -d 0 /src/controller ; exit 1
RUN IMAGE_SIZE="${IMAGE_SIZE}" mkimg controller /src/controller

FROM builder AS worker-image

ARG IMAGE_SIZE=1610612736
RUN mkdir -p /src/worker
COPY --from=worker / /src/worker/
#RUN du -h -d 0 /src/worker ; exit 1
RUN IMAGE_SIZE="${IMAGE_SIZE}" mkimg worker /src/worker

FROM scratch
COPY --from=controller-image /controller.img /
COPY --from=worker-image /worker.img /
