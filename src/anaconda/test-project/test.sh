#!/bin/bash
cd $(dirname "$0")

source test-utils.sh vscode

# Run common tests
checkCommon

# Image specific tests
check "conda" conda --version
check "python" python --version
check "pylint" pylint --version
check "flake8" flake8 --version
check "autopep8" autopep8 --version
check "yapf" yapf --version
check "pydocstyle" pydocstyle --version
check "pycodestyle" pycodestyle --version
check "nvm" bash -c ". /usr/local/share/nvm/nvm.sh && nvm --version"

check "git" git --version
check "git-location" sh -c "which git | grep /usr/local/bin/git"

git_version=$(git --version)
check-version-ge "git-requirement" "${git_version}" "git version 2.56.1"

check "set-git-config-user-name" sh -c "sudo git config --system user.name devcontainers"
check "gitconfig-file-location" sh -c "ls /etc/gitconfig"
check "gitconfig-contains-name" sh -c "cat /etc/gitconfig | grep 'name = devcontainers'"

check "usr-local-etc-config-does-not-exist" test ! -f "/usr/local/etc/gitconfig"

checkPythonPackageVersion "joblib" "1.2.0"
checkPythonPackageVersion "cookiecutter" "2.1.1"
checkPythonPackageVersion "mistune" "3.2.1"
checkPythonPackageVersion "numpy" "1.22"
checkPythonPackageVersion "setuptools" "83.0.0"
checkPythonPackageVersion "wheel" "0.46.2"
checkPythonPackageVersion "nbconvert" "7.17.1"
checkPythonPackageVersion "werkzeug" "3.1.5"
checkPythonPackageVersion "certifi" "2026.10.19"
checkPythonPackageVersion "cryptography" "44.0.1"
checkPythonPackageVersion "h11" "0.16.0"
checkPythonPackageVersion "jupyter_core" "5.8.1"
checkPythonPackageVersion "protobuf" "6.33.5"
checkPythonPackageVersion "transformers" "5.10.4"
checkPythonPackageVersion "soupsieve" "2.9"
checkPythonPackageVersion "anyio" "4.14.2"
checkPythonPackageVersion "mpmath" "1.3.0"
checkPythonPackageVersion "aiohttp" "3.10.2"
checkPythonPackageVersion "tornado" "6.5.5"
checkPythonPackageVersion "jupyter_server" "2.14.1"
checkPythonPackageVersion "pyarrow" "17.0.0"
checkPythonPackageVersion "pillow" "13.0.0"
checkPythonPackageVersion "jupyterlab" "4.5.3"
checkPythonPackageVersion "notebook" "7.5.7"
checkPythonPackageVersion "gitpython" "3.1.60"
checkPythonPackageVersion "jupyter-lsp" "2.2.2"
checkPythonPackageVersion "idna" "3.7"
checkPythonPackageVersion "jinja2" "3.1.4"
checkPythonPackageVersion "scrapy" "2.14.2"
checkPythonPackageVersion "requests" "2.32.4"
checkPythonPackageVersion "scikit-learn" "1.5.0"
checkPythonPackageVersion "zipp" "3.19.1"
checkPythonPackageVersion "imagecodecs" "2023.9.18"
checkPythonPackageVersion "brotli" "1.2.1"
checkPythonPackageVersion "fonttools" "4.60.2"
checkPythonPackageVersion "distributed" "2026.1.0"
checkPythonPackageVersion "filelock" "3.20.1"
checkPythonPackageVersion "bokeh" "3.8.2"
checkPythonPackageVersion "pyjwt" "2.12.0"
checkPythonPackageVersion "python-dotenv" "1.2.2"
checkPythonPackageVersion "lxml" "6.1.0"
checkPythonPackageVersion "pyasn1" "0.6.3"
checkPythonPackageVersion "ujson" "5.12.1"
checkPythonPackageVersion "pip" "26.2.2"
check-version-ge "pip-vendored-certifi-requirement" "$(python -c 'import pip._vendor.certifi as certifi; print(certifi.__version__)')" "2026.10.19"
checkPythonPackageVersion "twisted" "26.4.0"
checkPythonPackageVersion "bleach" "6.4.0"
checkPythonPackageVersion "protego" "0.6.2"
checkPythonPackageVersion "fsspec" "2026.6.0"
checkPythonPackageVersion "s3fs" "2026.6.0"

