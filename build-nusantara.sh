#!/usr/bin/env bash
set -Eeuo pipefail

WORKDIR="${WORKDIR:-$PWD/build/nusantara}"
CACHE_DIR="${CACHE_DIR:-$PWD/cache}"
ISO_URL="${ISO_URL:-https://releases.ubuntu.com/noble/ubuntu-24.04.5.1-desktop-amd64.iso}"
ISO_NAME="$(basename "$ISO_URL")"
SOURCE_ISO="$CACHE_DIR/$ISO_NAME"
OUTPUT_ISO="${OUTPUT_ISO:-$PWD/Nusantara-Linux-24.04.5-amd64.iso}"
DISTRO_NAME="Nusantara Linux"
DISTRO_VERSION="24.04.5 LTS"
VOLID="NUSANTARA_24_04_5_AMD64"

mkdir -p "$CACHE_DIR" "$WORKDIR"

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Perintah diperlukan tidak ditemukan: $1" >&2
    exit 1
  }
}

require_cmd curl
require_cmd xorriso
require_cmd unsquashfs
require_cmd mksquashfs

if [[ ! -f "$SOURCE_ISO" ]]; then
  echo "Mengunduh Ubuntu 24.04.5.1 desktop..."
  curl -fL --retry 3 --continue-at - "$ISO_URL" -o "$SOURCE_ISO.part"
  mv "$SOURCE_ISO.part" "$SOURCE_ISO"
fi

echo "Memeriksa sumber ISO..."
xorriso -indev "$SOURCE_ISO" -pvd_info >/dev/null

EXTRACT_DIR="$WORKDIR/extracted"
SQUASH_DIR="$WORKDIR/squashfs-root"
SOURCE_SQUASH="$EXTRACT_DIR/casper/minimal.squashfs"
NEW_SQUASH="$WORKDIR/minimal.squashfs"

if [[ ! -d "$EXTRACT_DIR" ]]; then
  mkdir -p "$EXTRACT_DIR"
  echo "Mengekstrak ISO sumber..."
  xorriso -osirrox on -indev "$SOURCE_ISO" -extract / "$EXTRACT_DIR"
fi

if [[ ! -f "$WORKDIR/.nusantara-unpacked" || ! -d "$SQUASH_DIR" ]]; then
  echo "Membongkar filesystem live..."
  sudo -A rm -rf -- "$SQUASH_DIR"
  sudo -A unsquashfs -d "$SQUASH_DIR" "$SOURCE_SQUASH"
  touch "$WORKDIR/.nusantara-unpacked"
fi

echo "Menerapkan identitas Nusantara..."
cat > "$WORKDIR/nusantara-branding.sh" <<'BRANDING'
#!/usr/bin/env bash
set -Eeuo pipefail

cat > /etc/os-release <<'EOF'
NAME="Nusantara Linux"
PRETTY_NAME="Nusantara Linux 24.04.5 LTS"
VERSION="24.04.5 LTS"
VERSION_ID="24.04"
VERSION_CODENAME=bhineka
ID=nusantara
ID_LIKE="ubuntu debian"
HOME_URL="https://ubuntu.com/"
SUPPORT_URL="https://help.ubuntu.com/"
BUG_REPORT_URL="https://bugs.launchpad.net/ubuntu/"
EOF

cat > /etc/lsb-release <<'EOF'
DISTRIB_ID=Nusantara
DISTRIB_RELEASE=24.04
DISTRIB_CODENAME=bhineka
DISTRIB_DESCRIPTION="Nusantara Linux 24.04.5 LTS"
EOF

printf 'nusantara\n' > /etc/hostname
sed -i 's/^127\.0\.1\.1.*/127.0.1.1\tnusantara/' /etc/hosts || true
printf 'Nusantara Linux 24.04.5 LTS \\n \\l\n\n' > /etc/issue
printf 'Nusantara Linux 24.04.5 LTS\n\n' > /etc/issue.net

