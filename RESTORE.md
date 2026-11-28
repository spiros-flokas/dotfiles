# Επαναφορά συστήματος σε νέα εγκατάσταση

Κατάσταση: P (proposed, 2026-11-28). Δεν έχει δοκιμαστεί ως ολόκληρη διαδικασία. Δοκιμασμένα (T): η επαναφορά δεδομένων του /home (Δοκιμή Α) και σε VM τα βήματα 1, 4, 7, 8, με τους περιορισμούς της Δοκιμής Β.
Στόχος: το σημερινό σύστημα σε νέο ή καθαρό δίσκο. Αποφάσεις και σκεπτικό: DECISIONS.md.

## Προϋποθέσεις (εκτός υπολογιστή)
- Αντίγραφο αυτού του αρχείου.
- Κωδικός του restic.
- Arch ISO σε USB (ή δεύτερος υπολογιστής για να φτιαχτεί).
- Λογαριασμός Cisco, αν δεν υπάρχει το .deb του Packet Tracer στο backup.
- Ο WD με το repo /mnt/wd/restic-repo. Χωρίς αυτόν δεν επανέρχονται τα δεδομένα.

## Προετοιμασία στο σημερινό σύστημα
- `cd ~/dotfiles && pacman -Qqem > aurlist.txt` (σήμερα: brave-origin-bin, packettracer).
- Το .deb του Packet Tracer να βρίσκεται σε φάκελο του /home που μπαίνει στο backup.
- Τα boot configs στο system/boot/ να είναι ενημερωμένα.
- Commit, push και ένα νέο backup.

## 1. Βασική εγκατάσταση (από το ISO)
Κατάσταση: T σε VM (2026-11-28, αναφορά χρήστη). Αδοκίμαστο σε πραγματικό hardware.
Με τον WD αποσυνδεδεμένο. Στις εντολές: /dev/sdX ο νέος δίσκος, sdX1 και sdX2 τα partitions (στο VM: vda, vda1, vda2).

Έλεγχος δίσκου (μέγεθος, μοντέλο, mountpoints). Αν υπάρχει αμφιβολία, σταμάτα:

    lsblk -o NAME,SIZE,TYPE,MODEL,FSTYPE,MOUNTPOINTS

ΚΑΤΑΣΤΡΟΦΙΚΟ: σβήνουν τον πίνακα partitions και τα filesystems του /dev/sdX.

    parted --script /dev/sdX mklabel gpt mkpart ESP fat32 1MiB 1025MiB set 1 esp on mkpart root ext4 1025MiB 100%
    mkfs.fat -F 32 /dev/sdX1
    mkfs.ext4 /dev/sdX2

Mount και βάση (genfstab μόνο μία φορά):

    mount /dev/sdX2 /mnt
    mount --mkdir -o fmask=0077,dmask=0077 /dev/sdX1 /mnt/boot
    pacstrap -K /mnt base linux linux-lts linux-firmware intel-ucode sudo neovim git man-db man-pages pacman-contrib restic
    genfstab -U /mnt >> /mnt/etc/fstab
    cat /mnt/etc/fstab            # / και /boot, με fmask=0077,dmask=0077 στο /boot
    arch-chroot /mnt

Μέσα στο chroot:

    ln -sf /usr/share/zoneinfo/Europe/Athens /etc/localtime
    hwclock --systohc
    sed -i -E 's/^#(en_US.UTF-8 UTF-8|el_GR.UTF-8 UTF-8)/\1/' /etc/locale.gen
    locale-gen
    echo 'LANG=en_US.UTF-8' > /etc/locale.conf
    echo 'KEYMAP=us' > /etc/vconsole.conf
    echo 'arch' > /etc/hostname
    passwd
    useradd -m -u 1000 -G wheel -s /bin/bash spiros
    passwd spiros
    passwd -S spiros               # δεύτερο πεδίο P. Στη δοκιμή VM ο χρήστης έμεινε χωρίς κωδικό
    echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/10-wheel
    chmod 440 /etc/sudoers.d/10-wheel
    visudo -c
    id spiros

Αρχείο /etc/systemd/network/20-wired.network:

    [Match]
    Name=en*

    [Network]
    DHCP=yes

    systemctl enable systemd-networkd systemd-resolved systemd-timesyncd
    exit

