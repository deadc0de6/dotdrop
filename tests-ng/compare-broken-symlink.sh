#!/usr/bin/env bash
# author: deadc0de6 (https://github.com/deadc0de6)
# Copyright (c) 2026, deadc0de6
#
# test compare with a broken symlink on the destination or a missing source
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
  f_def:
    src: def
    dst: ${tmpd}/def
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
echo "ghi" > "${tmps}"/dotfiles/ghi
# broken symlink on the destination
ln -s "${tmpd}"/nowhere "${tmpd}"/abc
# not in the dotpath
echo "def" > "${tmpd}"/def
# differs
echo "modified" > "${tmpd}"/ghi

set +e
out=$(cd "${ddpath}" | ${bin} compare -c "${cfg}" -p p1 2>&1)
ret=$?
set -e
echo "${out}"

[ "${ret}" = "0" ] && echo "compare should report differences" && exit 1
echo "${out}" | grep 'Traceback' >/dev/null && echo "crashed" && exit 1
for key in f_abc f_ghi; do
  echo "${out}" | grep "compare ${key}" >/dev/null || (echo "${key} not compared" && exit 1)
done

# each message names the side where the file is missing
echo "${out}" | grep '/abc" does not exist on destination$' >/dev/null || (echo "bad message for abc" && exit 1)
echo "${out}" | grep "${tmpd}"'/def" does not exist in dotdrop$' >/dev/null || (echo "bad message for def" && exit 1)

echo "OK"
exit 0
