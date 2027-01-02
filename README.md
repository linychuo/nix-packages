# nix-packages

Prebuilt third-party packages that have no upstream flake and are not in
nixpkgs. Each package is built by CI and pushed to a Cachix cache, so the
local machine can pull the prebuilt store path instead of building it.

## Layout

```
flake.nix                  # auto-discovers every packages/*.nix
packages/
  openidea.nix             # openidea: wraps the official release .deb
  switchblade.nix          # switchblade: wraps the upstream Linux binary
  crypt.nix                # crypt: builds the Blood source with baseline x86-64
  vena.nix                 # vena: wraps the linychuo/vena release tarball
  harmonyos-sans.nix       # Huawei HarmonyOS Sans SC font
.github/workflows/build.yml
```

WindInput is not a `packages/*.nix` file: it is a flake input
(`windinput.url = "github:huanfeng/WindInput"`) wrapped in `flake.nix`. The
wrapper adds the `wayland` addon dependency and pins a compatible
`wind-setting` revision (WindInput 0.137.0 expects the `any-file` feature
that its own lock file predates). Because it is an input, its version lives
in `flake.lock`, not in a package file.

Adding a package: drop a `packages/<name>.nix` that takes `pkgs` and returns
a derivation. It is picked up automatically.

## CI

`.github/workflows/build.yml` runs daily at 06:00 UTC and on manual dispatch:

1. Fetches the latest `l0ng-ai/openidea` release tag. If it differs from the
   pinned `version`, recomputes the `.deb` hash, updates
   `packages/openidea.nix`, and commits + pushes.
2. Fetches the latest `anomalyco/switchblade` release tag. If it differs from
   the pinned `version`, recomputes the Linux binary and icon hashes, updates
   `packages/switchblade.nix`, and commits + pushes.
3. Fetches the latest `linychuo/vena` release tag. If it differs from the
   pinned `version`, downloads the release tarball, recomputes its recursive
   hash, updates `packages/vena.nix`, and commits + pushes.
4. Fetches the latest stable `huanfeng/WindInput` release tag and pins the
   `windinput` input to it with
   `nix flake lock --override-input windinput github:huanfeng/WindInput/<tag>`.
   If `flake.lock` changes, commits + pushes.
5. Builds `packages.x86_64-linux.openidea`, `packages.x86_64-linux.switchblade`,
   `packages.x86_64-linux.vena` and `packages.x86_64-linux.harmonyos-sans`.
6. Builds `packages.x86_64-linux.windinput` in a separate step.
7. Pushes each closure (`nix path-info -r`) to Cachix.

A separate `vena` CI job also builds and pushes `packages.x86_64-linux.vena`
on its own, so Vena cache updates are not blocked by a WindInput build
failure.

`packages/crypt.nix` is built in a separate `crypt` CI job as well. Unlike
the other packages it compiles Crypt v0.3.12 from source with the pinned
Blood toolchain and explicitly links for baseline x86-64 (no AVX2/BMI), so
the resulting binary also runs on older CPUs.

Required repository configuration:

| Type | Name | Value |
|---|---|---|
| Variable | `CACHIX_CACHE` | Cachix cache name, e.g. `ivannix` |
| Secret | `CACHIX_AUTH_TOKEN` | Cachix write token |

Manual dispatch always builds, so the first run seeds the cache even when
the version is already current.

## Local usage

Add the cache as a substituter (NixOS):

```nix
nix.extraOptions = ''
  extra-substituters = https://<cache>.cachix.org
  extra-trusted-public-keys = <cache>-1:<public-key>
'';
```

Then consume the package:

```nix
inputs.nix-packages.url = "github:linychuo/nix-packages";
# ...
home.packages = [
  inputs.nix-packages.packages.x86_64-linux.openidea
  inputs.nix-packages.packages.x86_64-linux.vena
];
```

Update to a new upstream release:

```sh
nix flake update nix-packages
sudo nixos-rebuild switch --flake .#ivan
```

> Cache hits require the nixpkgs revision to match the one CI used. When
> bumping nixpkgs locally, bump it in this repo too (or expect one local
> rebuild after the channel moves).