Εκτός chroot:

    ln -sf ../run/systemd/resolve/stub-resolv.conf /mnt/etc/resolv.conf
    arch-chroot /mnt bootctl install
    arch-chroot /mnt mkinitcpio -P

Boot entries. Το περιεχόμενο είναι εδώ, ώστε το πρώτο boot να μην εξαρτάται από το backup (αντίγραφο του dotfiles/system/boot/, 2026-11-28). Αν αλλάξουν τα αρχεία, ενημερώνεται και αυτή η ενότητα.

/mnt/boot/loader/loader.conf (αντικαθιστά το υπάρχον):

    default arch.conf
    timeout 0
    editor no

/mnt/boot/loader/entries/arch.conf:

    title Arch Linux
    linux /vmlinuz-linux
    initrd /initramfs-linux.img
    options root=UUID=NEW_UUID rw

/mnt/boot/loader/entries/arch-lts.conf:

    title Arch Linux (LTS)
    linux /vmlinuz-linux-lts
    initrd /initramfs-linux-lts.img
    options root=UUID=NEW_UUID rw

Αντικατάσταση του NEW_UUID και έλεγχος:

    NEW=$(findmnt -no UUID /mnt); echo "$NEW"      # όχι κενό
    sed -i "s/NEW_UUID/$NEW/" /mnt/boot/loader/entries/arch*.conf
    grep -H options /mnt/boot/loader/entries/arch*.conf
    arch-chroot /mnt bootctl list
    umount -R /mnt
    reboot

Login ως root (όχι ακόμα ως spiros) και έλεγχοι:

    findmnt /
    findmnt /boot
    cat /proc/cmdline
    systemctl --failed
    ping -c 3 archlinux.org

## 2. Σύνδεση του WD
    lsblk -f                      # βρες το partition με label WD
    mkdir -p /mnt/wd
    mount -o ro /dev/sdX1 /mnt/wd
    restic -r /mnt/wd/restic-repo --no-lock snapshots
Διάλεξε snapshot ID από πριν από το πρόβλημα. Όχι `latest` στα τυφλά.

## 3. Επαναφορά /home και /etc
Γράφει πάνω στα αρχεία του νέου /home/spiros. Μόνο σε νέα εγκατάσταση.

    restic -r /mnt/wd/restic-repo --no-lock restore <ID>:/home/spiros --target /home/spiros --verify
    restic -r /mnt/wd/restic-repo --no-lock restore <ID>:/etc --target /root/restore-etc

Έλεγχος: `ls -la /home/spiros` (ιδιοκτήτης spiros, symlinks προς dotfiles) και:

    stat -c '%U:%G %a' /home/spiros     # αναμένεται spiros:spiros 700

Αν ο ιδιοκτήτης είναι λάθος: `chown spiros:spiros /home/spiros` (χωρίς -R). Στη Δοκιμή Α ο φάκελος προορισμού, που δεν προϋπήρχε, έμεινε root:root 700.
Δεν χρειάζεται git clone ούτε stow: τα dotfiles και τα symlinks περιλαμβάνονται στο /home.

## 4. Πακέτα από repos
Ερωτήσεις providers: για jack στη δοκιμή VM επιλέχθηκε το default. Για 32-bit Vulkan: lib32-vulkan-radeon.
- Σύγκρινε: `diff /etc/pacman.conf /root/restore-etc/pacman.conf`. Πέρασε με το χέρι Color, ParallelDownloads και [multilib]. Όχι ακόμα το [wimpysworld].
- `pacman -Syu`
- Το sidra εξαιρείται, γιατί χωρίς το repo του η εντολή αποτυγχάνει ολόκληρη:

      grep -vx sidra /home/spiros/dotfiles/pkglist.txt | pacman -S --needed -

- `chsh -s /usr/bin/zsh spiros`

## 5. Ρυθμίσεις /etc (αρχείο προς αρχείο, με diff)
Αντιγράφονται όσα διαφέρουν και τα χρειάζεσαι:
- systemd/network/
- systemd/resolved.conf.d/10-no-multicast.conf
- systemd/zram-generator.conf

