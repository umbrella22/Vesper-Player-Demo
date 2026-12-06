#!/usr/bin/env bash
# Package the actual Release bundle, never a smoke-test entrypoint.
set -euo pipefail
version=${1:?version}; arch=${2:?x64 or arm64}; out=$(realpath -m "${3:?output dir}")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
case "$arch:$(uname -m)" in
 x64:x86_64) deb=amd64; rpm=x86_64; expected='Advanced Micro Devices X86-64'; tool_id=715388534; tool_sha=e8c1169c4af66c3184d7ee110713d4be04befe671fa358e2c1591ee840553b03; rt_id=657374641; rt_sha=617aa77314d57c8b8e4fae9c3f0b35af7b30d5529cb69e98f64f92510ed98a46;;
 arm64:aarch64) deb=arm64; rpm=aarch64; expected=AArch64; tool_id=715388203; tool_sha=d6a061996de690434996c2a523eafedd0a23780aaf02d69ce364537e71607e94; rt_id=657373827; rt_sha=9a72a744d221576c9347ec074243acc5c3c7568896b12714e0e82e9f0bf47900;;
 *) echo "Native Linux builder required: $arch / $(uname -m)" >&2; exit 1;;
esac
bundle="build/linux/$arch/release/bundle"
for e in "$bundle/vesper_media" "$bundle/lib/libvesper_desktop.so"; do LC_ALL=C readelf -h "$e" | grep -F "$expected"; done
# Check the final executable, not just the CMake link command.
LC_ALL=C readelf -d "$bundle/vesper_media" | awk '/NEEDED/ && /libgcc_s.so.1/ {gcc=NR} /NEEDED/ && /libflutter_linux_gtk.so/ {engine=NR} END {exit !(gcc && engine && gcc<engine)}'
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
root="$work/root"; icon=macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png
mkdir -p "$out" "$root/opt/vesper-media" "$root/usr/bin" "$root/usr/share/applications" "$root/usr/share/icons/hicolor/256x256/apps"
cp -a "$bundle/." "$root/opt/vesper-media/"
ln -s ../../opt/vesper-media/vesper_media "$root/usr/bin/vesper-media"
python3 scripts/desktop/notices.py "$root/opt/vesper-media/licenses"
install -m644 "$icon" "$root/usr/share/icons/hicolor/256x256/apps/vesper-media.png"
cat >"$root/usr/share/applications/vesper-media.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Vesper
Comment=Browse and play media
Exec=vesper-media
Icon=vesper-media
Terminal=false
Categories=AudioVideo;Player;
EOF
desktop-file-validate "$root/usr/share/applications/vesper-media.desktop"
prefix="vesper-v$version-linux-$arch"
# Native packages use distro-maintained GTK / libsecret / libmpv.
mkdir "$root/DEBIAN"
cat >"$root/DEBIAN/control" <<EOF
Package: vesper-media
Version: $version
Architecture: $deb
Maintainer: Vesper contributors <umbrella22@users.noreply.github.com>
Section: video
Priority: optional
Depends: libc6 (>= 2.39), libstdc++6, libgles2, libegl1, libgtk-3-0t64 | libgtk-3-0, libsecret-1-0, libsqlite3-0, libmpv2 (>= 0.40)
Recommends: gnome-keyring | keepassxc-full | kwallet6d
Homepage: https://github.com/umbrella22/Vesper-Player-Demo
Description: Vesper desktop media player
 Browse and play videos in a window with the Vesper playback SDK.
