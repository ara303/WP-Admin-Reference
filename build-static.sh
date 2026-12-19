#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${ROOT_DIR}/static"
BUILD_DIR="$(mktemp -d "${ROOT_DIR}/.static-build.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT
cd "$ROOT_DIR"

if [[ -z "${DDEV_PRIMARY_URL:-}" ]]; then
  if ! command -v ddev >/dev/null 2>&1; then
    echo "DDEV is required to determine the site URL. Start DDEV or set DDEV_PRIMARY_URL." >&2
    exit 1
  fi
  DDEV_PRIMARY_URL="$(ddev exec printenv DDEV_PRIMARY_URL)"
fi

ORIGIN="${DDEV_PRIMARY_URL%/}"
ESCAPED_ORIGIN="${ORIGIN//\//\\/}" # JSON-escaped form

if [[ ! "$ORIGIN" =~ ^https?:// ]]; then
  echo "DDEV_PRIMARY_URL did not contain a valid HTTP(S) URL: ${ORIGIN}" >&2
  exit 1
fi

wget -e robots=off \
     --directory-prefix="$BUILD_DIR" --mirror --page-requisites --convert-links \
     --adjust-extension --no-parent --no-host-directories \
     "$ORIGIN/"

if [[ ! -s "$BUILD_DIR/index.html" ]]; then
  echo "Static build did not produce index.html." >&2
  exit 1
fi

# Strip URL queries from downloaded filenames. Wget may also append a second
# extension after the query (for example, style.css?ver=1.css).
while IFS= read -r -d '' file; do
  clean_file="${file%%\?*}"

  if [[ -e "$clean_file" ]]; then
    if [[ "$clean_file" == *.html ]]; then
      # Keep the canonical page instead of a duplicate crawl with a query.
      rm -- "$file"
    elif cmp -s -- "$file" "$clean_file"; then
      rm -- "$file"
    else
      echo "Cannot remove query from ${file#"$BUILD_DIR"/}: ${clean_file#"$BUILD_DIR"/} already exists with different content." >&2
      exit 1
    fi
  else
    mv -- "$file" "$clean_file"
  fi
done < <(find "$BUILD_DIR" -type f -name '*\?*' -print0)

# Rewrite leftover absolute URLs and remove cache-busting queries from asset
# references. Wget encodes '?' as '%3F' when converting local links.
find "$BUILD_DIR" -type f \( -name '*.html' -o -name '*.css' -o -name '*.js' \) -exec \
  sed -i -E \
    -e "s#${ORIGIN}/##g" \
    -e "s#${ESCAPED_ORIGIN}\\\\/##g" \
    -e "s#${ORIGIN}#.#g" \
    -e "s#\\.(css|js|png|jpe?g|gif|svg|eot|ttf|otf|woff2?|webp|avif|ico)(%3[fF]|\\?)[^\\\"'[:space:]<>)]*#.\\1#g" \
    {} +

touch "$BUILD_DIR/.nojekyll"
rm -rf "$OUTPUT_DIR"
mv "$BUILD_DIR" "$OUTPUT_DIR"
trap - EXIT
