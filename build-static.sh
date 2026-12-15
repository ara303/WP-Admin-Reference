#!/usr/bin/env bash
set -euo pipefail

ORIGIN="https://wpadminref-bs.ddev.site"
ESCAPED_ORIGIN='https:\\/\\/wpadminref-bs.ddev.site'   # JSON-escaped form

rm -rf static

wget -e robots=off \
     --directory-prefix=static --mirror --page-requisites --convert-links \
     --adjust-extension --no-parent --no-host-directories \
     "$ORIGIN/" || true   # wget exits non-zero on any single 404; check output instead

# Rewrite leftover absolute URLs to relative ones
find static -type f \( -name '*.html' -o -name '*.css' -o -name '*.js' \) -print0 |
  xargs -0 sed -i \
    -e "s#${ORIGIN}/##g" \
    -e "s#${ESCAPED_ORIGIN}\\\\/##g" \
    -e "s#${ORIGIN}#.#g"

touch static/.nojekyll
