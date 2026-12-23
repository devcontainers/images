#!/bin/bash
cd $(dirname "$0")

source test-utils.sh vscode

# Run common checks (Kali does not ship libgcc1 or liblttng-ust1, so use its package names)
checkOSPackages "common-os-packages" \
    apt-utils openssh-client less iproute2 procps curl wget unzip nano jq \
    lsb-release ca-certificates apt-transport-https dialog gnupg2 libc6 \
    libgcc-s1 libgssapi-krb5-2 libstdc++6 zlib1g locales sudo
check "non-root-user" id ${USERNAME}
check "locale" [ $(locale -a | grep en_US.utf8) ]
check "sudo" sudo echo "sudo works."
check "zsh" zsh --version
check "login-shell" sh -c "getent passwd ${USERNAME} | grep /bin/zsh"
check "oh-my-zsh" [ -d "$HOME/.oh-my-zsh" ]
check "zsh-theme-bira" sh -c "grep -q 'ZSH_THEME=\"bira\"' $HOME/.zshrc"
check "login-shell-path" [ -f "/etc/profile.d/00-restore-env.sh" ]
check "code" which code

# Kali-specific checks
check "kali-os-release" sh -c "grep -q '^ID=kali$' /etc/os-release"
check "kali-linux-headless" dpkg-query -W kali-linux-headless
check "kali-tools" sh -c "which nmap && which hashcat && which sqlmap"
check "git" git --version
check "set-git-config-user-name" sh -c "sudo git config --system user.name devcontainers"

# Report result
reportResults