Εύρεση υπόλοιπων διαφορών: `diff -rq /etc /root/restore-etc`.
ΔΕΝ αντιγράφονται: fstab, passwd, shadow, group, gshadow, machine-id, pacman.d/gnupg, ούτε ολόκληρο το /etc.
- /etc/resolv.conf: symlink στο /run/systemd/resolve/stub-resolv.conf.

## 6. WD, backup και boot
- Στο νέο /etc/fstab πρόσθεσε:

      UUID=52a3d7cb-2935-4aef-b5a7-faafc7681580 /mnt/wd ext4 defaults,noatime,noauto,nofail,x-systemd.automount,x-systemd.idle-timeout=10min 0 0

- Από /home/spiros/dotfiles/system/: restic-backup στο /usr/local/bin (755), το .service και το .timer στο /etc/systemd/system.
- /root/restic-password από τον password manager (chmod 600).
- Boot: έγινε στο βήμα 1. Λόγω timeout 0, κράτα το ISO πρόχειρο.

## 7. Υπηρεσίες
    systemctl enable systemd-networkd systemd-resolved systemd-timesyncd fstrim.timer paccache.timer
Το restic-backup.timer όχι ακόμα. Τα user units του PipeWire ενεργοποιούνται από τα πακέτα (έλεγχος στο βήμα 9).

## 8. AUR (ως spiros)
Χρειάζεται base-devel (`sudo pacman -S --needed base-devel`). Διάβασε κάθε PKGBUILD πριν το build.

    git clone https://aur.archlinux.org/brave-origin-bin.git
    cd brave-origin-bin && less PKGBUILD && makepkg -si

- packettracer: ίδια διαδικασία. Πριν το makepkg, το .deb της Cisco μπαίνει στον φάκελο του PKGBUILD. Το όνομα και το checksum πρέπει να ταιριάζουν με το τρέχον PKGBUILD, που μπορεί να ζητά νεότερη έκδοση από αυτή που έχεις.
- Κλώνοι σε νέο φάκελο (π.χ. ~/aur), αφού τυχόν παλιοί έρχονται με την επαναφορά.

## 9. Reboot και έλεγχοι
- Login ως spiros στο tty1: ξεκινά το Sway.
- `systemctl --failed`, `systemctl --user --failed`: κενά.
- Δίκτυο, ήχος (`wpctl status`), ελληνικά, wallpaper, Fn πλήκτρα, Firefox, Brave, Steam.
- dwl: `start-dwl` από tty. Αν δεν τρέχει λόγω νεότερων βιβλιοθηκών, νέο build στο ~/src/dwl (DWL.md).
- `swapon --show` (zram), `ss -tulpn` (τίποτα εκτός loopback).

## 10. Τελευταίο: ενεργοποίηση backup
Μόνο όταν όλα τα παραπάνω είναι σωστά.

    sudo systemctl daemon-reload
    sudo umount /mnt/wd          # φεύγει το προσωρινό read-only mount
    sudo systemctl start mnt-wd.automount
    sudo systemctl start restic-backup.service
    systemctl status restic-backup.service --no-pager
    sudo systemctl enable --now restic-backup.timer

Το service τρέχει και forget --prune. Μετά: `rm -rf /root/restore-etc` ως root (περιέχει και το παλιό shadow).

## Εκ των υστέρων (προαιρετικό)
- Sidra: προσθήκη του repo [wimpysworld] και του key του (SigLevel = Required, βλ. DECISIONS.md), `sudo pacman -Syu sidra`. Workaround: SIDRA.md. Μέχρι τότε το XF86Tools στο Sway δεν ανοίγει τίποτα.
- Μην ξαναγράψεις το pkglist.txt πριν την εγκατάστασή του, αλλιώς το sidra θα φύγει από τη λίστα.

## Δεν επανέρχονται
- ~/.cache και ~/.local/share/Steam: τα παιχνίδια ξανακατεβαίνουν. Saves μόνο εκεί, χωρίς cloud, χάνονται.
- Ό,τι υπάρχει μόνο εκτός /home και /etc.

