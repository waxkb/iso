# iso

Custom minimal NixOS installer ISO with bcachefs support.

The live system uses the current mainline kernel without ZFS, because the
out-of-tree bcachefs module in the default kernel currently fails to compile
against that kernel's inode API.

## Build

```sh
./build.sh
# or
nix build .#nixosConfigurations.iso.config.system.build.isoImage
```

The image is exposed through `./result`.

## Installer

`install.sh` is baked into the ISO at `/etc/nixos-installer/install.sh`:

```sh
sudo bash /etc/nixos-installer/install.sh
```

It:

1. Prompts for hostname, form factor, timezone, keyboard layout, passwords,
   and target disk. Hardware defaults are detected.
2. Detects CPU vendor, GPU vendor(s), laptop/desktop form factor, and Apple
   hardware (DMI vendor/model), which adds `modules/hardware/macbook.nix`.
3. Clones the `waxkb/nixos` flake and lists `modules/optional/*.nix`, asking
   yes/no for each file. Nothing about the optional list is hardcoded.
4. Auto-includes modules declared with `# requires:`.
5. Writes `hosts/<hostname>/{default,configuration,modules,meta}.nix`, the
   generated hardware config, and commits the host so the flake sees it.
6. Optionally adds a `deploy.nodes` entry for the host.
7. Partitions (1G ESP + bcachefs root, plus laptop swap capped at 16G),
   installs, copies the repo to `~/nixos`, symlinks `/etc/nixos`, and stows
   dotfiles.

## MacBooks (mid-2012 MacBookPro9,1 / 10,1)

The live image carries the `b43` Wi-Fi driver, its cut proprietary firmware
(`b43Firmware_6_30_163_46`, unfree) for the Broadcom BCM4331 card, and the
`applesmc`/`hid_apple`/`bcm5974` modules. Wired networking (the non-Retina
models' built-in Broadcom `tg3` Ethernet) works out of the box. For Wi-Fi:

```sh
nmcli device wifi list          # wait ~10s after boot for firmware to load
nmcli device wifi connect <ssid> password <pw>
```

Notes for installing on one:

* Write the ISO to USB with `dd` (or Etcher). Hold `Option` while booting and
  pick the USB stick's `EFI Boot` entry; the same menu later selects the
  installed system.
* Installer detection is automatic: DMI says `Apple Inc.`, so the
  `macbook` hardware module is added, and on dual-GPU models `gpu-nvidia` is
  skipped (the Kepler GT 650M is unsupported and the panel is on Intel).
* `macbook.nix` blacklists `brcmsmac` (it races `b43` for the BCM4331),
  `nouveau`/`nvidia`, enables `mbpfan`, sets `mem_sleep_default=deep`, and
  disables `efi.canTouchEfiVariables` because Mac firmware rejects
  `efibootmgr` writes — systemd-boot's removable fallback
  `/EFI/BOOT/BOOTX64.EFI` takes over.
* The FaceTime HD webcam is not enabled: it needs the out-of-tree
  `facetimehd` module, which does not track current kernels.

Override the source repo for testing with:

```sh
NIXOS_REPO_URL=/path/to/nixos sudo -E bash /etc/nixos-installer/install.sh
```
