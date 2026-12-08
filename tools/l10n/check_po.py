#!/usr/bin/env python3
"""Check a translation (game/locale/<code>.po) against the template.

Godot loads the .po as it is, so a slip shows up only in play: a {slot} the game fills that
the translation lost, a translation of text the game no longer has, an ES2 token spelled
wrong. This catches them. Rules (docs/production/english_style.md):

* every msgid is in the template (with its msgctxt);
* the game's slots survive: %s and %d in the same number; $N $n $l $w $RESPECT $SELF when
  the source has them. A {name} slot may move or, where the language has no use for it,
  be left out (the template's header says so), but a translation may not invent one;
* in a language not written in Chinese: English grammar marks ({N:a|b}, {n:his} …,
  MessageGrammar) are well formed, and an ES2 pronoun token ($P, $p) is not used: English
  writes {N:his} / {n:him} instead; no text starts a sentence with $RESPECT or {respect}
  (the forms of address are lower case); no modern word from the style guide's Tone list
  (dude, okay, awesome, pal...); straight quotes and "...": the pixel font's curly double
  quotes and ellipsis are full-width Chinese forms (a letter is half as wide);
* in Chinese (zh_*.po): every slot and token stays, $P and $p included, as often as in the
  source: the sentence is the same sentence in other characters;
* in Korean (ko.po, docs/production/korean_style.md): slots as in a Latin language, $P/$p
  allowed (그, 그녀, 당신 fill them); a particle pair (을(를), (으)로, (이)라는...) only right
  after a slot or token, or opening a line that follows a name (an NPC's action): after
  written text the translator picks the form; no Han character and no Chinese punctuation
  (。，、：；！？「」『』（）, ……) is left: Korean writes . , : ; ! ? “ ” ‘ ’ ( ) and one ….
* in Japanese (ja.po, docs/production/japanese_style.md): slots as in a Latin language, $P/$p
  allowed (彼, 彼女, あなた fill them); every kanji is a Japanese form (JIS X 0208, the set
  the pixel face draws: 剣 not 剑, 気 not 气), so a Simplified character left behind shows up;
  no Chinese punctuation Japanese does not write (，；“ ” ‘ ’) and no ASCII "...": Japanese
  writes 、。「」『』 and ……
* in Russian (ru.po, docs/production/russian_style.md): slots as in a Latin language; no $P/$p
  (write {N:…}/{n:…} forms); {N:a|b} or three/four forms {N:вы|м|ж|ср}, no English pronoun;
  a case mark {:им} {:род} {:дат} {:вин} {:твор} {:пред} or {:счёт} only right after a slot or
  token (past closing quotes and tags): after written text the translator writes the case;
  {~:мн|м|ж|ср} (three or four forms) needs a case mark in the line to agree with;
  {#:1|2–4|5+} and {:счёт} need a number slot before them; no Han character, no Chinese
  punctuation (。，、：；！？「」『』（）……) and none the pixel face draws full width (“ ” …):
  Russian writes « », „ " inside, — and ...; a name slot inside a sentence carries a case mark
* in Spanish (es_419.po, docs/production/spanish_style.md): slots as in a Latin language; no $P/$p
  (write {N:tu|su}); {N:…} two to four forms (tú|other, tú|m|f, tú m|tú f|m|f), a form may hold an
  article mark; an article mark {:el} {:un} {:los} {:unos} {:0} or {:pl} only right after a slot or token, {:pl}
  after a number slot; a name slot or $N/$n in a line with words always carries one (Spanish
  needs the article, or none, marked); {~:m|f} or four forms need a marked name, {#:1|other} a
  number; ¿? and ¡! paired; no vosotros, no word from the style guide's never list; no Han
  character, no Chinese punctuation, no full-width “ ” …
* in Spain's Spanish (es_ES.po, adapted from es_419.po: spanish_style.md, Spain): the same, with
  Spain's never list (vosotros and coger are Spain's own; durazno and frijol are not)
* in Brazilian Portuguese (pt_BR.po, docs/production/portuguese_style.md): the Spanish rules with
  Portuguese's marks — {:o} {:um} {:os} {:uns} {:0} {:pl}, {jogador:m|f}, {N:você|other} (three
  forms você|m|f, {n:te|o|a}); no ¿ ¡; no tu-verbs of Portugal (vós, vosso), no word from the
  style guide's never list

A message under the context "crest" is a house's mark on its banner (the 声望 page): one
character, or one or two letters, and no two houses the same.

A message under the context "lit" is the forms a sentence writes a name in (Town Square → square;
several with | between), which the game looks for to light the name in a line (KeySpans): any
message the template has may get one.

`python tools/l10n/check_po.py [game/locale/en.po ...]` prints the problems; exit 1 if any.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
POT = REPOSITORY / "game/locale/eastern_stories.pot"
PRINTF = re.compile(r"%[sd]")
TOKENS = ("$RESPECT", "$SELF", "$N", "$n", "$l", "$w")
SLOT = re.compile(r"\{([a-z_]+)\}")
GRAMMAR = re.compile(r"\{([Nn]):([^{}]*)\}")
PRONOUNS = {"he", "him", "his", "himself"}
FULL_WIDTH = ("“", "”", "…")
# english_style.md, Tone: words that break the period in any line (a button's "OK" is the UI's own word).
# KoreanParticles: the pairs a Korean translation writes after a slot.
PARTICLE_PAIR = re.compile(r"\(으\)로|\(이\)(?=[가-힣])|(?:은\(는\)|는\(은\)|이\(가\)|가\(이\)|을\(를\)|를\(을\)|과\(와\)|와\(과\)|아\(야\)|야\(아\)|이여\(여\)|여\(이여\)|이었\(였\)|였\(이었\))")
# What a pair may follow: a {slot}, an ES2 token or %s/%d, past closing quotes and brackets.
PAIR_AFTER = re.compile(r"(\{[a-z_]+\}|\$(RESPECT|SELF|[NnPplw])|%[sd])[』」”’\"')\]》]*$")
HAN = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff]")
CHINESE_PUNCTUATION = ("。", "，", "、", "：", "；", "！", "？", "「", "」", "『", "』", "（", "）", "……")
# japanese_style.md: kanji outside JIS X 0208 that Japanese writes and the ja pixel face draws
# (a surname, a name's rare character). Add one only after checking both.
JAPANESE_EXTRA_KANJI = "逄佾璦妮彤翎庾玦鏢酆雩榭邢羿鄔魈芷玫"
NOT_JAPANESE_PUNCTUATION = ("，", "；", "“", "”", "‘", "’")
MODERN = re.compile(r"\b(dude|bro|okay|awesome|my bad|no worries|freaking|totally|pal|mate)\b", re.IGNORECASE)


def _unquote(chunks: list[str]) -> str:
    text = "".join(chunks)
    out = []
    i = 0
    while i < len(text):
        c = text[i]
        if c == "\\" and i + 1 < len(text):
            n = text[i + 1]
            out.append({"n": "\n", "t": "\t", '"': '"', "\\": "\\"}.get(n, n))
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def parse(path: Path) -> list[tuple[str, str, str]]:
    """(msgctxt, msgid, msgstr) for each entry but the header."""
    entries = []
    field = None
    parts: dict[str, list[str]] = {}

    def flush():
        if "msgid" in parts:
            msgid = _unquote(parts["msgid"])
            if msgid:
                entries.append((_unquote(parts.get("msgctxt", [])), msgid, _unquote(parts.get("msgstr", []))))
        parts.clear()

    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            if not line and parts:
                flush()
                field = None
            continue
        match = re.match(r'^(msgctxt|msgid|msgstr)\s+"(.*)"$', line)
        if match:
            if match.group(1) in ("msgctxt",) or (match.group(1) == "msgid" and "msgid" in parts):
                flush()
            field = match.group(1)
            parts[field] = [match.group(2)]
        elif line.startswith('"') and field:
            parts[field].append(line[1:-1])
    flush()
    return entries


def _count(text: str, token: str) -> int:
    # $n must not count the n of $N's neighbours: tokens are case-sensitive substrings.
    if token in ("$n", "$p"):
        return len(re.findall(re.escape(token) + r"(?![a-zA-Z])", text))
    if token == "$P":
        return len(re.findall(r"\$P(?![a-zA-Z])", text))
    return text.count(token)


def problems_in(po: Path, pot: Path = POT) -> list[str]:
    known = {(ctx, msgid) for ctx, msgid, _ in parse(pot)}
    # A name's forms as a sentence writes it (msgctxt "lit", KeySpans): any message the template has
    # may get them, so the game finds the name in a line to light it (关键信息高亮).
    known |= {("lit", msgid) for _ctx, msgid in list(known)}
    problems = []
    latin = not po.stem.startswith("zh")
    korean = po.stem.startswith("ko")
    japanese = po.stem.startswith("ja")
    russian = po.stem.startswith("ru")
    spanish = po.stem.startswith("es")
    portuguese = po.stem.startswith("pt")
    crests: dict[str, str] = {}
    for ctx, msgid, msgstr in parse(po):
        where = f"{po.name}: {msgid[:40]!r}"
        if (ctx, msgid) not in known:
            problems.append(f"{where}: not in the template (gone or changed)")
            continue
        if not msgstr:
            continue
        if ctx == "crest":
            # A house's mark on its banner (StandingBanner): it stands in a small disc, and it is
            # how a banner is told from the next one.
            if len(msgstr) > 2:
                problems.append(f"{where}: a crest is one character, or one or two letters")
            if msgstr in crests:
                problems.append(f"{where}: the crest {msgstr!r} is already {crests[msgstr]!r}'s")
            crests.setdefault(msgstr, msgid)
        if sorted(PRINTF.findall(msgid)) != sorted(PRINTF.findall(msgstr)):
            problems.append(f"{where}: %s/%d slots differ")
        for token in TOKENS:
            if _count(msgid, token) and not _count(msgstr, token):
                problems.append(f"{where}: lost {token}")
        if not latin:
            for token in TOKENS + ("$P", "$p"):
                if _count(msgid, token) != _count(msgstr, token):
                    problems.append(f"{where}: {token} differs")
            if sorted(SLOT.findall(msgid)) != sorted(SLOT.findall(msgstr)):
                problems.append(f"{where}: {{slots}} differ")
            continue
        if korean:
            problems.extend(_korean_problems(where, msgid, msgstr))
            continue
        if japanese:
            problems.extend(_japanese_problems(where, msgid, msgstr))
            continue
        if russian:
            problems.extend(_russian_problems(where, msgid, msgstr))
            continue
        if spanish:
            problems.extend(_romance_problems(where, msgid, msgstr, SPAIN if po.stem.startswith("es_ES") else SPANISH))
            continue
        if portuguese:
            problems.extend(_romance_problems(where, msgid, msgstr, PORTUGUESE))
            continue
        if "$P" in msgstr or re.search(r"\$p(?![a-zA-Z])", msgstr):
            problems.append(f"{where}: $P/$p in a translation: write {{N:his}} / {{n:him}}")
        source_slots = set(SLOT.findall(msgid))
        for slot in SLOT.findall(GRAMMAR.sub("", msgstr)):
            if slot not in source_slots:
                problems.append(f"{where}: invents the slot {{{slot}}}")
        for role, body in GRAMMAR.findall(msgstr):
            if "|" in body:
                if body.count("|") != 1 or not all(body.split("|")):
                    problems.append(f"{where}: bad form {{{role}:{body}}}")
            elif body not in PRONOUNS:
                problems.append(f"{where}: unknown pronoun {{{role}:{body}}}")
            if role == "n" and _count(msgid, "$n") == 0 and not re.search(r"\$p(?![a-zA-Z])", msgid):
                problems.append(f"{where}: {{n:…}} in a line with no $n (nor $p)")
        if re.search(r"(^|[.!?]\s+|[“\"]\s*)(\$RESPECT|\{respect\})", msgstr):
            problems.append(f"{where}: a sentence opens with a form of address (it is lower case)")
        if MODERN.search(msgstr) and not MODERN.search(msgid):
            problems.append(f"{where}: a modern word ({MODERN.search(msgstr).group(0)}): english_style.md, Tone")
        if any(mark in msgstr for mark in FULL_WIDTH):
            problems.append(f"{where}: a full-width “ ” or … (write \" and ...)")
    return problems


def _korean_problems(where: str, msgid: str, msgstr: str) -> list[str]:
    problems = []
    source_slots = set(SLOT.findall(msgid))
    for slot in SLOT.findall(msgstr):
        if slot not in source_slots:
            problems.append(f"{where}: invents the slot {{{slot}}}")
    for pair in PARTICLE_PAIR.finditer(msgstr):
        before = msgstr[: pair.start()]
        if before.strip() and not PAIR_AFTER.search(before):
            problems.append(f"{where}: a particle pair {pair.group(0)} after written text: write the form")
    if HAN.search(msgstr):
        problems.append(f"{where}: a Han character ({HAN.search(msgstr).group(0)}) in Korean")
    marks = [mark for mark in CHINESE_PUNCTUATION if mark in msgstr]
    if marks:
        problems.append(f"{where}: Chinese punctuation {' '.join(marks)} (write . , : ; ! ? “ ” ‘ ’ ( ) …)")
    return problems


def _japanese_problems(where: str, msgid: str, msgstr: str) -> list[str]:
    problems = []
    source_slots = set(SLOT.findall(msgid))
    for slot in SLOT.findall(msgstr):
        if slot not in source_slots:
            problems.append(f"{where}: invents the slot {{{slot}}}")
    if GRAMMAR.search(msgstr):
        problems.append(f"{where}: an English grammar mark {GRAMMAR.search(msgstr).group(0)} in Japanese")
    for char in sorted(set(HAN.findall(msgstr))):
        if char not in JAPANESE_EXTRA_KANJI and not _is_jis(char):
            problems.append(f"{where}: {char} is not a Japanese kanji form (a Simplified character?)")
    marks = [mark for mark in NOT_JAPANESE_PUNCTUATION if mark in msgstr]
    if marks:
        problems.append(f"{where}: Chinese punctuation {' '.join(marks)} (write 、 。 「」 『』)")
    if "..." in msgstr:
        problems.append(f"{where}: ASCII ... (write ……)")
    return problems


# RussianText: a case mark, an agreement with a name, a counted word.
RUSSIAN_CASE = re.compile(r"\{:([^{}]*)\}")
RUSSIAN_AGREE = re.compile(r"\{([~#]):([^{}]*)\}")
CASE_AFTER = re.compile(r"(\{[a-z_]+\}|\$(RESPECT|SELF|[NnPplw])|%[sd])[»“\"')]*(\[/[a-z]+\])*$")
# The first of three or four gender forms is the plural: ушли, рады, должны (a word ending -и/-ы),
# or the вы / plural pronoun (вас, вам, ваш…, их, них, ним).
PLURAL_FIRST = re.compile(r"(?:[иы](?:сь)?|\bва(?:с|м|ми|ш\w*)|\bн?и(?:х|м|ми))[\s,.!?»]*$")
# A slot filled with a name, which ru.po writes with a capital: inside a sentence it needs a case
# mark ({:им} for the nominative) so the game shows a common noun in lower case.
NAME_SLOT = re.compile(r"(\{(?:npc|item|target|who|master|teacher|whom|weapon|corpse|container|outlaw|zombie)\}|\$n(?![a-z]))(?![»\"]*\{:)")
RUSSIAN_CASES = ("им", "род", "дат", "вин", "твор", "пред", "счёт")
# The pixel face draws these with its Chinese glyphs, two letters wide.
RUSSIAN_WIDE = ("“", "”", "…")
NUMBER_SLOT = re.compile(r"%d|\{(count|n|amount|left|number|level|cost|silver|have|current|maximum|required|score|exp|percent|days|hours|times)\}")


def _russian_problems(where: str, msgid: str, msgstr: str) -> list[str]:
    problems = []
    source_slots = set(SLOT.findall(msgid))
    for slot in SLOT.findall(msgstr):
        if slot not in source_slots:
            problems.append(f"{where}: invents the slot {{{slot}}}")
    if "$P" in msgstr or re.search(r"\$p(?![a-zA-Z])", msgstr):
        problems.append(f"{where}: $P/$p in Russian: write {{N:вас|его|её}} forms")
    for token in TOKENS:
        # $n may stand for the source's $p (вам, ему: the one the $p was).
        stands_in = token == "$n" and re.search(r"\$p(?![a-zA-Z])", msgid)
        if _count(msgstr, token) and not _count(msgid, token) and not stands_in:
            problems.append(f"{where}: invents the token {token}")
    for role, body in GRAMMAR.findall(msgstr):
        forms = body.split("|")
        if len(forms) < 2 or len(forms) > 4 or not all(forms):
            problems.append(f"{where}: bad form {{{role}:{body}}} (two forms вы|other, or вы|м|ж|ср)")
        elif len(forms) > 2 and not PLURAL_FIRST.search(forms[0]):
            problems.append(f"{where}: {{{role}:{body}}} does not open with the plural (вы|м|ж|ср)")
        if role == "n" and _count(msgid, "$n") == 0 and not re.search(r"\$p(?![a-zA-Z])", msgid):
            problems.append(f"{where}: {{n:…}} in a line with no $n (nor $p)")
    cases = list(RUSSIAN_CASE.finditer(msgstr))
    for mark in cases:
        if mark.group(1) not in RUSSIAN_CASES:
            problems.append(f"{where}: unknown case mark {mark.group(0)} (им род дат вин твор пред, or счёт)")
        elif not CASE_AFTER.search(msgstr[: mark.start()]):
            problems.append(f"{where}: a case mark {mark.group(0)} after written text: write the form")
        if mark.group(1) == "счёт" and not NUMBER_SLOT.search(msgstr[: mark.start()]):
            problems.append(f"{where}: {{:счёт}} with no number slot before it")
    for mark in RUSSIAN_AGREE.finditer(msgstr):
        forms = mark.group(2).split("|")
        if mark.group(1) == "~":
            if len(forms) < 3 or len(forms) > 4 or not all(forms):
                problems.append(f"{where}: bad agreement {mark.group(0)} (мн|м|ж or мн|м|ж|ср)")
            elif not PLURAL_FIRST.search(forms[0]):
                problems.append(f"{where}: {mark.group(0)} does not open with the plural (мн|м|ж|ср)")
            if not cases:
                problems.append(f"{where}: {mark.group(0)} with no case-marked name to agree with")
        else:
            if len(forms) != 3 or not all(forms):
                problems.append(f"{where}: bad count {mark.group(0)} (three forms: 1|2–4|5+)")
            if not NUMBER_SLOT.search(msgstr[: mark.start()]) and not re.search(r"\d", msgstr[: mark.start()]):
                problems.append(f"{where}: {mark.group(0)} with no number before it")
    for mark in re.finditer(r"\{игрок:([^{}]*)\}", msgstr):
        forms = mark.group(1).split("|")
        if len(forms) != 2 or not all(forms):
            problems.append(f"{where}: bad player form {mark.group(0)} (two forms: м|ж)")
    for slot in NAME_SLOT.finditer(msgstr):
        before = re.sub(r"\[[^\]]*\]", "", msgstr[: slot.start()]).strip()
        if before and not before.endswith((".", "!", "?", "«", "\n")):
            problems.append(f"{where}: {slot.group(1)} inside a sentence with no case mark (write {{:им}} for the nominative)")
            break
    if HAN.search(msgstr):
        problems.append(f"{where}: a Han character ({HAN.search(msgstr).group(0)}) in Russian")
    marks = [mark for mark in CHINESE_PUNCTUATION if mark in msgstr]
    if marks:
        problems.append(f"{where}: Chinese punctuation {' '.join(marks)} (write . , : ; ! ? « » ( ) ...)")
    wide = [mark for mark in RUSSIAN_WIDE if mark in msgstr]
    if wide:
        problems.append(f"{where}: {' '.join(wide)} is drawn full width (write « », „ \" inside, ...)")
    return problems


# RomanceText (docs/production/spanish_style.md, portuguese_style.md): an article mark, an
# agreement, a counted word.
SPANISH_MARK = re.compile(r"\{:([^{}]*)\}")
SPANISH_MARKS = ("el", "un", "los", "unos", "0", "pl")
SPANISH_AGREE = re.compile(r"\{([~#]):([^{}]*)\}")
# A form of {N:…} may hold an article mark: {n:te golpea|golpea a $n{:el}}.
SPANISH_GRAMMAR = re.compile(r"\{([Nn]):((?:[^{}]|\{:[^{}|]*\})*)\}")
# A slot or token filled with a name: Spanish needs its article (or none) marked wherever it is.
SPANISH_NAME = re.compile(r"(\{(?:npc|item|target|who|master|teacher|whom|weapon|corpse|container|outlaw|zombie)\}|\$[Nn](?![a-zA-Z]))(?![\"']*\{:)")
# Words one side of the ocean reads as rude or as the other side's slang, and vosotros.
SPANISH_NEVER = re.compile(r"\b(coger|cog[ei]|concha|pendej\w*|ching\w*|vale|guay|mola|flipa\w*|chido|güey|che|boludo|okey|bro|chévere|vosotr[oa]s|vuestr[oa]s?|habéis|sois|os)\b", re.IGNORECASE)
# Spain's Spanish (es_ES.po): slang and rude words stay out; vosotros, os, coger and vale are Spain's
# own; the Latin American words es_es_rules.tsv and the adaptation replaced must not come back.
SPAIN_NEVER = re.compile(r"\b(pendej\w*|ching\w*|guay|mola|flipa\w*|chido|güey|che|boludo|okey|bro|chévere|vos|durazn\w*|frijol\w*|chiquit\w*|abarrotes|nomás)\b", re.IGNORECASE)
SPANISH_WIDE = ("“", "”", "…")
# Portugal's words, slurs and coarse words, chat spelling and the vós forms (portuguese_style.md, Tone).
PORTUGUESE_NEVER = re.compile(r"\b(rapariga\w*|miúd[oa]s?|gaj[oa]s?|fixe|bué|autocarro|comboio|pequeno-almoço|telemóve\w*|frigorífico|casa de banho|facto|factura|eléctric\w*|óptim\w*|puto|puta|bicha|viado|porra|caralho|cacete|vc|cê|vós|vosso|vossa|vossos|vossas|sois|tendes|estais|okay|parça|véi|tipo assim|gringo)\b", re.IGNORECASE)
SPANISH = {
    "language": "Spanish", "guide": "spanish_style.md", "marks": SPANISH_MARKS, "player": "jugador",
    "definite": "el", "forms": "tú|other, tú|m|f or tú m|tú f|m|f", "you": "tú", "owner": "tu|su",
    "never": SPANISH_NEVER, "inverted": True, "letters": "A-Za-zÁÉÍÓÚáéíóúñÑ",
}
SPAIN = {**SPANISH, "never": SPAIN_NEVER}
PORTUGUESE = {
    "language": "Portuguese", "guide": "portuguese_style.md", "marks": ("o", "um", "os", "uns", "0", "pl"),
    "player": "jogador", "definite": "o", "forms": "você|other, você|m|f or você m|você f|m|f", "you": "você",
    "owner": "seu|seu", "never": PORTUGUESE_NEVER, "inverted": False,
    "letters": "A-Za-zÁÉÍÓÚÂÊÔÃÕÀÇáéíóúâêôãõàç",
}


def _romance_problems(where: str, msgid: str, msgstr: str, language: dict) -> list[str]:
    problems = []
    source_slots = set(SLOT.findall(msgid))
    for slot in SLOT.findall(msgstr):
        if slot not in source_slots:
            problems.append(f"{where}: invents the slot {{{slot}}}")
    if "$P" in msgstr or re.search(r"\$p(?![a-zA-Z])", msgstr):
        problems.append(f"{where}: $P/$p in {language['language']}: write {{{{N:{language['owner']}}}}} forms")
    for token in TOKENS:
        stands_in = token == "$n" and re.search(r"\$p(?![a-zA-Z])", msgid)
        if _count(msgstr, token) and not _count(msgid, token) and not stands_in:
            problems.append(f"{where}: invents the token {token}")
    for role, body in SPANISH_GRAMMAR.findall(msgstr):
        forms = re.sub(r"\{:[^{}|]*\}", "", body).split("|")
        if len(forms) < 2 or len(forms) > 4 or not all(form.strip() or len(forms) == 2 for form in forms):
            problems.append(f"{where}: bad form {{{role}:{body}}} ({language['forms']})")
        if role == "n" and _count(msgid, "$n") == 0 and not re.search(r"\$p(?![a-zA-Z])", msgid):
            problems.append(f"{where}: {{n:…}} in a line with no $n (nor $p)")
    plain = SPANISH_GRAMMAR.sub(lambda m: re.sub(r"\{:[^{}|]*\}", "", m.group(0)), msgstr)
    marks = list(SPANISH_MARK.finditer(msgstr))
    for mark in marks:
        if mark.group(1) not in language["marks"]:
            problems.append(f"{where}: unknown article mark {mark.group(0)} ({' '.join(language['marks'])})")
        elif not CASE_AFTER.search(msgstr[: mark.start()]):
            problems.append(f"{where}: an article mark {mark.group(0)} after written text: write the article")
        if mark.group(1) == "pl" and not NUMBER_SLOT.search(msgstr[: mark.start()]):
            problems.append(f"{where}: {{:pl}} with no number slot before it")
    for mark in SPANISH_AGREE.finditer(plain):
        forms = mark.group(2).split("|")
        if mark.group(1) == "~":
            if len(forms) not in (2, 3, 4) or not all(forms):
                problems.append(f"{where}: bad agreement {mark.group(0)} (m|f, {language['you']}|m|f or m|f|mp|fp)")
            if not marks:
                problems.append(f"{where}: {mark.group(0)} with no marked name to agree with")
        else:
            if len(forms) != 2 or not all(forms):
                problems.append(f"{where}: bad count {mark.group(0)} (two forms: 1|other)")
            if not NUMBER_SLOT.search(plain[: mark.start()]) and not re.search(r"\d", plain[: mark.start()]):
                problems.append(f"{where}: {mark.group(0)} with no number before it")
    for mark in re.finditer(r"\{" + language["player"] + r":([^{}]*)\}", msgstr):
        forms = mark.group(1).split("|")
        if len(forms) != 2 or not all(forms):
            problems.append(f"{where}: bad player form {mark.group(0)} (two forms: m|f)")
    words = re.sub(r"\{[^{}]*\}|\$\w+|%[sd]|\[[^\]]*\]", "", msgstr)
    if re.search("[" + language["letters"] + "]{2}", words):
        for slot in SPANISH_NAME.finditer(msgstr):
            problems.append(f"{where}: {slot.group(1)} with no article mark (write {{:{language['marks'][0]}}}, {{:{language['marks'][1]}}} or {{:0}})")
            break
    if language["inverted"]:
        if msgstr.count("¿") != msgstr.count("?"):
            problems.append(f"{where}: ¿ and ? not paired")
        if msgstr.count("¡") != msgstr.count("!"):
            problems.append(f"{where}: ¡ and ! not paired")
    elif "¿" in msgstr or "¡" in msgstr:
        problems.append(f"{where}: ¿ or ¡ in {language['language']}")
    never = language["never"].search(words)
    if never:
        problems.append(f"{where}: {never.group(0)} ({language['guide']}, Tone: never)")
    if HAN.search(msgstr):
        problems.append(f"{where}: a Han character ({HAN.search(msgstr).group(0)}) in {language['language']}")
    chinese = [mark for mark in CHINESE_PUNCTUATION if mark in msgstr]
    if chinese:
        problems.append(f"{where}: Chinese punctuation {' '.join(chinese)} (write . , : ; ? ! \" ( ) ...)")
    wide = [mark for mark in SPANISH_WIDE if mark in msgstr]
    if wide:
        problems.append(f"{where}: {' '.join(wide)} is drawn full width (write \" and ...)")
    return problems


def _is_jis(char: str) -> bool:
    try:
        char.encode("cp932")
    except UnicodeEncodeError:
        return False
    return True


def main(argv: list[str]) -> int:
    paths = [Path(arg) for arg in argv] or sorted((REPOSITORY / "game/locale").glob("*.po"))
    found = []
    for path in paths:
        found.extend(problems_in(path))
    for problem in found:
        print(problem)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
