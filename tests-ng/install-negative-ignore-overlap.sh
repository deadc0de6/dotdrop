#!/usr/bin/env bash
# author: deadc0de6 (https://github.com/deadc0de6)
# Copyright (c) 2026, deadc0de6
#
# test negative ignore when several patterns match the same file
# returns 1 in case of error
#

## start-cookie
set -eu -o errtrace -o pipefail
cur=$(cd "$(dirname "${0}")" && pwd)
ddpath="${cur}/../"
PPATH="{PYTHONPATH:-}"
export PYTHONPATH="${ddpath}:${PPATH}"
altbin="python3 -m dotdrop.dotdrop"
if hash coverage 2>/dev/null; then
  mkdir -p coverages/
  altbin="coverage run -p --data-file coverages/coverage --source=dotdrop -m dotdrop.dotdrop"
fi
bin="${DT_BIN:-${altbin}}"
# shellcheck source=tests-ng/helpers
source "${cur}"/helpers
echo -e "$(tput setaf 6)==> RUNNING $(basename "${BASH_SOURCE[0]}") <==$(tput sgr0)"
## end-cookie

################################################################
# this is the test
################################################################

# the dotfile source
tmps=$(mktemp -d --suffix='-dotdrop-tests' || mktemp -d)
mkdir -p "${tmps}"/dotfiles
# the dotfile destination
tmpd=$(mktemp -d --suffix='-dotdrop-tests' || mktemp -d)

clear_on_exit "${tmps}"
clear_on_exit "${tmpd}"

cfg="${tmps}/config.yaml"

cat > "${cfg}" << _EOF
config:
  backup: true
  create: true
  dotpath: dotfiles
dotfiles:
  d_dir:
    src: dir
    dst: ${tmpd}/dir
    instignore:
    - '*.log'
    - '*/logs/*'
    - '!*/keep.log'
profiles:
  p1:
    dotfiles:
    - d_dir
_EOF

mkdir -p "${tmps}"/dotfiles/dir/logs
echo "keep" > "${tmps}"/dotfiles/dir/logs/keep.log
echo "other" > "${tmps}"/dotfiles/dir/logs/other.log

cd "${ddpath}" | ${bin} install -f -c "${cfg}" -p p1 --verbose
[ ! -e "${tmpd}"/dir/logs/keep.log ] && echo "keep.log should be installed" && exit 1
[ -e "${tmpd}"/dir/logs/other.log ] && echo "other.log should be ignored" && exit 1

echo "OK"
exit 0
