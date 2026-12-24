# Kali

## Summary

*A Kali Linux container with the `kali-linux-headless` metapackage, Git, Zsh / Oh My Zsh, and other common utilities installed.*

| Metadata | Value |
|----------|-------|
| *Categories* | Core, Other |
| *Image type* | Dockerfile |
| *Published images* | mcr.microsoft.com/devcontainers/base-kali:1-kali |
| *Available image variants* | `kali-rolling` (default), `kali-last-release`, `kali-bleeding-edge` |
| *Published image architecture(s)* | x86-64, aarch64/arm64 |
| *Container host OS support* | Linux, macOS, Windows |
| *Container OS* | Kali GNU/Linux |
| *Languages, platforms* | Any, security / offensive tooling |

Official Kali branches used as bases:

- `kalilinux/kali-rolling` — weekly snapshot of the rolling branch (default starting point)
- `kalilinux/kali-last-release` — quarterly release snapshot (`kali-last-snapshot`)
- `kalilinux/kali-bleeding-edge` — rolling with the `kali-bleeding-edge` repository enabled

`kalilinux/kali-dev` and `kalilinux/kali-experimental` are intentionally excluded: they are testing/development branches for Kali package maintainers and are regularly broken.

See **[history](history)** for information on the contents of published images.

## Using this image

You can reference a pre-built version of this image in `.devcontainer/devcontainer.json`:

```json
{
    "image": "mcr.microsoft.com/devcontainers/base-kali:1-kali"
}
```

Alternatively, you can use the contents of [.devcontainer](.devcontainer) to fully customize your container's contents or to build it for a container host architecture not supported by the image. To build a specific branch, set the `VARIANT` build arg in `.devcontainer/devcontainer.json` (for example `kali-last-release`) and build with the Dev Container CLI:

```bash
npx -y @devcontainers/cli build --workspace-folder src/base-kali
```

The Dockerfile installs [`kali-linux-headless`](https://www.kali.org/docs/general-use/metapackages/), the metapackage recommended by Kali for containers (official Kali Docker images ship without any metapackage). Add `kali-linux-large` or `kali-linux-everything` per project if you need more tools.

Beyond `git`, this image includes `zsh`, [Oh My Zsh!](https://ohmyz.sh/), a non-root `vscode` user with `sudo` access, and a set of common dependencies for development.

## License

Copyright (c) Microsoft Corporation. All rights reserved.

Licensed under the MIT License. See [LICENSE](https://github.com/devcontainers/images/blob/main/LICENSE)
