# iso (archived)

The installer ISO and `install.sh` now live in the `nixos` repo
(`~/nixos/modules/installer/` + `~/nixos/installer/install.sh`).

Build the ISO from there:

```sh
cd ~/nixos
./build.sh        # nix build .#iso
```

This repo is kept only for history.