mkdir -p /etc/dconf/db/local.d /etc/dconf/profile
cat > /etc/dconf/profile/user <<'EOF'
user-db:user
system-db:local
EOF
cat > /etc/dconf/db/local.d/00-nusantara <<'EOF'
[org/gnome/desktop/background]
picture-uri='file:///usr/share/backgrounds/nusantara-default.svg'
picture-uri-dark='file:///usr/share/backgrounds/nusantara-default.svg'
picture-options='zoom'

[org/gnome/desktop/screensaver]
picture-uri='file:///usr/share/backgrounds/nusantara-default.svg'
EOF
dconf update

mkdir -p /etc/skel/Pictures
BRANDING

cat > "$WORKDIR/nusantara-default.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">
  <defs>
    <linearGradient id="sky" x2="0" y2="1">
      <stop offset="0" stop-color="#092C5C"/>
      <stop offset="0.62" stop-color="#0D4F8A"/>
      <stop offset="1" stop-color="#F0A23A"/>
    </linearGradient>
  </defs>
  <rect width="1920" height="1080" fill="url(#sky)"/>
  <circle cx="1500" cy="250" r="110" fill="#F6C453" opacity=".9"/>
  <path d="M0 720 C280 590 520 820 820 680 C1120 540 1380 780 1920 610 L1920 1080 L0 1080Z" fill="#18392B"/>
  <path d="M0 820 C340 700 580 900 900 770 C1240 635 1500 850 1920 730 L1920 1080 L0 1080Z" fill="#092A1C"/>
  <g transform="translate(110 745)" fill="#FFFFFF">
    <circle cx="90" cy="42" r="42"/>
    <rect x="64" y="84" width="52" height="180" rx="26"/>
  </g>
  <text x="245" y="830" fill="#FFFFFF" font-family="DejaVu Sans, sans-serif" font-size="112" font-weight="bold">NUSANTARA</text>
  <text x="250" y="895" fill="#F5D28A" font-family="DejaVu Sans, sans-serif" font-size="38">Linux untuk Indonesia</text>
</svg>
SVG

sudo -A cp "$WORKDIR/nusantara-branding.sh" "$SQUASH_DIR/tmp/nusantara-branding.sh"
sudo -A chmod 0755 "$SQUASH_DIR/tmp/nusantara-branding.sh"
sudo -A cp "$WORKDIR/nusantara-default.svg" "$SQUASH_DIR/usr/share/backgrounds/nusantara-default.svg"

sudo -A mountpoint -q "$SQUASH_DIR/proc" || sudo -A mount -t proc proc "$SQUASH_DIR/proc"
sudo -A mountpoint -q "$SQUASH_DIR/sys" || sudo -A mount -t sysfs sys "$SQUASH_DIR/sys"
sudo -A mountpoint -q "$SQUASH_DIR/dev" || sudo -A mount --bind /dev "$SQUASH_DIR/dev"
sudo -A mountpoint -q "$SQUASH_DIR/dev/pts" || sudo -A mount --bind /dev/pts "$SQUASH_DIR/dev/pts"
trap 'sudo -A umount -l "$SQUASH_DIR/dev/pts" 2>/dev/null || true; sudo -A umount -l "$SQUASH_DIR/dev" 2>/dev/null || true; sudo -A umount -l "$SQUASH_DIR/sys" 2>/dev/null || true; sudo -A umount -l "$SQUASH_DIR/proc" 2>/dev/null || true' EXIT

sudo -A chroot "$SQUASH_DIR" /tmp/nusantara-branding.sh

sudo -A rm -f "$SQUASH_DIR/tmp/nusantara-branding.sh"
sudo -A umount -l "$SQUASH_DIR/dev/pts" 2>/dev/null || true
sudo -A umount -l "$SQUASH_DIR/dev" 2>/dev/null || true
sudo -A umount -l "$SQUASH_DIR/sys" 2>/dev/null || true
sudo -A umount -l "$SQUASH_DIR/proc" 2>/dev/null || true
trap - EXIT

