#!/usr/bin/env bash
# Download and prepare the data of one, several or all topics into data/ of this repository (not committed), without
# running them. run_all.sh does the same before it runs the topics; use this to fetch the data first (it is the slow
# part: about 130 GB of downloads for every topic).
#
#   bash fetch_data.sh --ref <branch|tag|sha> --cerebro-repo DIR [topic ...]
#
# --ref matters because the demo data sets are prepared by that revision's run-demo.R. Without topics, every topic of
# this system (see run_all.sh).
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=topics/_shared/data.sh
. "$root/topics/_shared/data.sh"

named=() skip=0
for a in "$@"; do
  if [ "$skip" = 1 ]; then skip=0; continue; fi
  case "$a" in --ref | --cerebro-repo) skip=1 ;; --*) ;; *) named+=("$a") ;; esac
done
cnx_pick_topics "${named[@]}" || exit 2

# shellcheck source=topics/_shared/revision.sh
. "$root/topics/_shared/revision.sh"
cnx_parse_and_install "$@"
echo "$CNX_SYSTEM: data for ${CNX_TOPICS[*]} (CerebroNexus $CNX_VERSION, commit $CNX_SHA)"
cnx_fetch_data "${CNX_TOPICS[@]}"
