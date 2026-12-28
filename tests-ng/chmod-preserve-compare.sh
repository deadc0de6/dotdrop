#!/usr/bin/env bash
# author: deadc0de6 (https://github.com/deadc0de6)
# Copyright (c) 2026, deadc0de6
#
# test chmod preserve on compare and files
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
#echo "dotfile destination: ${tmpd}"

clear_on_exit "${tmps}"
clear_on_exit "${tmpd}"

# create the dotfiles
echo "file" > "${tmps}"/dotfiles/file
echo "profile: {{@@ profile @@}}" > "${tmps}"/dotfiles/template
mkdir -p "${tmps}"/dotfiles/dir/sub
echo "f1" > "${tmps}"/dotfiles/dir/f1
echo "f2" > "${tmps}"/dotfiles/dir/sub/f2
echo "other" > "${tmps}"/dotfiles/other
chmod 644 "${tmps}"/dotfiles/other

# create the config file
cfg="${tmps}/config.yaml"
cat > "${cfg}" << _EOF
config:
  backup: true
  create: true
  dotpath: dotfiles
dotfiles:
  f_file:
    src: file
    dst: ${tmpd}/file
    chmod: preserve
  f_template:
    src: template
    dst: ${tmpd}/template
    chmod: preserve
  d_dir:
    src: dir
    dst: ${tmpd}/dir
    chmod: preserve
  f_other:
    src: other
    dst: ${tmpd}/other
    chmod: 644
profiles:
  p1:
    dotfiles:
    - f_file
    - f_template
    - d_dir
    - f_other
_EOF
#cat ${cfg}

# install
cd "${ddpath}" | ${bin} install -f -c "${cfg}" -p p1 -V

echo "[+] compare after install"
cd "${ddpath}" | ${bin} compare -c "${cfg}" -p p1 -V

echo "[+] compare with other modes on the destination"
chmod 700 "${tmpd}"/file "${tmpd}"/template
chmod 700 "${tmpd}"/dir "${tmpd}"/dir/f1 "${tmpd}"/dir/sub "${tmpd}"/dir/sub/f2
cd "${ddpath}" | ${bin} compare -c "${cfg}" -p p1 -V

echo "[+] compare still reports the other dotfiles"
chmod 700 "${tmpd}"/other
echo "changed" > "${tmpd}"/dir/f1
set +e
out=$(cd "${ddpath}" | ${bin} compare -c "${cfg}" -p p1 2>&1)
ret="$?"
set -e
echo "${out}"
[ "${ret}" = "0" ] && echo "compare should report differences" && exit 1
echo "${out}" | grep "modes differ for ${tmpd}/other (700) vs 644" >/dev/null
echo "${out}" | grep '=> diff "f1":' >/dev/null
cnt=$(echo "${out}" | grep -c 'modes differ')
[ "${cnt}" != "1" ] && echo "expecting 1 mode difference (${cnt})" && exit 1

echo "[+] files"
out=$(cd "${ddpath}" | ${bin} files -c "${cfg}" -p p1)
echo "${out}"
cnt=$(echo "${out}" | grep -c 'chmod: preserve$')
[ "${cnt}" != "3" ] && echo "files: expecting 3 preserve (${cnt})" && exit 1
echo "${out}" | grep 'chmod: 644$' >/dev/null

out=$(cd "${ddpath}" | ${bin} files -G -c "${cfg}" -p p1)
echo "${out}"
cnt=$(echo "${out}" | grep -c ',chmod:preserve$')
[ "${cnt}" != "3" ] && echo "files -G: expecting 3 preserve (${cnt})" && exit 1
echo "${out}" | grep ',chmod:644$' >/dev/null

echo "OK"
exit 0