# Transitive upgrades pulled in by the patched packages
checkPythonPackageVersion "huggingface_hub" "1.5.0"    # required by transformers 5.10.x
checkPythonPackageVersion "tokenizers" "0.22.0"        # required by transformers 5.10.x
checkPythonPackageVersion "safetensors" "0.4.3"        # required by transformers 5.10.x
checkPythonPackageVersion "brotlicffi" "1.2.1"         # alternate brotli binding used by urllib3/Scrapy
checkPythonPackageVersion "dask" "2025.12.0"           # guards against conda re-solve downgrading dask (distributed 2026.1.0 requires dask 2025.12.x)

# Packages that depend on, or are needed by, the patched packages: confirm they still import
check "import-fsspec-dependents" python -c "import fsspec, s3fs, aiobotocore, botocore, intake, huggingface_hub"
check "import-transformers-deps" python -c "import transformers, huggingface_hub, tokenizers, safetensors"
# datashader excluded: datashader 0.16.3 is incompatible with dask 2025.12.0 (pre-existing, tracked separately)
check "import-pillow-dependents" python -c "import PIL, bokeh, imageio, matplotlib, skimage, streamlit"
check "import-bokeh-dependents" python -c "import panel, holoviews, hvplot, seaborn"
check "import-scrapy-deps" python -c "import scrapy, protego, brotli, brotlicffi"
check "import-dask-deps" python -c "import dask, distributed, dask.dataframe"

# No pip dependency conflicts involving the patched/pinned packages or their dependents (the dask-expr conflict, present before this PR, is ignored)
check "no-conflicts-patched-packages" bash -c '
    python -m pip check | grep -viE "^dask-expr " | grep -iE "dask|partd|locket|toolz|fsspec|s3fs|aiobotocore|botocore|transformers|huggingface|tokenizers|safetensors|pillow|brotli|protego|scrapy|bokeh|panel|holoviews|hvplot|seaborn|datashader|imageio|matplotlib|scikit-image|streamlit|intake|distributed|imagecodecs|anyio|soupsieve"
    statuses=("${PIPESTATUS[@]}")
    (( statuses[0] <= 1 && statuses[1] <= 1 && statuses[2] == 1 ))
'


checkCondaPackageVersion "pyopenssl" "26.0.0"
checkCondaPackageVersion "requests" "2.32.4"
checkCondaPackageVersion "pygments" "2.15.1"
checkCondaPackageVersion "mpmath" "1.3.0"
checkCondaPackageVersion "urllib3" "2.5.0"
checkCondaPackageVersion "pyarrow" "17.0.0"
checkCondaPackageVersion "pydantic" "2.5.3"
checkCondaPackageVersion "tqdm" "4.66.4"
checkCondaPackageVersion "black" "26.3.1"
checkCondaPackageVersion "streamlit" "1.37.0"
checkCondaPackageVersion "nltk" "3.9.3"
checkCondaPackageVersion "markdown" "3.8.1"
checkCondaPackageVersion "python-dotenv" "1.2.2"
checkCondaPackageVersion "pyasn1" "0.6.3"
checkCondaPackageVersion "ujson" "5.12.1"
checkCondaPackageVersion "click" "8.4.2"
checkCondaPackageVersion "idna" "3.18"
checkCondaPackageVersion "nss" "3.131.1"
checkCondaPackageVersion "curl" "8.23.0"
checkCondaPackageVersion "libcurl" "8.23.0"
checkCondaPackageVersion "openssl" "3.5.9"

check-version-ge "nss-runtime-version" "$(python -c 'import ctypes; nss=ctypes.CDLL("/opt/conda/lib/libnss3.so"); nss.NSS_GetVersion.restype=ctypes.c_char_p; print(nss.NSS_GetVersion().decode())')" "3.131.1"
check-version-ge "curl-runtime-version" "$(curl --version | awk 'NR == 1 { print $2 }')" "8.23.0"
check-version-ge "libcurl-runtime-version" "$(python -c 'import pycurl; print(pycurl.version_info()[1])')" "8.23.0"
check-version-ge "openssl-runtime-version" "$(openssl version | awk '{ print $2 }')" "3.5.9"

check "conda-update-conda" bash -c "conda update -y conda"
check "conda-install-tensorflow" bash -c "conda create --name test-env -c conda-forge --yes tensorflow"
check "conda-install-pytorch" bash -c "conda create --name test-env -c conda-forge --yes pytorch"

# Report result
reportResults
