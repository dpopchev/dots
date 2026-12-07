#!/usr/bin/env bash
# Clean the text of a copy-mode selection and load it as the tmux buffer and the terminal clipboard.
# Usage: yank-clean.sh [--join] [--print]   (the selection on stdin); bound to y, Enter, ! and the mouse drag in copy-mode-vi in ~/.tmux.conf.
# --join glues the lines with one space each; --print writes the clean text to stdout instead of loading it.
# Drops box-drawing rows, strips the vertical borders of a boxed selection, turns no-break spaces into spaces,
# trims trailing blanks and blank edges, and keeps the rest byte for byte; on a failure or an empty result the raw text is kept.
# The filter works on bytes (UTF-8 written as byte escapes), so the locale of the tmux server does not matter.
set -Eeuo pipefail

join=0 print=0
for arg in "$@"; do
    case "$arg" in
    --join) join=1 ;;
    --print) print=1 ;;
    *) echo "yank-clean.sh: unknown option: $arg" >&2; exit 2 ;;
    esac
done

# Builtins only up to the filter: with no perl the raw text still goes through.
raw=""
IFS= read -r -d '' raw || true
[[ -n "$raw" ]] || exit 0

IFS= read -r -d '' prog <<'PERL' || true
my $join = $ARGV[0] eq '--join';
local $/;
my $t = <STDIN>;
$t =~ s/\r//g;
$t =~ s/\xC2\xA0/ /g;
my $bar = '(?:\xE2\x94\x82|\xE2\x94\x83|\xE2\x95\x91)';    # U+2502 U+2503 U+2551
my $box = '(?:\xE2[\x94\x95][\x80-\xBF])';                 # U+2500-U+257F
my @lines;
for my $l (split /\n/, $t, -1) {
    $l =~ s/[ \t]+$//;
    next if $l =~ /^(?:[ \t]|$box)*$box(?:[ \t]|$box)*$/;
    push @lines, $l;
}
my @filled = grep { length } @lines;
my $left_all = @filled && !grep { !/^[ \t]*$bar/ } @filled;
for my $l (@lines) {
    my $both = $l =~ /^[ \t]*$bar.*$bar$/;
    if ($left_all || $both) { $l =~ s/^[ \t]*$bar ?//; }
    if ($both) { $l =~ s/[ \t]*$bar$//; }
    $l =~ s/[ \t]+$//;
}
my @out;
for my $l (@lines) {
    next if !length($l) && (!@out || !length($out[-1]));
    push @out, $l;
}
pop @out while @out && !length($out[-1]);
if ($join) {
    my @words = grep { length } map { (my $s = $_) =~ s/^[ \t]+(?=\S)//; $s } @out;
    print join(' ', @words);
} else {
    print join("\n", @out);
}
PERL

mode=--lines
((join)) && mode=--join
if ! clean="$(printf '%s' "$raw" | LC_ALL=C perl -e "$prog" -- "$mode" 2>/dev/null)"; then
    clean=""
fi
[[ -n "$clean" ]] || clean="$raw"

if ((print)); then
    printf '%s' "$clean"
else
    printf '%s' "$clean" | tmux load-buffer -w -
fi
