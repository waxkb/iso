{
  description = "Custom NixOS Installer ISO with Bcachefs Support";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
    }:
    {
      nixosConfigurations.iso = nixpkgs.lib.nixosSystem {
        # Change "x86_64-linux" to "aarch64-linux" if your Chromebook uses an ARM processor
        system = "x86_64-linux";

        modules = [
          # Official minimal installation CD profile, using the current mainline
          # kernel and explicitly without ZFS. The bcachefs module in the default
          # 6.18 kernel does not compile against that kernel's inode API, while
          # the same module builds against linuxPackages_latest.
          "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal-new-kernel-no-zfs.nix"

          (
            {
              pkgs,
              ...
            }:
            {
              # The live kernel needs bcachefs so the target can be formatted.
              boot.supportedFilesystems = [ "bcachefs" ];

              # Older MacBooks (mid-2012, Broadcom BCM4331): b43 is the only
              # workable Wi-Fi driver, and its firmware is unfree so it is not
              # covered by the profile's enableRedistributableFirmware. Without
              # it the live ISO has no Wi-Fi at all on these machines (wired
              # tg3 still works, and Retina models need a Thunderbolt dongle).
              # The installed system gets the same setup from
              # modules/hardware/macbook.nix, which install.sh auto-selects.
              nixpkgs.config.allowUnfree = true;
              hardware.firmware = [ pkgs.b43Firmware_6_30_163_46 ];

              boot.kernelModules = [
                "applesmc"
                "b43"
                "bcm5974"
                "hid_apple"
              ];

              # brcmsmac claims the same PCI id as b43 and can win the race;
              # nouveau hangs the Mac's Kepler dGPU while the panel is on Intel.
              boot.blacklistedKernelModules = [
                "brcmsmac"
                "nouveau"
                "nvidia"
              ];

              boot.extraModprobeConfig = ''
                options hid_apple fnmode=2
              '';

              environment.etc."nixos-installer/install.sh".source = ./install.sh;

              # Everything install.sh shells out to, beyond what the minimal ISO
              # already carries. The installer loops over module files itself;
              # it does not need python or any repo-specific tooling.
              environment.systemPackages = with pkgs; [
                bcachefs-tools
                curl
                dmidecode
                dosfstools # mkfs.vfat
                efibootmgr
                git
                iw # wireless debugging (b43 on MacBooks)
                gptfdisk # sgdisk
                openssl # openssl passwd -6
                parted # partprobe
                pciutils # lspci
                usbutils
                util-linux # lsblk, wipefs, mount, swapon, udevadm
                whois # mkpasswd
              ];

              # Keep NetworkManager enabled for easy Wi-Fi connectivity in the installer
              networking.networkmanager.enable = true;
            }
          )
        ];
      };
    };
}
