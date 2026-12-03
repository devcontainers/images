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

# Image specific tests
check "go" go version
go_version=$(go version | awk '{sub(/^go/, "", $3); print $3}')
case "${go_version}" in
	1.26.*) check-version-ge "go-requirement" "${go_version}" "1.26.10" ;;
	1.27.*) check-version-ge "go-requirement" "${go_version}" "1.27.3" ;;
	*) check-version-ge "go-requirement" "${go_version}" "1.28.0" ;;
esac
check "nvm" bash -c ". /usr/local/share/nvm/nvm.sh && nvm install 24"
check "corepack" bash -c ". /usr/local/share/nvm/nvm.sh && corepack enable"
check "nvm-node" bash -c ". /usr/local/share/nvm/nvm.sh && node --version"
check "yarn" bash -c ". /usr/local/share/nvm/nvm.sh && yarn --version"

check "git" git --version
check "git-location" sh -c "which git | grep /usr/local/bin/git"

git_version=$(git --version)
check-version-ge "git-requirement" "${git_version}" "git version 2.56.1"

check "set-git-config-user-name" sh -c "sudo git config --system user.name devcontainers"
check "gitconfig-file-location" sh -c "ls /etc/gitconfig"
check "gitconfig-contains-name" sh -c "cat /etc/gitconfig | grep 'name = devcontainers'"

check "usr-local-etc-config-does-not-exist" test ! -f "/usr/local/etc/gitconfig"

# Testing vulnerability issue CVE-2024-46901 fix by upgrading svn to 1.14.5.
svn_version=$(svn --version --quiet)
check-version-ge "svn-requirement" "${svn_version}" "1.14.5"

check "Oh My Zsh! theme" test -e $HOME/.oh-my-zsh/custom/themes/devcontainers.zsh-theme
check "zsh theme symlink" test -e $HOME/.oh-my-zsh/custom/themes/codespaces.zsh-theme

# Report result
reportResults
