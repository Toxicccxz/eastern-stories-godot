#!/usr/bin/env python3
"""Spain's Spanish for game/locale/es_ES.po, adapted from Latin America's (es_419.po).

The two share their names, terms, marks and tone (spanish_style.md); Spain's text is Latin America's
with a few words changed and the lines where Spain speaks differently rewritten by hand (vosotros for
a group each one of whom would be tú, the perfect tense for what just happened). The .po is the one
home of the translation (LOCALIZATION.md); this tool only drafts, as a batch for `po_batch.py apply`:

* `draft` takes every message es_419.po translates and es_ES.po does not (yet), with the word rules
  of tools/l10n/es_es_rules.tsv applied; a line one of its `ask` patterns finds is preceded by a
  "# check: …" note (po_batch skips # lines): read those before applying the batch;
* `draft --changed` lists instead the messages es_ES.po still writes as es_419.po does that the word
  rules would now change (after a rule is added).

`check` fails on a message es_419.po translates and es_ES.po does not, and on a word a rule replaces
still standing in es_ES.po (unless the rules keep it in that message).

    python tools/l10n/po_batch.py sync game/locale/es_ES.po
    python tools/l10n/es_es.py draft game/locale/es_ES.po > build/l10n/es_es_batch.tsv
    python tools/l10n/po_batch.py apply game/locale/es_ES.po build/l10n/es_es_batch.tsv
    python tools/l10n/es_es.py check game/locale/es_ES.po
"""

from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from po_batch import Block, _escape, key_of, parse  # noqa: E402

HERE = Path(__file__).resolve().parent
RULES = HERE / "es_es_rules.tsv"
LATIN_AMERICA = HERE.parents[1] / "game/locale/es_419.po"


@dataclass
class Rules:
    words: list[tuple[re.Pattern[str], str, str]] = field(default_factory=list)
    keep: dict[str, set[str]] = field(default_factory=dict)
    ask: list[tuple[re.Pattern[str], str]] = field(default_factory=list)


def load_rules(path: Path = RULES) -> Rules:
    rules = Rules()
    for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not raw.strip() or raw.startswith("#"):
            continue
        kind, first, second = raw.split("\t")[:3]
        if kind == "word":
            pattern = re.compile(r"\b(" + re.escape(first[0]) + "|" + re.escape(first[0].upper()) + ")" + re.escape(first[1:]) + r"\b")
            rules.words.append((pattern, first, second))
        elif kind == "keep":
            rules.keep.setdefault(first, set()).add(second)
        elif kind == "ask":
            rules.ask.append((re.compile(first, re.IGNORECASE | re.MULTILINE), second))
        else:
            raise ValueError(f"{path.name}:{number}: unknown kind {kind!r}")
    return rules


def adapt(text: str, key: str, rules: Rules) -> str:
    """`text` (es_419) with Spain's words."""
    kept = rules.keep.get(key, set())
    for pattern, source, target in rules.words:
        if source in kept:
            continue
        text = pattern.sub(lambda match: (target[0].upper() if match.group(1).isupper() else target[0]) + target[1:], text)
    return text


def questions(text: str, rules: Rules) -> list[str]:
    return [why for pattern, why in rules.ask if pattern.search(text)]


def _done(po: list[Block]) -> dict[tuple[str, str], str]:
    return {(b.ctx, b.msgid): b.msgstr for b in po if b.is_message and b.msgstr and not b.fuzzy}


def draft(po: list[Block], latin_america: list[Block], rules: Rules, changed: bool = False) -> list[str]:
    """Messages es_ES.po lacks, or (`changed`) ones it writes as es_419 that the rules now change."""
    have = _done(po)
    lines = []
    for source, text in _done(latin_america).items():
        key = key_of(*source)
        spain = have.get(source)
        if changed and spain != text:
            continue
        if not changed and spain is not None:
            continue
        adapted = adapt(text, key, rules)
        if changed and adapted == text:
            continue
        lines += [f"# check: {why}" for why in questions(adapted, rules)]
        lines.append(f"{key}\t{_escape(adapted)}")
    return lines


def check(po: list[Block], latin_america: list[Block], rules: Rules) -> list[str]:
    have = _done(po)
    problems = []
    for source, text in _done(latin_america).items():
        key = key_of(*source)
        spain = have.get(source)
        if spain is None:
            problems.append(f"{key}\tnot adapted yet\t{_escape(source[1])[:60]}")
            continue
        kept = rules.keep.get(key, set())
        for pattern, word, _ in rules.words:
            if word not in kept and pattern.search(spain):
                problems.append(f"{key}\t{word} (es_es_rules.tsv)\t{_escape(spain)[:80]}")
    return problems


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("command", choices=["draft", "check"])
    parser.add_argument("po", type=Path)
    parser.add_argument("--changed", action="store_true", help="draft: messages still as es_419 that the rules now change")
    parser.add_argument("--from", dest="source", type=Path, default=LATIN_AMERICA, help="the Latin American .po")
    args = parser.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    po = parse(args.po.read_text(encoding="utf-8")) if args.po.exists() else []
    latin_america = parse(args.source.read_text(encoding="utf-8"))
    rules = load_rules()
    if args.command == "draft":
        print("\n".join(draft(po, latin_america, rules, args.changed)))
        return 0
    problems = check(po, latin_america, rules)
    print("\n".join(problems) if problems else f"{args.po.name}: every message adapted, no Latin American word left")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
