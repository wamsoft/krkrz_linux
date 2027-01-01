<!-- source_hash: 7194e7f9f16e -->
# krkrz_linux — Kirikiri Z for Linux

[日本語](README.md) | English

A wrapper repository for building Linux distributions that bundle the Kirikiri Z (krkrz) engine with
a title's data. Builds run in a container of Valve's Steam Linux Runtime 3.0 "sniper" SDK.

- The engine and plugin sources come from [krkrz_dev](https://github.com/wamsoft/krkrz_dev) through
  `KRKRZ_BASE`. This repository holds only the Linux-specific build and packaging
  (the same layout as [krkrz_android](https://github.com/wamsoft/krkrz_android) / krkrz_web / krkrz_ios)
- The per-title settings (`linux-config.json`) and assets can live in a separate folder (the project
  folder). This repository can also be built on its own as the bundled sample (the krkrz_dev core demo)
- `cmake` (plugin configuration) and `assetPack` (asset collection) share their format with
  krkrz_android / krkrz_ios / krkrz_gdk / krkrz_web
- The sniper SDK is Debian 11 / glibc 2.31. The resulting binaries run on SteamOS, the Steam Linux
  Runtime, and common distributions with glibc 2.31 or later (the baseline is
  `src/core/doc/LinuxBuild.md` in krkrz_dev)
- The output is a ready-to-run folder and a tar.gz of it. Steam depots, itch.io, GOG and so on can
  use this folder as is

The background on distribution formats, RPATH, the save data location, how to check on a Steam Deck
and so on is in the krkrz_dev documentation
[Linux Distribution Packages](https://wamsoft.github.io/krkrz_dev/en/topics/core/linux_package/)
(the source is `doc/topics/core/linux_package.md` in krkrz_dev).

## Requirements

| Requirement | Notes |
|---|---|
| docker | Must be usable with user privileges |
| sniper build image | `deckbuild-sniper`, created with `bash deckbuild/deckbuild.sh image` in [steamdev](https://github.com/wamsoft/steamdev) (set the environment variable `KRKRZ_LINUX_IMAGE` to use an image with another name) |
| `KRKRZ_BASE` | The parent folder of krkrz_dev (the same convention as krkrz_android). Submodules must be initialized |
| python3 | Needs only the standard library (it also runs with python 3.9 inside the container) |
| GNU Make | To use the Makefile. Calling `python3 tools/krkrz_linux.py <command>` directly does the same |

## Setup

1. Clone krkrz_dev and this repository into the same folder

   ```
   <KRKRZ_BASE>/
   ├── krkrz_dev/        ← git clone --recursive https://github.com/wamsoft/krkrz_dev.git
   └── krkrz_linux/      ← this repository
   ```

2. Set the environment variable `KRKRZ_BASE` to their parent folder
3. Create the sniper build image (`deckbuild-sniper`) with `bash deckbuild/deckbuild.sh image` in steamdev

## Building and running

```bash
export KRKRZ_BASE=~/kirikiri           # where ~/kirikiri/krkrz_dev is

# package the sample (the krkrz_dev core demo)
make all
# → build/linux/package/krkrz-sample/            ready-to-run folder
#   build/linux/dist/krkrz-sample-1.0.0-linux-x86_64.tar.gz

./build/linux/package/krkrz-sample/krkrz-sample   # with no arguments, finds data/ automatically and starts

PROJECT_DIR=/path/to/mygame make -C /path/to/krkrz_linux all   # your own project folder
```

| Task | Command |
|---|---|
| Build + assemble + make the tar.gz | `make all` |
| Individual steps (configure/build/install, assemble the package folder, make the tar.gz) | `make build` / `make stage` / `make package` |
| Clean up (also removes the docker volume of the build tree) | `make clean` |
| Build with the local toolchain without the container (needs `VCPKG_ROOT`) | `make native` |

What `make native` produces depends on the local glibc, so use it only for checking behavior.

## Project folder (PROJECT_DIR)

As with krkrz_android, this repository is a shared build system; the settings and assets of the
title you build can live in a separate folder.

| Variable | Meaning |
|---|---|
| `BUILD_SYSTEM_DIR` | This repository (fixed) |
| `PROJECT_DIR` | The project folder. `${PROJECT_DIR}/linux-config.json` is read and output goes to `${PROJECT_DIR}/build/linux/`. When not set, this repository itself (the sample) |
| `KRKRZ_BASE` | The parent folder of krkrz_dev |

`${...}` and relative paths in `linux-config.json` are based on `PROJECT_DIR`.

## linux-config.json

The file at the root of the repository is both the sample and the template.

| Key | Meaning |
|---|---|
| `name` / `version` | Display name / version (included in the tar.gz name) |
| `exeName` | The executable name (krkrz's `KRKRZ_EXE_NAME`). `<exeName>.cf` uses this name too |
| `orgName` / `appName` | Organization name / app name that decide **the save data location**. Written to `<exeName>.cf` as `orgname` / `appname` ([Save data location](#save-data-location)) |
| `arch` | `x64` (default) / `arm64` ([arm64](#arm64-handhelds--hako-os)) |
| `cmake.buildType` | `Release` (default) / `Debug` |
| `cmake.options` | Additional CMake variables (`{"MASTER": "ON"}` and so on) |
| `cmake.pluginFolders` / `plugins` / `staticPlugins` | Plugin search folders / plugins to build (folder names) / plugins to link statically (format shared by the wrappers) |
| `config.options` | Additional options written to `<exeName>.cf` (names without the leading `-`) |
| `desktop` | The freedesktop `.desktop` file and icon (`id` / `comment` / `categories` / `icon`) |
| `assetPack` | Asset collection (format shared by the wrappers: `mirror` / `flatten`, `include` / `exclude`, **first one wins**) |
| `package.formats` | `dir` / `tar` (AppImage and others are not implemented yet) |

For the format of `cmake` / `assetPack` / `${...}` path expansion, see
[Shared settings of the platform wrappers](https://wamsoft.github.io/krkrz_dev/en/topics/core/platform_config/)
on the documentation site.

## Package contents

```
krkrz-sample/
  krkrz-sample              executable (RPATH = $ORIGIN)
  libSDL3.so.0, libSDL3.so.0.x.y
  plugin/*.so               plugins (RPATH = $ORIGIN:$ORIGIN/..)
  krkrz-sample.cf           orgname / appname and others
  <desktop id>.desktop, <desktop id>.svg
  license.txt, licenses/
  data/ or data.xp3         found automatically when started with no arguments
```

- The bundled SDL3 and the .so files the plugins depend on are resolved through RPATH (`$ORIGIN`,
  DT_RPATH), so neither `LD_LIBRARY_PATH` nor a launch script is needed. The bundled copies are used
  even when started from Steam
- The first-one-wins order is "engine files → generated files (.cf / .desktop / icon) → `assetPack`"

## Save data location

The default data location of the Linux krkrz is **`~/.local/share/<orgname>/<appname>/`**
(under `$XDG_DATA_HOME` if it is set). Choosing `orgName` / `appName` for each title puts them in
`<exeName>.cf`, which gives each title its own folder. Nothing is written next to the executable, so it
works even from a read-only location (AppImage, Flatpak, `/opt` and so on).

When using **Steam Cloud**, set the Linux root in Steamworks Auto-Cloud to `LinuxXdgDataHome`
(= `~/.local/share`) and the subdirectory to `<orgname>/<appname>`.

This default is a krkrz_dev change from 2026-10 (it used to be `savedata` next to the executable).
If saves from the old default remain next to the executable, a warning prompting migration appears in
the startup log.

## xp3 archives

As with krkrz_android, xp3 archives are **made in advance on the title side and brought in** (this
repository does not make them). Put the `*.xp3` you made in `archive/` and the `flatten` entry of the
sample's `assetPack` places it at the top of the package (`data.xp3` is found automatically). If the
title has its own tool, for example with encryption, use that. Plain xp3 archives without encryption
can be made with `krkrxp3`, a standard tool of krkrz_dev (`src/tools/krkrz_tools`; it also builds on
Linux).

## Checking on a Steam Deck

The output folder can be sent to a Deck as is with [steamdev](https://github.com/wamsoft/steamdev).

```bash
steamdev -d <deck> deploy --gameid krkrz_sample \
    --dir build/linux/package/krkrz-sample --command "./krkrz-sample" --start
```

A gameid may contain only alphanumerics, `_` and `.` (no hyphens). The sample was confirmed to run
on a Steam Deck (SteamOS 3.8.16, native) on 2026-10-06 (all 24 scenes ok with `-demotest`, the
bundled SDL3 was loaded, and the save location was `/home/deck/.local/share/wamsoft/krkrz-sample/`).

## arm64 (handhelds / hako-os)

You can also make aarch64 binaries for hako-os (Debian 13 "trixie" arm64), which runs on devices such
as the Retroid Pocket Mini. The build runs on an x86_64 machine in a container with Debian trixie and the
aarch64 cross compiler, so glibc and the system libraries match the device.

Setup: make the `deckbuild-rpmini` image with `bash deckbuild/deckbuild.sh -T rpmini image` in steamdev.

```bash
export KRKRZ_BASE=~/kirikiri

# package the sample (the core demo) for arm64
make all ARCH=arm64
# → build/linux-arm64/package/krkrz-sample/      ready-to-run folder
#   build/linux-arm64/dist/krkrz-sample-1.0.0-linux-aarch64.tar.gz

# send it to the device, register it as an app and start it
make deploy ARCH=arm64

# your own title (you can also write "arch": "arm64" in linux-config.json)
PROJECT_DIR=/path/to/mygame make -C /path/to/krkrz_linux all deploy ARCH=arm64
```

- `ARCH=arm64` (`--arch arm64` / the environment variable `KRKRZ_LINUX_ARCH`) overrides `arch` in
  `linux-config.json`. The output goes to `build/linux-arm64/`, so it can sit next to x64 (`build/linux/`)
- For arm64, `SDL_UNIX_CONSOLE_BUILD=ON` and `KRKRZ_USE_A11Y=OFF` (AccessKit has no prebuilt binary for
  Linux arm64) are passed to CMake by default. Set them in `cmake.options` to override
- `make deploy` rsyncs the package folder to `root@192.168.7.2:/data/dev/<title>/`, writes
  `/data/dev/apps/<title>.app` (`Name=` / `Exec=` / `Args=<data> -fullscreen=yes`) and starts it with
  `/usr/lib/hako/launch-app <title>`. To skip starting it, use `python3 tools/krkrz_linux.py deploy --arch arm64 --no-run`
- Change the destination with `device` in `linux-config.json` (`host` / `baseDir` / `title` / `args`) or the
  environment variables `KRKRZ_LINUX_DEVICE` (e.g. `root@192.168.7.2`) / `KRKRZ_LINUX_DEVICE_DIR`.
  Pass ssh options such as a key with `KRKRZ_LINUX_SSH_OPTS` (e.g. `"-i ~/.ssh/hako"`)

## Distribution format status

| Format | Status |
|---|---|
| Folder / tar.gz (Steam depots, itch.io, GOG) | ✅ |
| AppImage | Not implemented. Planned: add `AppRun` to the same folder and pack it with `appimagetool` (the `.desktop` file and icon are already generated) |
| Flatpak (Flathub) | Undecided. Needs AppStream metadata (`metainfo.xml`) and a manifest |

## Documentation

| Document | Contents |
|---|---|
| [Linux Distribution Packages](https://wamsoft.github.io/krkrz_dev/en/topics/core/linux_package/) | Distribution formats, RPATH, save data location, checking on a Steam Deck |
| [Shared settings of the platform wrappers](https://wamsoft.github.io/krkrz_dev/en/topics/core/platform_config/) | Format of `cmake` / `assetPack` / `${...}` expansion |
| `src/core/doc/LinuxBuild.md` in krkrz_dev (in Japanese) | The Linux build baseline (sniper SDK) |
| [steamdev](https://github.com/wamsoft/steamdev) | The sniper build image, deploying to a Steam Deck |

The documentation for Kirikiri Z itself is on the [documentation site](https://wamsoft.github.io/krkrz_dev/en/).

## License

This repository (build scripts, tools and templates) is under the [MIT License](LICENSE).

The following, referenced or fetched at build time, follow their own licenses; the license of this
repository does not extend to them.

- The Kirikiri Z engine and plugins (each submodule under krkrz_dev)
- SDL3 (zlib License) and the dependency libraries fetched through vcpkg
- The Steam Linux Runtime SDK container used for building

The package contains the `license.txt` and `licenses/` written out when Kirikiri Z is installed. Include any other license notices required in your distribution on the title side, according to the
engine, plugins and libraries you use.
