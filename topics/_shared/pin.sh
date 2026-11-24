# The one CerebroNexus revision of every topic: reads topics/cerebronexus.pin.
# Source it from a topic's run.sh after setting `here` to the topic folder:
#   here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
#   . "$here/../_shared/pin.sh"
# It sets PIN_REF, PIN_COMMIT, PIN_VERSION and PIN_REPO (POSIX sh and bash; CRLF in the pin is fine).
_pin_get() { tr -d '\r' <"$here/../cerebronexus.pin" | sed -n "s/^$1=//p" | head -n 1; }
PIN_REF=$(_pin_get ref)
PIN_COMMIT=$(_pin_get commit)
PIN_VERSION=$(_pin_get version)
PIN_REPO=$(_pin_get repo)
if [ -z "$PIN_COMMIT" ] || [ -z "$PIN_REPO" ]; then
  echo "$here/../cerebronexus.pin has no commit or repo." >&2
  exit 1
fi