EOF
dpkg-deb --root-owner-group --build "$root" "$out/$prefix.deb"
test "$(dpkg-deb -f "$out/$prefix.deb" Architecture)" = "$deb"
test "$(dpkg-deb -f "$out/$prefix.deb" Version)" = "$version"
mv "$root/DEBIAN" "$work/control"
mkdir -p "$work/rpmbuild"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}
cat >"$work/vesper.spec" <<EOF
Name: vesper-media
Version: $version
Release: 1
Summary: Vesper desktop media player
License: Apache-2.0
URL: https://github.com/umbrella22/Vesper-Player-Demo
BuildArch: $rpm
Requires: gtk3, libsecret, mpv-libs >= 0.40
Recommends: (gnome-keyring or kf6-kwallet or keepassxc)
Requires: libmpv.so.2()(64bit), libsqlite3.so.0()(64bit), libGLESv2.so.2()(64bit), libEGL.so.1()(64bit)
%global private_dsos ^lib(app|flutter_linux_gtk|flutter_secure_storage_linux_plugin|screen_retriever_linux_plugin|vesper_desktop|vesper_player_desktop_plugin|window_manager_plugin)[.]so
%global __provides_exclude %{private_dsos}
%global __requires_exclude %{private_dsos}
%global __os_install_post %{nil}
%description
Browse and play videos in a window with the Vesper playback SDK.
%install
mkdir -p %{buildroot}
cp -a "$root/." %{buildroot}/
%files
/opt/vesper-media
/usr/bin/vesper-media
/usr/share/applications/vesper-media.desktop
/usr/share/icons/hicolor/256x256/apps/vesper-media.png
EOF
rpmbuild -bb --define "_topdir $work/rpmbuild" "$work/vesper.spec"
cp "$work/rpmbuild/RPMS/$rpm/"*.rpm "$out/$prefix.rpm"
test "$(rpm -qp --qf '%{ARCH}:%{VERSION}' "$out/$prefix.rpm")" = "$rpm:$version"
# AppImage: include the dynamically loaded playback engine and its library closure.
# Keep the system C runtime and graphics drivers on the host.
app="$work/AppDir"; mkdir -p "$app/usr"
cp -a "$root/opt/vesper-media" "$app/usr/vesper"
cp "$root/usr/share/applications/vesper-media.desktop" "$app/vesper-media.desktop"
cp "$icon" "$app/vesper-media.png"
ln -s vesper-media.png "$app/.DirIcon"
cp scripts/desktop/AppRun "$app/AppRun"; chmod +x "$app/AppRun"
python3 scripts/desktop/linux-runtime.py "$app/usr/vesper"
fetch() {
  curl -fLsS --retry 4 --max-time 180 -H 'Accept: application/octet-stream' "https://api.github.com/repos/AppImage/$1/releases/assets/$2" -o "$4"
  printf '%s  %s\n' "$3" "$4" | sha256sum -c -
}
fetch appimagetool "$tool_id" "$tool_sha" "$work/appimagetool"
fetch type2-runtime "$rt_id" "$rt_sha" "$work/runtime"
chmod +x "$work/appimagetool"
mkdir "$work/tool" "$work/test"
(cd "$work/tool"; "$work/appimagetool" --appimage-extract >/dev/null)
ARCH="$rpm" "$work/tool/squashfs-root/AppRun" --runtime-file "$work/runtime" "$app" "$out/$prefix.AppImage"
chmod +x "$out/$prefix.AppImage"
(cd "$work/test"; "$out/$prefix.AppImage" --appimage-extract >/dev/null)
test -f "$work/test/squashfs-root/usr/vesper/runtime/libmpv.so.2"
cmp "$bundle/lib/libapp.so" "$work/test/squashfs-root/usr/vesper/lib/libapp.so"
# Verify the real libmpv API, including the closure extracted from the image.
runtime="$work/test/squashfs-root/usr/vesper/runtime"
LD_LIBRARY_PATH="$runtime" python3 scripts/desktop/verify-mpv.py "$runtime/libmpv.so.2"
export XDG_DATA_HOME="$work/home/data" XDG_CONFIG_HOME="$work/home/config" XDG_CACHE_HOME="$work/home/cache"
xvfb-run -a dbus-run-session -- bash scripts/desktop/linux-window.sh "$work/test/squashfs-root/AppRun"
(cd "$out"; for f in "$prefix".{deb,rpm,AppImage}; do sha256sum "$f" >"$f.sha256"; done)
