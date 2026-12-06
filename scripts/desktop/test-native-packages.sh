#!/usr/bin/env bash
# Exercise the package manager, loader, playback library and desktop entry outside
# the build image. Both containers run on the native architecture of their runner.
set -euo pipefail
dist=$(realpath "${1:?package directory}"); checks=$(realpath scripts/desktop)
for distro in debian:13-slim fedora:44; do
  docker run --rm -v "$dist:/packages:ro" -v "$checks:/checks:ro" "$distro" bash -euc '
    export DEBIAN_FRONTEND=noninteractive LIBGL_ALWAYS_SOFTWARE=1
    if command -v apt-get >/dev/null; then
      apt-get update -qq
      apt-get install -y --no-install-recommends /packages/*.deb xvfb xauth xdotool dbus-x11 libgl1-mesa-dri fonts-dejavu-core python3 gnome-keyring passwd util-linux
    else
      dnf install -y --setopt=install_weak_deps=False /packages/*.rpm xorg-x11-server-Xvfb xorg-x11-xauth xdotool dbus-daemon mesa-dri-drivers dejavu-sans-fonts python3 gnome-keyring shadow-utils util-linux
    fi
    python3 /checks/verify-mpv.py libmpv.so.2
    useradd -m guest
    export XDG_RUNTIME_DIR=/tmp/xdg; install -d -m700 -o guest "$XDG_RUNTIME_DIR"
    Xvfb :42 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & xv=$!; trap "kill $xv || :" EXIT
    export DISPLAY=:42
    for i in {1..60}; do [[ -S /tmp/.X11-unix/X42 ]] && break; sleep .2; done
    # Same unprivileged desktop user, with and without Secret Service.
    runuser -u guest -- dbus-run-session --config-file=/checks/no-keyring-bus.conf -- bash /checks/linux-window.sh /usr/bin/vesper-media
    runuser -u guest -- dbus-run-session -- bash /checks/linux-window.sh /usr/bin/vesper-media
  '
done
