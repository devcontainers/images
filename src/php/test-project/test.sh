#!/bin/bash
cd $(dirname "$0")

source test-utils.sh vscode

# Run common tests
checkCommon

# CVE-2026-8927: bookworm curl/libcurl must be patched (>= 8.21.0)
if grep -q '^VERSION_CODENAME=bookworm' /etc/os-release; then
    check-version-ge "curl-requirement" "$(curl --version | head -n 1 | cut -d ' ' -f 2)" "8.21.0"
    for package in libcurl4 libcurl3-gnutls libcurl3-nss; do
        if dpkg -s "$package" > /dev/null 2>&1; then
            check-version-ge "${package}-requirement" "$(dpkg-query -W -f='${Version}' "$package")" "8.21.0"
        fi
    done
fi
check "curl-https" curl -fsSL -o /dev/null https://github.com

# Actual tests
check "php" php --version
php_version=$(php -r 'echo PHP_VERSION;')
case "${php_version}" in
	8.4.*) check-version-ge "php-requirement" "${php_version}" "8.4.27" ;;
	8.5.*) check-version-ge "php-requirement" "${php_version}" "8.5.12" ;;
	8.6.*) check-version-ge "php-requirement" "${php_version}" "8.6.0" ;;
esac
check "apache2ctl" which apache2ctl

check "nvm" bash -c ". /usr/local/share/nvm/nvm.sh && nvm install 24"
check "corepack" bash -c ". /usr/local/share/nvm/nvm.sh && corepack enable"
check "nvm-node" bash -c ". /usr/local/share/nvm/nvm.sh && node --version"
check "yarn" bash -c ". /usr/local/share/nvm/nvm.sh && yarn --version"

check "Oh My Zsh! theme" test -e $HOME/.oh-my-zsh/custom/themes/devcontainers.zsh-theme
check "zsh theme symlink" test -e $HOME/.oh-my-zsh/custom/themes/codespaces.zsh-theme

check "git" git --version
check "git-location" sh -c "which git | grep /usr/local/bin/git"

git_version=$(git --version)
check-version-ge "git-requirement" "${git_version}" "git version 2.56.1"

check "set-git-config-user-name" sh -c "sudo git config --system user.name devcontainers"
check "gitconfig-file-location" sh -c "ls /etc/gitconfig"
check "gitconfig-contains-name" sh -c "cat /etc/gitconfig | grep 'name = devcontainers'"

check "usr-local-etc-config-does-not-exist" test ! -f "/usr/local/etc/gitconfig"

# Report result
reportResults
