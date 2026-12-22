#!/bin/sh
# The examples' opening comments through the site's own Markdown: each
# comment's lines with their `// ` taken off, the first line of text a
# heading, appended to a copy of guide/faq.md in a copy of the repository's
# tracked files, and the site written from it by the checkout's generator.
# Prints the rendered sections. Run from the repository's root, after
# `make` and `make doc`, with a scratch directory that is not there yet:
#
#     sh docs/proposals/site_examples/probes/comments.sh /tmp/comments
set -eu
scratch=$1
root=$(pwd)
mkdir "$scratch"
source="$scratch/source"
git ls-files | while read -r file; do
    mkdir -p "$source/$(dirname "$file")"
    cp "$file" "$source/$file"
done
for page in build/stdlib/*.md build/libs/*/*.md build/man/README.md build/man/libs/README.md; do
    mkdir -p "$source/$(dirname "$page")"
    cp "$page" "$source/$page"
done
printf '{"ernest": "0.14.0", "packages": []}\n' > "$source/site/package.conf"
for example in $(cd examples && git ls-files '*.ern'); do
    awk -v name="$example" '
        !/^\/\// { exit }
        { line = $0; sub(/^\/\/!? ?/, "", line)
          if (!titled && line != "") { print "\n## Probe: " line " (" name ")"; titled = 1; next }
          if (titled) print line }
    ' "examples/$example"
done >> "$source/guide/faq.md"
(cd test && ../bin/ern run ../build/tools/site.erc "$source" "$scratch/out" 9.9.9 "$(git rev-parse HEAD)")
python3 -I -c '
import sys
page = open(sys.argv[1]).read()
start = page.find("<h2 id=\"probe-")
print(page[start:page.find("</article>", start)])
' "$scratch/out/faq/index.html"
