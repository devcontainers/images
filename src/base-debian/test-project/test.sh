#!/bin/bash
cd $(dirname "$0")

source test-utils.sh vscode

# Run common tests
checkCommon

# CVE-2026-8927: bookworm curl/libcurl must be patched (>= 8.23.0)
if grep -q '^VERSION_CODENAME=bookworm' /etc/os-release; then
    check-version-ge "curl-requirement" "$(curl --version | head -n 1 | cut -d ' ' -f 2)" "8.23.0"
    for package in libcurl4 libcurl3-gnutls libcurl3-nss; do
        if dpkg -s "$package" > /dev/null 2>&1; then
            check-version-ge "${package}-requirement" "$(dpkg-query -W -f='${Version}' "$package")" "8.23.0"
        fi
    done
fi
check "curl-https" curl -fsSL -o /dev/null https://github.com

check "lang-utf8" test "${LANG}" = "C.UTF-8"

check "git" git --version
check "git-location" sh -c "which git | grep /usr/local/bin/git"

git_version=$(git --version)
check-version-ge "git-requirement" "${git_version}" "git version 2.56.1"

check "set-git-config-user-name" sh -c "sudo git config --system user.name devcontainers"
check "gitconfig-file-location" sh -c "ls /etc/gitconfig"
check "gitconfig-contains-name" sh -c "cat /etc/gitconfig | grep 'name = devcontainers'"

check "usr-local-etc-config-does-not-exist" test ! -f "/usr/local/etc/gitconfig"

cd /tmp && git clone https://github.com/devcontainers/feature-starter.git
cd feature-starter
check "perl" bash -c "git -c grep.patternType=perl grep -q 'a.+b'"

check "Oh My Zsh! theme" test -e $HOME/.oh-my-zsh/custom/themes/devcontainers.zsh-theme
check "zsh theme symlink" test -e $HOME/.oh-my-zsh/custom/themes/codespaces.zsh-theme

# Report result
reportResults