cat > "$WORKDIR/grub-nusantara.cfg" <<'EOF'
set timeout=30

loadfont unicode
set menu_color_normal=white/black
set menu_color_highlight=black/light-gray

menuentry "Coba atau Instal Nusantara Linux" {
  set gfxpayload=keep
  linux /casper/vmlinuz --- quiet splash
  initrd /casper/initrd
}

menuentry "Nusantara Linux (safe graphics)" {
  set gfxpayload=keep
  linux /casper/vmlinuz nomodeset --- quiet splash
  initrd /casper/initrd
}

if [ "$grub_platform" = "efi" ]; then
  menuentry "Boot from next volume" {
    exit 1
  }
  menuentry "UEFI Firmware Settings" {
    fwsetup
  }
else
  menuentry "Test memory" {
    linux16 /boot/memtest86+x64.bin
  }
fi
EOF

sudo -A cp "$WORKDIR/grub-nusantara.cfg" "$EXTRACT_DIR/boot/grub/grub.cfg"
printf '%s\n' "Nusantara Linux 24.04.5 LTS amd64" \
  | sudo -A tee "$EXTRACT_DIR/.disk/info" >/dev/null
sudo -A sed -i \
  -e 's/Ubuntu Desktop (minimized)/Nusantara Linux (minimal)/' \
  -e 's/A minimal but usable Ubuntu Desktop./Desktop Nusantara yang ringan dan siap digunakan./' \
  -e 's/A full featured Ubuntu Desktop./Desktop Nusantara dengan aplikasi lengkap./' \
  -e 's/Ubuntu Desktop/Nusantara Linux/g' \
  "$EXTRACT_DIR/casper/install-sources.yaml"

echo "Menulis ulang filesystem Nusantara..."
if [[ ! -f "$WORKDIR/.squashfs-repacked" ]]; then
  sudo -A mksquashfs "$SQUASH_DIR" "$NEW_SQUASH" \
    -comp xz -b 1M -Xdict-size 1M -noappend
  sudo -A mv "$NEW_SQUASH" "$SOURCE_SQUASH"
  touch "$WORKDIR/.squashfs-repacked"
fi

echo "Memperbarui ukuran filesystem..."
printf '%s\n' "$(sudo -A du -sx --block-size=1 "$SQUASH_DIR" | cut -f1)" \
  | sudo -A tee "$EXTRACT_DIR/casper/minimal.size" >/dev/null

echo "Memperbarui checksum MD5..."
cd "$EXTRACT_DIR"
find . -type f ! -path './md5sum.txt' -print0 | sort -z \
  | sudo -A xargs -0 md5sum > "$WORKDIR/md5sum.txt"
sudo -A mv "$WORKDIR/md5sum.txt" "$EXTRACT_DIR/md5sum.txt"

echo "Membuat ISO bootable..."
mkdir -p "$(dirname "$OUTPUT_ISO")"
sudo -A xorriso -as mkisofs \
  -r -V "$VOLID" -iso-level 3 \
  --grub2-mbr "--interval:local_fs:0s-15s:zero_mbrpt,zero_gpt:$SOURCE_ISO" \
  --protective-msdos-label -partition_cyl_align off -partition_offset 16 \
  --mbr-force-bootable \
  -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b \
  "--interval:local_fs:12196856d-12207015d::$SOURCE_ISO" \
  -appended_part_as_gpt -iso_mbr_part_type a2a0d0ebe5b9334487c068b6b72699c7 \
  -joliet -joliet-long -rational-rock \
  -full-iso9660-filenames \
  -b boot/grub/i386-pc/eltorito.img \
  -c boot.catalog \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  --grub2-boot-info \
  -eltorito-alt-boot \
  -e "--interval:appended_partition_2_start_3049214s_size_10160d:all::$SOURCE_ISO" \
  -no-emul-boot -boot-load-size 10160 \
  -o "$OUTPUT_ISO" "$EXTRACT_DIR"

echo "Selesai: $OUTPUT_ISO"
ls -lh "$OUTPUT_ISO"
