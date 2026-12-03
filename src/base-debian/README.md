# Debian

## Summary

*Simple Debian container with Git installed.*

| Metadata | Value |  
|----------|-------|
| *Categories* | Core, Other |
| *Image type* | Dockerfile |
| *Published images* | mcr.microsoft.com/devcontainers/base:debian |
| *Available image variants* | trixie, bookworm ([full list](https://mcr.microsoft.com/v2/devcontainers/base/tags/list)) |
| *Published image architecture(s)* | x86-64, aarch64/arm64 for `trixie` and `bookworm` variant |
| *Container host OS support* | Linux, macOS, Windows |
| *Container OS* | Debian |
| *Languages, platforms* | Any |

See **[history](history)** for information on the contents of published images.

## Using this image

You can directly reference pre-built versions of `Dockerfile` by using the `image` property in `.devcontainer/devcontainer.json` or updating the `FROM` statement in your own `Dockerfile` to one of the following. An example `Dockerfile` is included in this repository.

- `mcr.microsoft.com/devcontainers/base:debian` (latest)
- `mcr.microsoft.com/devcontainers/base:trixie` (or `debian13`)
- `mcr.microsoft.com/devcontainers/base:bookworm` (or `debian12`)

Refer to [this guide](https://containers.dev/guide/dockerfile) for more details.

We publish stable releases and experimental development images (`dev-*`, which contain the latest available changes from `main`). Latest stable: `mcr.microsoft.com/devcontainers/base:latest` ([MCR](https://mcr.microsoft.com/en-us/artifact/mar/devcontainers/base/tag/latest)). Other stable releases can be found at: [MCR Tags](https://mcr.microsoft.com/en-us/artifact/mar/devcontainers/base/tags). Development images use the `dev-` prefix, for example `mcr.microsoft.com/devcontainers/base:dev-trixie`, and may be updated in place; pin the image for reproducibility.

The examples below demonstrate stable image [semantic versioning](https://semver.org/); see the links above for current tags.

- `mcr.microsoft.com/devcontainers/base:2-trixie`
- `mcr.microsoft.com/devcontainers/base:2.2-trixie`
- `mcr.microsoft.com/devcontainers/base:2.2.7-trixie`

See [history](history) for information on the contents of each version and [here for a complete list of available tags](https://mcr.microsoft.com/v2/devcontainers/base/tags/list).

Alternatively, you can use the contents of [.devcontainer](.devcontainer) to fully customize your container's contents or to build it for a container host architecture not supported by the image.

Beyond `git`, this image / `Dockerfile` includes `zsh`, [Oh My Zsh!](https://ohmyz.sh/), a non-root `vscode` user with `sudo` access, and a set of common dependencies for development.

### curl on bookworm

To address [CVE-2026-8927](https://security-tracker.debian.org/tracker/CVE-2026-8927), the local `patch-curl` Feature in [.devcontainer/local-features](.devcontainer/local-features/patch-curl) runs after the other Features. On bookworm, if vulnerable curl packages are installed, it builds curl 8.21.0 from source and replaces the installed OpenSSL, GnuTLS and NSS curl runtime packages with locally built Debian packages. This preserves package dependencies and installs curl in `/usr/local`. Trixie continues to use Debian's patched packages.

Vulnerable libraries are removed from the final filesystem, not inherited image layers. Later apt installs or additional Features can reintroduce vulnerable packages; recheck customized images. The `libcurl3-nss` replacement retains Debian's library ABI but uses OpenSSL because upstream curl no longer supports NSS; NSS-specific configuration and integrations will not apply. Upstream curl 8.21.0 also no longer supports RTMP or the NTLM_WB authentication helper, which Debian's older curl supported.

Each image's `test-project/test.sh` checks curl/libcurl versions on Bookworm and an HTTPS request on all variants. Except for Jekyll, the Dockerfiles default to Trixie, so testing the remediation requires building a Bookworm variant.

## License

Copyright (c) Microsoft Corporation. All rights reserved.

Licensed under the MIT License. See [LICENSE](https://github.com/devcontainers/images/blob/main/LICENSE)
