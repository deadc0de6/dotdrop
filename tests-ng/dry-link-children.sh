#!/usr/bin/env bash
# author: deadc0de6 (https://github.com/deadc0de6)
# Copyright (c) 2026, deadc0de6
#
# test dry install of link_children keeps a file on the destination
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
    link: link_children
profiles:
  p1:
    dotfiles:
    - d_dir
_EOF

mkdir -p "${tmps}"/dotfiles/dir
echo "child" > "${tmps}"/dotfiles/dir/child
echo "important" > "${tmpd}"/dir

# dry install must not touch the file
cd "${ddpath}" | ${bin} install -f --dry -c "${cfg}" -p p1 --verbose
[ ! -f "${tmpd}"/dir ] && echo "file removed by dry run" && exit 1
grep '^important$' "${tmpd}"/dir >/dev/null || (echo "file changed by dry run" && exit 1)

# normal install still replaces it
cd "${ddpath}" | ${bin} install -f -c "${cfg}" -p p1 --verbose
[ ! -h "${tmpd}"/dir/child ] && echo "child not linked" && exit 1

echo "OK"
exit 0
