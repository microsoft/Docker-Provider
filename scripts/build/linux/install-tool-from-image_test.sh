#!/usr/bin/env bash
set -euo pipefail

docker() {
    case "$*" in
        'create --platform linux/amd64 --pull always example:tag') echo cid ;;
        'cp cid:/usr/bin/trivy '*) printf 'test binary' > "$3" ;;
        'rm cid') echo cleaned >&2 ;;
        *) return 1 ;;
    esac
}
sudo() {
    [[ $# == 5 && $1 == install && $2 == -m && $3 == 0755 && $5 == /usr/local/bin/trivy ]] || return 1
    [[ $(cat "$4") == 'test binary' ]] || return 1
    return "${INSTALL_STATUS:-0}"
}
export -f docker sudo

script="$(dirname "${BASH_SOURCE[0]}")/install-tool-from-image.sh"
output=$(bash "$script" trivy --pull always example:tag 2>&1)
[[ $output == cleaned ]]
if output=$(INSTALL_STATUS=7 bash "$script" trivy --pull always example:tag 2>&1); then
    echo 'Expected install failure' >&2
    exit 1
else
    [[ $? == 7 && $output == cleaned ]]
fi