## Δοκιμή χωρίς εφεδρικό δίσκο (P)
Α. Δεδομένα, στο σημερινό σύστημα, χωρίς να αλλάζουν τα υπάρχοντα αρχεία. Πρώτα `df -h /var/tmp`. Ο φάκελος προορισμού να μην υπάρχει ήδη.

    sudo restic -r /mnt/wd/restic-repo --password-file /root/restic-password restore <ID>:/home/spiros --target /var/tmp/restore-test --verify
    sudo diff -rq --no-dereference -x .cache -x Steam /home/spiros /var/tmp/restore-test > /tmp/restore-diff.txt 2>&1

Μετά τον έλεγχο: `sudo rm -rf /var/tmp/restore-test` (σβήνει μόνο το δοκιμαστικό αντίγραφο, πρόσεξε τη διαδρομή).

Αποτέλεσμα (T, 2026-11-28, μαζί με το ~/keep):
- Επαναφορά 16076 αρχείων/φακέλων (58.862 GiB) σε 20:26. Verify 13992 αρχείων σε 3:41, χωρίς σφάλμα στην έξοδο που στάλθηκε.
- Στη λίστα της ρίζας: ιδιοκτήτης spiros στα περιεχόμενα, σωστά symlinks .zshrc και .zprofile.
- diff: exit 1, 54 γραμμές. 50 σε διαδρομές Firefox/Brave (φιλτραρίστηκαν, από όσες φάνηκαν ήταν αρχεία του profile που διέφεραν, δεν ελέγχθηκαν όλες). Οι άλλες 4: ad-state του Spotify, dwl.log, .zsh_history και το fifo .steam/steam.pipe (το diff δεν συγκρίνει περιεχόμενο fifo). Συμβατές με αλλαγές μετά το backup.
- Δεν καλύπτει: .cache και φακέλους Steam (εξαιρέθηκαν από το diff), /etc, εκκίνηση εφαρμογών από το επαναφερμένο αντίγραφο.

Β. Βήματα 1, 4, 7, 8 σε VM με UEFI, με αντίγραφο μόνο των dotfiles. Χωρίς πρόσβαση του VM στον WD.

Στήσιμο: πακέτα qemu-base qemu-ui-gtk edk2-ovmf (προσωρινά, μην ξαναγράψεις το pkglist.txt όσο υπάρχουν). Δίσκος 30G και OVMF_VARS στο ~/.cache/vm (εκτός backup).

    qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 4G \
      -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
      -drive if=pflash,format=raw,file=OVMF_VARS.4m.fd \
      -drive file=test.qcow2,format=qcow2,if=virtio \
      -cdrom archlinux-*x86_64.iso \
      -nic user,model=virtio-net-pci \
      -virtfs local,path=$HOME/dotfiles,mount_tag=dotfiles,security_model=none,readonly=on \
      -vga std -display gtk

Μετά την εγκατάσταση χωρίς τη γραμμή -cdrom. Dotfiles μέσα στο VM (όχι κάτω από το /mnt):

    mkdir -p /run/dot && mount -t 9p -o trans=virtio,ro dotfiles /run/dot

Στο dwl το παράθυρο θέλει monocle (DWL.md).

Αποτελέσματα βημάτων 4, 7, 8 (T, 2026-11-28, αναφορά χρήστη):
- 4: multilib, pacman -Syu και η λίστα χωρίς sidra. Δεν έλειπε κανένα πακέτο, shell zsh, 22G ελεύθερα στον δίσκο των 30G.
- 7: κανένα failed unit, system και user units enabled, δίκτυο.
- 8: μόνο brave-origin-bin, όλα ΟΚ.
- Δεν δοκιμάστηκαν: packettracer, σύγκριση με /root/restore-etc, εκκίνηση desktop, εφαρμογών και ήχου.

Αποτέλεσμα βήματος 1 (T, 2026-11-28): boot από τον εικονικό δίσκο με τα entries αντιγραμμένα από τα dotfiles και νέο UUID (η πληκτρολόγησή τους από τον οδηγό, με το NEW_UUID, δεν δοκιμάστηκε), σωστά mounts και cmdline, κανένα failed unit, δίκτυο.

Το Α και το Β μαζί δεν ισοδυναμούν με πλήρη δοκιμή: δεν καλύπτουν το πραγματικό hardware και boot, ούτε τα βήματα 2, 3 (από live σύστημα με το /home στη θέση του), 5, 6, 9 και 10.
