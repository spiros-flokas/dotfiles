# Επαναφορά συστήματος σε νέα εγκατάσταση

Κατάσταση: P (proposed, 2026-11-28). Δεν έχει δοκιμαστεί ως ολόκληρη διαδικασία. Δοκιμασμένο (T) μόνο η επαναφορά δεδομένων του /home (βλ. Δοκιμή Α).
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
Με τον WD αποσυνδεδεμένο. Πριν από partition ή format: `lsblk -f`. Τα βήματα σβήνουν οριστικά τον δίσκο που θα επιλέξεις.
- UEFI, GPT: ESP FAT32 1 GiB στο /boot (fmask=0077,dmask=0077), ext4 στο / με τον υπόλοιπο χώρο.
- pacstrap: base linux linux-lts linux-firmware intel-ucode sudo neovim git man-db man-pages pacman-contrib restic
- genfstab, timezone Europe/Athens, locale en_US.UTF-8 και el_GR.UTF-8, KEYMAP=us, hostname (ίδιο με πριν).
- Root password, systemd-boot, δίκτυο (systemd-networkd με DHCP σε Name=en*, systemd-resolved).
- Χρήστης: `useradd -m -u 1000 -G wheel -s /bin/bash spiros`, `passwd spiros`, sudo για %wheel.
- Reboot, login ως root. Όχι ακόμα login ως spiros.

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
- Boot: από system/boot/ το loader.conf στο /boot/loader/ και τα arch.conf, arch-lts.conf στο /boot/loader/entries/. Πριν από το reboot βάλε το UUID του ΝΕΟΥ root (`findmnt -no UUID /`) και έλεγξε με `bootctl list`. Λόγω timeout 0, κράτα το ISO πρόχειρο.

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

Το Α και το Β μαζί δεν ισοδυναμούν με πλήρη δοκιμή: δεν καλύπτουν το πραγματικό hardware, το boot και τα βήματα 5, 6, 10 στην πράξη.
