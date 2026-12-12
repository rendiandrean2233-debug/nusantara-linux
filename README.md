# Nusantara Linux

# 📥 Download ISO

👉 **[Download Nusantara-Linux-24.04.5-amd64.iso (5,8 GB)](https://drive.google.com/file/d/1Ds3l3JUqpFhQW883R1mDIIuGKwt--A54/view?usp=drive_link)**

---

Proyek ini membuat ISO desktop Nusantara Linux berbasis Ubuntu 24.04 LTS.

## Hasil

- Arsitektur: amd64
- Gaya: desktop live plus installer
- Basis: Ubuntu 24.04.5.1
- Nama ISO: `Nusantara-Linux-24.04.5-amd64.iso`

## Persyaratan

- Linux amd64
- Ruang disk sekitar 20 GB
- Koneksi internet
- Hak `sudo`
- Paket: `curl`, `xorriso`, `squashfs-tools`

## Membuat ISO

```bash
chmod +x build-nusantara.sh
./build-nusantara.sh
```

ISO hasil berada di folder proyek bernama `Nusantara-Linux-24.04.5-amd64.iso`.

## Menambah atau mengubah branding

Logo dan identitas versi berada di:

- `build-nusantara.sh`
- wallpaper bawaan: `nusantara-default.svg`
- identitas OS dan GRUB: dibuat otomatis oleh skrip

Untuk membangun ulang setelah mengubah konfigurasi, hapus folder `build/nusantara/squashfs-root` dan `build/nusantara/extracted` beserta penanda `build/nusantara/.nusantara-unpacked` dan `build/nusantara/.squashfs-repacked`, lalu jalankan skrip lagi.
