#!/usr/bin/env bash
# author: deadc0de6 (https://github.com/deadc0de6)
# Copyright (c) 2026, deadc0de6
#
# test a template rendered to nothing is installed as an empty file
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
  f_abc:
    src: abc
    dst: ${tmpd}/abc
profiles:
  p1:
    dotfiles:
    - f_abc
  p2:
    dotfiles:
    - f_abc
_EOF

# no newline at the end
printf "{%%@@ if profile == 'p2' @@%%}content{%%@@ endif @@%%}" > "${tmps}"/dotfiles/abc

# renders to nothing
cd "${ddpath}" | ${bin} install -f -c "${cfg}" -p p1 --verbose
[ ! -e "${tmpd}"/abc ] && echo "not installed" && exit 1
[ -s "${tmpd}"/abc ] && echo "should be empty" && cat "${tmpd}"/abc && exit 1

# renders to something
cd "${ddpath}" | ${bin} install -f -c "${cfg}" -p p2 --verbose
grep '^content$' "${tmpd}"/abc >/dev/null || (echo "bad content" && exit 1)

# and back to nothing
cd "${ddpath}" | ${bin} install -f -c "${cfg}" -p p1 --verbose
[ -s "${tmpd}"/abc ] && echo "should be empty again" && cat "${tmpd}"/abc && exit 1

# nothing left to do
cd "${ddpath}" | ${bin} compare -c "${cfg}" -p p1 --verbose

echo "OK"
exit 0
