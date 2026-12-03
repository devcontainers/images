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

# Image specific tests
check "python" python --version
check "pipx" pipx --version
check "pylint" pylint --version
check "flake8" flake8 --version
check "autopep8" autopep8 --version
check "yapf" yapf --version
check "mypy" mypy --version
check "pydocstyle" pydocstyle --version
check "pycodestyle" pycodestyle --version
check "bandit" bandit --version
check "pipenv" pipenv --version
check "virtualenv" virtualenv --version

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

# Testing vulnerability issue CVE-2024-46901 fix by upgrading svn to 1.14.5.
svn_version=$(svn --version --quiet)
check-version-ge "svn-requirement" "${svn_version}" "1.14.5"

# https://github.com/advisories/GHSA-h35f-9h28-mq5c
setuptools_version=$(python -c "import setuptools; print(setuptools.__version__)")
check-version-ge "setuptools-requirement" "${setuptools_version}" "83.0.0"

# https://github.com/advisories/GHSA-g5vv-9gxw-82hx
gitpython_version=$(python -c "import git; print(git.__version__)")
check-version-ge "gitpython-requirement" "${gitpython_version}" "3.1.60"

# https://github.com/advisories/GHSA-8rrh-rw8j-w5fx
wheel_version=$(python -c "from importlib.metadata import version; print(version('wheel'))")
check-version-ge "wheel-requirement" "${wheel_version}" "0.46.2"

# Ensure no vulnerable copies are bundled anywhere on the filesystem. These can be
# vendored inside setuptools/_vendor or other virtual envs (e.g. pipenv), which the
# importlib.metadata top-level lookup above does not catch.
checkNoVulnerablePackage "no-vulnerable-jaraco-context" "jaraco[._]context" "6.1.0"
checkNoVulnerablePackage "no-vulnerable-wheel" "wheel" "0.46.2"

# Report result
reportResults
