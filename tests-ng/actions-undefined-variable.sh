#!/usr/bin/env bash
# author: deadc0de6 (https://github.com/deadc0de6)
# Copyright (c) 2026, deadc0de6
#
# test an undefined variable in an action does not stop the install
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
actions:
  pre:
    undef: "echo {{@@ not_defined @@}}"
    witharg: "echo {0}"
dotfiles:
  f_abc:
    src: abc
    dst: ${tmpd}/abc
    actions:
    - undef
  f_def:
    src: def
    dst: ${tmpd}/def
    actions:
    - witharg "{{@@ not_defined @@}}"
  f_ghi:
    src: ghi
    dst: ${tmpd}/ghi
profiles:
  p1:
    dotfiles:
    - f_abc
    - f_def
    - f_ghi
_EOF

echo "abc" > "${tmps}"/dotfiles/abc
echo "def" > "${tmps}"/dotfiles/def
echo "ghi" > "${tmps}"/dotfiles/ghi

# the install reports an error for abc and def
set +e
out=$(cd "${ddpath}" | ${bin} install -f -c "${cfg}" -p p1 --verbose 2>&1)
set -e
echo "${out}"

echo "${out}" | grep 'Traceback' >/dev/null && echo "crashed" && exit 1
echo "${out}" | grep 'undefined variable' >/dev/null || (echo "no warning" && exit 1)
[ -e "${tmpd}"/abc ] && echo "abc installed without its pre action" && exit 1
[ -e "${tmpd}"/def ] && echo "def installed without its pre action" && exit 1
[ ! -e "${tmpd}"/ghi ] && echo "ghi not installed" && exit 1

echo "OK"
exit 0
