#!/usr/bin/env bash
set -euo pipefail

echo "[NebulaOS Stage D] building ISO..."

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ISO_ROOT="$ROOT/build/iso_root"
OUT_DIR="$ROOT/build/output"
OUT="$OUT_DIR/nebulaos.iso"

INITDIR="$ROOT/build/initramfs"

# =========================
# CLEAN
# =========================

rm -rf "$ISO_ROOT" "$OUT_DIR" "$INITDIR"

mkdir -p "$ISO_ROOT/boot/grub"
mkdir -p "$OUT_DIR"

# =========================
# KERNEL
# =========================

echo "[NebulaOS] locating kernel..."

KERNEL="$(ls /boot/vmlinuz-* 2>/dev/null | head -n 1)"

if [ -z "${KERNEL:-}" ]; then
    echo "[NebulaOS] ERROR: no kernel found"
    exit 1
fi

echo "[NebulaOS] using kernel: $KERNEL"

sudo cp "$KERNEL" "$ISO_ROOT/boot/vmlinuz"

sudo chown "$USER:$USER" "$ISO_ROOT/boot/vmlinuz"

chmod 644 "$ISO_ROOT/boot/vmlinuz"

# =========================
# INITRAMFS
# =========================

echo "[NebulaOS] building userspace..."

mkdir -p "$INITDIR"/{bin,sbin,etc,proc,sys,dev,mnt/root}

cp /usr/bin/busybox "$INITDIR/bin/busybox"

chmod +x "$INITDIR/bin/busybox"

ln -sf /bin/busybox "$INITDIR/bin/sh"
ln -sf /bin/busybox "$INITDIR/bin/ls"
ln -sf /bin/busybox "$INITDIR/bin/cat"
ln -sf /bin/busybox "$INITDIR/bin/mount"
ln -sf /bin/busybox "$INITDIR/bin/uname"
ln -sf /bin/busybox "$INITDIR/bin/dmesg"
ln -sf /bin/busybox "$INITDIR/bin/sleep"

# =========================
# INIT
# =========================

cat > "$INITDIR/init" <<'EOL'
#!/bin/sh

mount -t proc none /proc
mount -t sysfs none /sys
mount -t devtmpfs none /dev

echo
echo "[NebulaOS] Stage E booting..."
echo

sleep 2

mkdir -p /newroot

mount /dev/sda /newroot || {
    echo "[NebulaOS] mount failed"
    exec sh
}

echo "[NebulaOS] switching root..."

exec switch_root /newroot /init
EOL

chmod +x "$INITDIR/init"

sudo mknod -m 666 "$INITDIR/dev/console" c 5 1 || true

(
    cd "$INITDIR"
    find . | cpio -o -H newc | gzip
) > "$ISO_ROOT/boot/initramfs.img"

# =========================
# GRUB
# =========================

cat > "$ISO_ROOT/boot/grub/grub.cfg" <<'EOL'
set timeout=3
set default=0

menuentry "NebulaOS Stage D" {
    linux /boot/vmlinuz nomodeset vga=791
    initrd /boot/initramfs.img
}
EOL

# =========================
# BUILD ISO
# =========================

echo "[NebulaOS] building ISO..."

grub-mkrescue -o "$OUT" "$ISO_ROOT"

echo
echo "[NebulaOS] BUILD SUCCESS"
echo "[NebulaOS] ISO => $OUT"
