#!/usr/bin/env bash
export LC_ALL=C.UTF-8
if [[ $# != 1 ]]; then
  printf 'usage error\n' >&2
  exit 64
fi
case $1 in
  bytes|points|breaks|digits|present) ;;
  *) printf 'usage error\n' >&2; exit 64 ;;
esac

# An empty delimiter reads up to NUL. NUL is outside the input domain.
# EOF without NUL returns a nonzero status but retains the complete value.
IFS= read -r -d '' data || :
case $1 in
  points) printf '%s\n' "${#data}" ;;
  bytes) LC_ALL=C; printf '%s\n' "${#data}" ;;
  breaks)
    selected=${data//[!$'\n']/}
    printf '%s\n' "${#selected}"
    ;;
  digits)
    selected=${data//[!0123456789]/}
    printf '%s\n' "${#selected}"
    ;;
  present) [[ -n $data ]] ;;
esac
