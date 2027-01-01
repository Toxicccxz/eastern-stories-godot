#!/usr/bin/env python3
"""Extract the game's player text into a gettext template (game/locale/eastern_stories.pot).

The source language is Simplified Chinese: a message's ID is its source text. Godot's own
POT generator cannot run from the command line, does not see TranslationServer.translate()
(which non-Node code uses) nor const tables, and never reads the JSON content, so this tool
is the one extractor. It reads:

* GDScript (game/, without tests/ and addons/): the literal first argument (and literal
  context) of tr(), atr() and TranslationServer.translate(), and every other string literal
  that holds Chinese text. A `# NO_TRANSLATE` comment on the line, or in the comment lines
  right above it, leaves a literal out (Godot's convention); `# TRANSLATORS: ...` there
  becomes a note for the translator.
* Scenes (.tscn): text, tooltip_text, placeholder_text, title and popup item texts, except
  on nodes whose auto_translate_mode is disabled.
* The content files listed in game/data/content_manifest.json: the fields that are player
  text (names, descriptions, lines, topics...), see `_walk_json`. A document's top level may
  hold lists of records or one record (common/opening.json's `opening`).
* The words on signs (boards, flags, steles, door marks): a furnishing's look in the scenes and
  the voxel configs. A word of one or two characters that is also said elsewhere (面: noodles on
  a shop's sign, the "piece" shields are counted by) comes a second time under the context
  "sign", a topic that is also a measure word under "topic" (`Catalog.add_readings`).

`tools/tests/test_extract_pot.py` checks that every string with Chinese text in game/data is
either extracted or sits under a key listed there as never shown, so a new text key cannot be
forgotten silently.

`--check` fails when the committed template is out of date. `lint_concatenation()` reports
Chinese text glued to other text with `+`, which a translator cannot reorder.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[2]
GAME = "game"
POT_PATH = "game/locale/eastern_stories.pot"
MANIFEST = "game/data/content_manifest.json"
# Never shipped as player screens: the developer combat slice and an addon test scene.
DEV_ONLY_SCENES = frozenset({"scenes/combat/combat_vertical_slice.tscn", "scenes/mcp_test.tscn"})
SKIPPED_DIRECTORIES = ("tests/", "addons/")
TRANSLATE_CALLS = frozenset({"tr", "atr", "translate"})
# Developer output: errors, warnings and logs are never shown to the player.
DEBUG_CALLS = frozenset({"push_error", "push_warning", "print", "printerr", "prints", "print_debug", "print_rich", "assert"})
SCENE_TEXT_PROPERTIES = frozenset({"text", "tooltip_text", "placeholder_text", "title"})
# Content fields whose string values are player text.
TEXT_KEYS = frozenset({
    "name", "short", "long", "title", "nickname", "say", "emote", "fail", "accept_say",
    "refuse_say", "dry_say", "respect", "unit", "base_unit", "action", "then", "else", "gender",
    "damage_type", "done", "weapon_fail", "improved_line", "message", "line",
    "target", "quest_type", "ask_say", "again_say", "oath", "ask_tell", "success", "force_fail",
    "whisper", "commoners_only", "busy_say", "mana_fail", "sen_fail", "came", "caught", "standing",
    "tell", "dissolve", "tired", "clumsy", "ask", "choice", "wear_refusal", "closing",
    "water_fail", "catch_say", "escape_line", "deliver_say", "refused_line", "beat_line", "warn_line",
    "sorry_line", "label", "hint", "attack_ask", "attack_choice", "time_msg", "desc_msg", "locked",
    "style_word", "style_line", "summary", "intro", "seat",
    # A bounty tier's wait on the story, as the empty board says it (成长曲线 D).
    "after_hint",
    # A practice spot's line the first time it helps (DECISIONS「练功的地方」).
    "first_line",
    # 攻击 on one the story will not let the player fight (DECISIONS「不能动手的人」).
    "fight_deferred",
    # What an NPC shouts as it notices the player and turns on them (DECISIONS「势力线的仗」).
    "alert_say",
    # A trial's question before it, the deed it writes, its master's words when relenting or
    # when the player is out of breath (NpcTrial); a helper's line on leaving (fights_beside).
    "confirm", "notice", "deed", "relent_say", "rest_say", "fights_beside_leaves",
    # What is told as several of a kind go together: those spared (NpcHooks `spared.line_many`), those
    # who fought beside the player (`fights_beside_leaves_many`).
    "line_many", "fights_beside_leaves_many",
    # The 车马行 driver's word when one following the player will not ride (振远's 镖车, DECISIONS「车马行不拉」).
    "refuses_coach",
    # A skill's learn refusals (a family barred, no shield on the arm).
    "forbidden_refusal", "armor_refusal",
    # An NPC's own word for itself (rank_info/self, rankd.c query_self()): 小的.
    "self",
    # A move's intent group on the battle panel (战斗拍数 B).
    "group",
    # drop.c's refusal when no_drop is a sentence (`"no_drop": true` is ES2's default line, in code).
    "no_drop",
})
TEXT_LIST_KEYS = frozenset({"limbs", "name_pick", "killed_by_owner", "killed_by_other", "taken_lines", "faint_lines", "paragraphs", "sky_levels",
                            # The night watch's lines when it catches the player again (NpcWatch); a skill's group order.
                            "again_lines", "groups",
                            # What a shut door answers a knock with (DoorAnswerTable, a knock's `own`).
                            "answers"})
# Inside lines and messages `action` names a chat function (random_move, drink, perform...), not a label.
LINE_KEYS = (TEXT_KEYS - {"action"}) | frozenset({
    "open", "close", "push", "hold", "fall", "climb", "climb_observer", "fall_observer",
    "use", "bury", "book", "paper", "shout", "shut", "joined", "refused",
    "weak", "rolled", "search", "found", "nothing", "spawn", "list", "take", "empty",
    "lift", "closed", "read", "out", "open_below", "close_below", "close_beyond", "again",
    # What a topic asks before it is put (NpcTalk's `confirm`), and a sentence of an ending's card
    # or of a 势力's card on the 声望 page (EpilogueDefinition, FactionDefinition: {text, when}).
    "confirm", "text",
    # A landmark's line when its keeper sees it taken (`messages.guarded`).
    "guarded",
})
# Lists of identifiers inside walked text (an inquiry rule's marks), never shown.
ID_LIST_KEYS = frozenset({"asker_marks", "asker_lacks", "unmark_giver", "phase", "listed_marks", "listed_any", "confirm_any", "confirm_marks", "confirm_lacks", "ask_lacks", "marks_asker", "marks_giver"})
# Blocks of a record that are never shown: an attitude by condition (its words are ids), the
# ES2 values kept for the suites that pin a ported formula (`classic`: numbers and field names).
SKIPPED_BLOCKS = frozenset({"attitude", "classic"})
# The words a look writes on its face, and the longest that may read another way off a sign.
SIGN_KEYS = ("text", "flag", "brand", "mark")
SIGN_WORD = 2
SIGN_NOTE = "on a sign: short, its first letter a capital. Leave it untranslated where the word's plain translation reads well there"
TOPIC_NOTE = "the thing asked about, not the measure word. Leave it untranslated where the plain translation says that"
HEADER = """\
# Eastern Stories translation template.
# Source language: Simplified Chinese (zh_CN); each message ID is the source text.
# Generated by tools/l10n/extract_pot.py from the scripts, scenes and content files: do not edit.
# Keep every placeholder: {name} slots, %s and %d are filled by the game; in ES2 lines $N is the
# actor, $n the target, $p and $P their pronouns, $l a body part, $w a weapon, $RESPECT and $SELF
# forms of address. A {name} slot may be moved or, if the language has no use for it, left out.
msgid ""
msgstr ""
"Project-Id-Version: Eastern Stories\\n"
"MIME-Version: 1.0\\n"
"Content-Type: text/plain; charset=UTF-8\\n"
"Content-Transfer-Encoding: 8bit\\n"
"Language: zh_CN\\n"
"""

_CJK = re.compile("[\u3000-\u303f\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef]")
_IDENTIFIER_BEFORE_PAREN = re.compile(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(\s*$")
_ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "a": "\a", "b": "\b", "f": "\f", "v": "\v",
            "\\": "\\", '"': '"', "'": "'", "\n": ""}


@dataclass
class Entry:
    msgid: str
    context: str = ""
    notes: list[str] = field(default_factory=list)
    sources: list[str] = field(default_factory=list)


class Catalog:
    def __init__(self) -> None:
        self._entries: dict[tuple[str, str], Entry] = {}
        # Words on signs and topics to ask about, with where each is used; the messages said
        # anywhere but on a sign; the measure words. add_readings() compares them.
        self._signs: dict[str, list[str]] = {}
        self._topics: dict[str, list[tuple[str, str]]] = {}
        self._elsewhere: set[str] = set()
        self._units: set[str] = set()

    def add(self, msgid: str, source: str, *, context: str = "", note: str = "") -> None:
        if not context:
            self._elsewhere.add(msgid)
        self._put(msgid, source, context, note)

    def add_sign(self, data: object, source: str, key: str = "text") -> None:
        """What `data` (a sign's record) writes at `key`, under the `context` it names
        (VoxelLettering.words())."""
        # A character worn away (the lion's 「□」 brow) says nothing in any language.
        if not isinstance(data, dict) or not isinstance(data.get(key), str) or not has_chinese(data[key]):
            return
        word, context = data[key], str(data.get("context", ""))
        self._put(word, source, context, f"on a sign of the {context}, not a shop's" if context else "")
        if not context:
            self._signs.setdefault(word, []).append(source)

    def add_topic(self, topic: str, source: str, *, note: str) -> None:
        self.add(topic, source, note=note)
        self._topics.setdefault(topic, []).append((source, note))

    def add_unit(self, unit: str) -> None:
        self._units.add(unit)

    def add_readings(self) -> None:
        """The second message of a word that may read differently on a sign or as a topic
        (ShownText.word(): the context's translation first, else the plain one)."""
        for word, sources in self._signs.items():
            if len(word) <= SIGN_WORD and word in self._elsewhere:
                for source in sources:
                    self._put(word, source, "sign", SIGN_NOTE)
        for topic, uses in self._topics.items():
            if topic in self._units:
                for source, note in uses:
                    self._put(topic, source, "topic", f"{note}: {TOPIC_NOTE}")

    def _put(self, msgid: str, source: str, context: str, note: str) -> None:
        if not msgid.strip():
            return
        entry = self._entries.setdefault((context, msgid), Entry(msgid, context))
        if note and note not in entry.notes:
            entry.notes.append(note)
        if source not in entry.sources:
            entry.sources.append(source)

    def entries(self) -> list[Entry]:
        return list(self._entries.values())

    def has(self, msgid: str, context: str = "") -> bool:
        return (context, msgid) in self._entries


@dataclass
class Literal:
    value: str
    line: int
    start: int
    end: int
    prefix: str


@dataclass
class Script:
    literals: list[Literal]
    comments: dict[int, str]
    comment_only_lines: set[int]


def has_chinese(text: str) -> bool:
    return _CJK.search(text) is not None


# --- GDScript --------------------------------------------------------------------------


def scan_gdscript(source: str) -> Script:
    """Splits GDScript source into string literals and comments (by line, 1-based)."""
    literals: list[Literal] = []
    comments: dict[int, str] = {}
    code_lines: set[int] = set()
    index, line, length = 0, 1, len(source)
    while index < length:
        char = source[index]
        if char == "\n":
            line += 1
            index += 1
        elif char == "#":
            end = source.find("\n", index)
            end = length if end < 0 else end
            comments[line] = source[index:end]
            index = end
        elif char in "\"'":
            prefix = source[index - 1] if index > 0 and source[index - 1] in "&^r" else ""
            start, start_line = index, line
            value, index, line = _read_string(source, index, line, raw=prefix == "r")
            literals.append(Literal(value, start_line, start, index, prefix))
            code_lines.add(start_line)
        else:
            if not char.isspace():
                code_lines.add(line)
            index += 1
    comment_only = {number for number in comments if number not in code_lines}
    return Script(literals, comments, comment_only)


def _read_string(source: str, index: int, line: int, *, raw: bool) -> tuple[str, int, int]:
    quote = source[index]
    triple = source.startswith(quote * 3, index)
    delimiter = quote * 3 if triple else quote
    index += len(delimiter)
    parts: list[str] = []
    while index < len(source):
        if source.startswith(delimiter, index):
            return "".join(parts), index + len(delimiter), line
        char = source[index]
        if char == "\\" and index + 1 < len(source):
            following = source[index + 1]
            if raw:
                parts.append(char + following)
                index += 2
            elif following in "uU":
                width = 4 if following == "u" else 6
                parts.append(chr(int(source[index + 2:index + 2 + width], 16)))
                index += 2 + width
            else:
                parts.append(_ESCAPES.get(following, following))
                line += following == "\n"
                index += 2
            continue
        if char == "\n":
            if not triple:
                raise ValueError(f"unterminated string on line {line}")
            line += 1
        parts.append(char)
        index += 1
    raise ValueError(f"unterminated string starting on line {line}")


def _directive(script: Script, line: int) -> tuple[bool, str]:
    """(skip, translator note) from the line's own comment or the comment lines above it."""
    candidates: list[str] = []
    if line in script.comments:
        candidates.append(script.comments[line])
    above = line - 1
    while above in script.comment_only_lines:
        candidates.append(script.comments[above])
        above -= 1
    for comment in candidates:
        text = comment[1:].strip() if comment.startswith("#") else comment.strip()
        if text == "NO_TRANSLATE" or text.startswith("NO_TRANSLATE:"):
            return True, ""
        if text.startswith("TRANSLATORS:"):
            return False, text[len("TRANSLATORS:"):].strip()
    return False, ""


def _call_name(source: str, literal: Literal) -> str:
    """The function a literal is the first argument of, or ''."""
    start = literal.start - (1 if literal.prefix else 0)
    match = _IDENTIFIER_BEFORE_PAREN.search(source[max(0, start - 80):start])
    return match.group(1) if match else ""


def _second_argument(source: str, literal: Literal, script: Script) -> tuple[bool, Literal | None]:
    """tr("x") -> (True, None); tr("x", "ctx") -> (True, <"ctx">); tr("x", ctx) -> (False, None)."""
    rest = source[literal.end:]
    stripped = rest.lstrip()
    if not stripped.startswith(","):
        return True, None
    after_comma = literal.end + len(rest) - len(stripped) + 1
    following = next((item for item in script.literals if item.start >= after_comma), None)
    if following is None or source[after_comma:following.start].strip() not in ("", "&"):
        return False, None
    return True, following


def extract_gdscript(source: str, relative: str, catalog: Catalog) -> None:
    script = scan_gdscript(source)
    contexts: set[int] = set()
    for literal in script.literals:
        if literal.prefix == "^" or literal.start in contexts:
            continue
        skip, note = _directive(script, literal.line)
        if skip:
            continue
        call = _call_name(source, literal)
        if call in DEBUG_CALLS:
            continue
        if call in TRANSLATE_CALLS:
            # Godot's rule: a message whose context is not a literal is not extracted.
            literal_context, context = _second_argument(source, literal, script)
            if not literal_context:
                continue
            if context is not None:
                contexts.add(context.start)
            catalog.add(literal.value, relative, context="" if context is None else context.value, note=note)
        elif has_chinese(literal.value):
            catalog.add(literal.value, relative, note=note)


def lint_concatenation(source: str, relative: str) -> list[str]:
    """Chinese literals glued with `+`: they become fragments no translator can reorder."""
    script = scan_gdscript(source)
    errors: list[str] = []
    for literal in script.literals:
        if not has_chinese(literal.value) or _directive(script, literal.line)[0]:
            continue
        start = literal.start - (1 if literal.prefix else 0)
        before = source[:start].rstrip()
        after = source[literal.end:].lstrip()
        if before.endswith(("+", "+=")) or after.startswith("+"):
            errors.append(f"{relative}:{literal.line}: Chinese text joined with '+': {literal.value!r}")
    return errors


# --- Scenes -----------------------------------------------------------------------------

_SCENE_SECTION = re.compile(r"^\[(\w+)")
# A string property; Godot writes a multi-line value with real line breaks inside the quotes.
_SCENE_PROPERTY = re.compile(r'^([A-Za-z0-9_/]+) = "((?:[^"\\]|\\.)*)"\s*$', re.MULTILINE | re.DOTALL)


def extract_scene(text: str, relative: str, catalog: Catalog) -> None:
    pending: list[str] = []
    looks: list[dict] = []
    disabled = False

    def flush() -> None:
        if not disabled:
            for value in pending:
                catalog.add(value, relative)
            for look in looks:
                for key in SIGN_KEYS:
                    catalog.add_sign(look, relative, key)
        pending.clear()
        looks.clear()

    lines = text.splitlines()
    index = 0
    while index < len(lines):
        line = lines[index]
        index += 1
        if _SCENE_SECTION.match(line):
            flush()
            disabled = False
            continue
        if line.startswith("auto_translate_mode = 2"):
            disabled = True
            continue
        if line.startswith("metadata/look = {"):
            # A furnishing's words (a notice, a board, a cart's banner), drawn by the voxel view.
            try:
                look = json.loads(line[len("metadata/look = "):])
            except json.JSONDecodeError as error:
                raise ValueError(f"{relative}: a furnishing's look is not one line of JSON: {line[:60]!r}") from error
            looks.append(look)
            continue
        if not re.match(r'^[A-Za-z0-9_/]+ = "', line):
            continue
        # Join the following lines until the quoted value closes.
        while not _SCENE_PROPERTY.fullmatch(line) and index < len(lines):
            line += "\n" + lines[index]
            index += 1
        match = _SCENE_PROPERTY.fullmatch(line)
        if match is None:
            raise ValueError(f"{relative}: unterminated string: {line[:60]!r}")
        name, value = match.group(1), _unescape_scene(match.group(2))
        if name in SCENE_TEXT_PROPERTIES or (name.startswith("popup/item_") and name.endswith("/text")):
            pending.append(value)
    flush()


def _unescape_scene(value: str) -> str:
    return re.sub(r"\\(.)", lambda match: _ESCAPES.get(match.group(1), match.group(1)), value)


# --- Content ----------------------------------------------------------------------------


def extract_content(document: object, relative: str, catalog: Catalog) -> None:
    if isinstance(document, dict) and ("journal_chains" in document or "codex_topics" in document):
        _extract_journal(document, relative, catalog)
        return
    if isinstance(document, dict) and "quests" in document:
        _extract_quests(document, relative, catalog)
        return
    if isinstance(document, dict) and "factions" in document:
        # The 声望 page's houses (FactionDefinition): where each is; its name and sentences are walked below.
        for faction in document["factions"]:
            if isinstance(faction, dict) and isinstance(faction.get("place"), str):
                catalog.add(faction["place"], relative, note=f"{faction.get('id', '')} place")
            if isinstance(faction, dict) and isinstance(faction.get("crest"), str):
                catalog.add(faction["crest"], relative, context="crest", note=f"{faction.get('name', '')}'s crest on its banner: ONE character (or one or two letters), a different one for each house")
    # A document's own list of lines (day_phases.json sky_levels: natured.c's weather_msg).
    if isinstance(document, dict):
        for key, value in document.items():
            if key in TEXT_LIST_KEYS and isinstance(value, list):
                for item in value:
                    if isinstance(item, str):
                        catalog.add(item, relative, note=key)
    for record in _records(document):
        _walk_json(record, relative, str(record.get("id", "")), catalog)


def _add_checklist(record: dict, relative: str, owner: str, catalog: Catalog) -> None:
    """The 任务 page's rows under the objective (StoryQuestDefinition.CheckRow) of a step or of the
    whole quest: each row's label and the half sentence said while it does not hold."""
    for row in record.get("checklist", []):
        if not isinstance(row, dict):
            continue
        for key in ("label", "missing"):
            if isinstance(row.get(key), str) and row[key]:
                catalog.add(row[key], relative, note=f"{owner} checklist.{key}")


def _extract_quests(document: dict, relative: str, catalog: Catalog) -> None:
    """The quests (任务系统, StoryQuestDefinition): title, region, summary, each step's objective,
    text and checklist rows, each option's text, and the deeds their rewards write; ids, lines and
    conditions are never shown."""
    for quest in document.get("quests", []):
        if not isinstance(quest, dict):
            continue
        quest_id = str(quest.get("id", ""))
        for key in ("title", "region", "summary"):
            if isinstance(quest.get(key), str):
                catalog.add(quest[key], relative, note=f"{quest_id} {key}")
        # What the 任务 page says of a line cut short (线断了).
        lapses = quest.get("lapses")
        if isinstance(lapses, dict) and isinstance(lapses.get("text"), str):
            catalog.add(lapses["text"], relative, note=f"{quest_id} lapses.text")
        for other in quest.get("lapses_also", []):
            if isinstance(other, dict) and isinstance(other.get("text"), str):
                catalog.add(other["text"], relative, note=f"{quest_id} lapses_also.text")
        reward = quest.get("reward")
        if isinstance(reward, dict) and isinstance(reward.get("deed"), str):
            catalog.add(reward["deed"], relative, note=f"{quest_id} reward.deed")
        _add_rank(reward, relative, f"{quest_id} reward.rank.title", catalog)
        # The quest's own rows, shown whichever step is the one to do (任务级清单: 「疑点」).
        _add_checklist(quest, relative, quest_id, catalog)
        for step in quest.get("steps", []):
            if not isinstance(step, dict):
                continue
            step_id = f"{quest_id}/{step.get('id', '')}"
            for key in ("objective", "text"):
                if isinstance(step.get(key), str) and step[key]:
                    catalog.add(step[key], relative, note=f"{step_id} {key}")
            # A plain step's own deed (势力线: a deed done half way down a line).
            step_reward = step.get("reward")
            if isinstance(step_reward, dict) and isinstance(step_reward.get("deed"), str):
                catalog.add(step_reward["deed"], relative, note=f"{step_id} reward.deed")
            _add_rank(step_reward, relative, f"{step_id} reward.rank.title", catalog)
            _add_checklist(step, relative, step_id, catalog)
            for option in step.get("options", []):
                if not isinstance(option, dict):
                    continue
                option_id = f"{step_id}/{option.get('id', '')}"
                if isinstance(option.get("text"), str):
                    catalog.add(option["text"], relative, note=f"{option_id} text")
                option_reward = option.get("reward")
                if isinstance(option_reward, dict) and isinstance(option_reward.get("deed"), str):
                    catalog.add(option_reward["deed"], relative, note=f"{option_id} reward.deed")
                _add_rank(option_reward, relative, f"{option_id} reward.rank.title", catalog)


def _add_rank(reward: object, relative: str, note: str, catalog: Catalog) -> None:
    """A reward's rank title is shown inside the family title (封山剑派第十四代大弟子)."""
    if isinstance(reward, dict) and isinstance(reward.get("rank"), dict) and isinstance(reward["rank"].get("title"), str):
        catalog.add(reward["rank"]["title"], relative, note=note)
    # 分宗: the title in the branch, shown the same way (封山剑派北宗第十四代弟子).
    if isinstance(reward, dict) and isinstance(reward.get("branch"), dict) and isinstance(reward["branch"].get("title"), str):
        catalog.add(reward["branch"]["title"], relative, note=note.replace("rank", "branch"))


def _extract_journal(document: dict, relative: str, catalog: Catalog) -> None:
    """The 任务 page's chains (title, region, 建议, entry texts) and the 百科's topics (title, paragraphs)."""
    for chain in document.get("journal_chains", []):
        chain_id = str(chain.get("id", ""))
        for key in ("title", "region"):
            if isinstance(chain.get(key), str):
                catalog.add(chain[key], relative, note=f"{chain_id} {key}")
        # A guide chain's 建议 on the status card (DECISIONS「引路指第一件没做的事」).
        for advice in chain.get("advice", []):
            if isinstance(advice.get("text"), str):
                catalog.add(advice["text"], relative, note=f"{chain_id} advice")
        for entry in chain.get("entries", []):
            # An entry that ends a case nobody gave out writes a deed (DECISIONS「志怪甲」).
            for key in ("text", "deed"):
                if isinstance(entry.get(key), str):
                    catalog.add(entry[key], relative, note=f"{chain_id}/{entry.get('id', '')} {key}")
    for topic in document.get("codex_topics", []):
        topic_id = str(topic.get("id", ""))
        for key in ("group", "title"):
            if isinstance(topic.get(key), str):
                catalog.add(topic[key], relative, note=f"{topic_id} {key}")
        for paragraph in topic.get("paragraphs", []):
            if isinstance(paragraph, dict):
                paragraph = paragraph.get("heading")
            if isinstance(paragraph, str):
                catalog.add(paragraph, relative, note=f"{topic_id} paragraphs")


def _records(document: object) -> list[dict]:
    """The records of a content document: the dictionaries in its top-level lists, and a
    top-level dictionary as one record (common/opening.json's `opening`)."""
    if not isinstance(document, dict):
        return []
    records: list[dict] = []
    for value in document.values():
        if isinstance(value, list):
            records.extend(item for item in value if isinstance(item, dict))
        elif isinstance(value, dict):
            records.append(value)
    return records


def _walk_json(node: object, relative: str, record_id: str, catalog: Catalog, path: str = "") -> None:
    if isinstance(node, list):
        for item in node:
            _walk_json(item, relative, record_id, catalog, path)
        return
    if not isinstance(node, dict):
        return
    for key, value in node.items():
        here = f"{path}.{key}" if path else key
        note = f"{record_id} {here}".strip()
        if key in SKIPPED_BLOCKS and isinstance(value, dict):
            continue
        if key in TEXT_KEYS and isinstance(value, str):
            catalog.add(value, relative, note=note)
            if key in ("unit", "base_unit"):
                catalog.add_unit(value)
        elif key == "weapon" and isinstance(value, str) and path.endswith("actions"):
            # A move's own $w when bare-handed (combatd.c: 右手食指); elsewhere `weapon` is a skill type.
            catalog.add(value, relative, note=note)
        elif key == "questions" and isinstance(value, list):
            # An act's questions (ScriptedAct `questions`): each question's text and its answers'.
            for question in value:
                if not isinstance(question, dict):
                    continue
                if isinstance(question.get("text"), str):
                    catalog.add(question["text"], relative, note=f"{note}.text")
                for answer in question.get("answers", []):
                    if isinstance(answer, dict) and isinstance(answer.get("text"), str):
                        catalog.add(answer["text"], relative, note=f"{note}.answers.text")
        elif key in TEXT_LIST_KEYS and isinstance(value, list):
            for item in value:
                if isinstance(item, str):
                    catalog.add(item, relative, note=note)
                elif isinstance(item, dict):
                    # A door table's answers: each {phases, when, answers: [lines]} (DoorAnswerTable).
                    _walk_json(item, relative, record_id, catalog, here)
        elif key == "keys" and isinstance(value, list):
            # A line's marked words (NpcLine.keys, 关键信息高亮): each is looked for in the shown line in
            # the shown language, so each is translated as the line's own translation writes it.
            for item in value:
                if isinstance(item, str) and has_chinese(item):
                    catalog.add(item, relative, context="lit", note=f"{note}: a word lit in the line it stands in. Leave it untranslated where that line's translation writes the word as the word's own translation does; else give the form the line uses (the strip, not Cloth Strip)")
        elif key == "choose" and isinstance(value, dict):
            # An act's choice (ScriptedAct `choose`, 大会 B): what is asked, each option and why one is greyed,
            # then the options' own questions and steps.
            if isinstance(value.get("text"), str):
                catalog.add(value["text"], relative, note=f"{note}.text")
            for option in value.get("options", []):
                if not isinstance(option, dict):
                    continue
                if isinstance(option.get("text"), str):
                    catalog.add(option["text"], relative, note=f"{note}.options.text")
                for locked in option.get("locked", []):
                    if isinstance(locked, dict) and isinstance(locked.get("text"), str):
                        catalog.add(locked["text"], relative, note=f"{note}.options.locked.text")
                _walk_json({k: v for k, v in option.items() if k not in ("text", "locked")}, relative, record_id, catalog, f"{here}.options")
        elif key == "name_parts" and isinstance(value, list):
            # A name drawn part by part (huyuan.c): every name it can make is shown whole.
            names = [""]
            for part in value:
                names = [name + str(word) for name in names for word in part]
            for name in names:
                catalog.add(name, relative, note=note)
        elif key == "inquiry" and isinstance(value, dict):
            for topic, answer in value.items():
                if has_chinese(topic):
                    catalog.add_topic(topic, relative, note=f"{record_id} inquiry topic")
                _walk_text(answer, relative, f"{record_id} inquiry.{topic}", catalog)
        elif key in ("messages", "chat_msg", "chat_msg_combat", "dodge_messages", "parry_messages", "lines", "pass_lines", "without", "shop_front", "summoned", "combat_chat_msg"):
            _walk_text(value, relative, note, catalog)
        elif key == "act" and isinstance(value, dict):
            # A room's own command (RoomActDefinition): its button's verb, then its acts.
            if isinstance(value.get("verb"), str):
                catalog.add(value["verb"], relative, note=f"{note}.verb")
            _walk_json(value, relative, record_id, catalog, here)
        elif key == "relay_say" and isinstance(value, dict):
            # What the player can say beside the NPC (the 接话 button), and its answers.
            for phrase, answer in value.items():
                if has_chinese(phrase):
                    catalog.add(phrase, relative, note=f"{record_id} relay_say phrase")
                _walk_text(answer, relative, f"{record_id} relay_say.{phrase}", catalog)
        elif key == "refuses" and isinstance(value, dict):
            # A room's answer to a carried item's command (ZoneDefinition.refusal()).
            for command, line in value.items():
                if isinstance(line, str):
                    catalog.add(line, relative, note=f"{note}.{command}")
        elif key == "notes" and isinstance(value, list):
            # A note_maze's notes (d/choyin/taolin.c): what each reads; its way is an ID.
            for item in value:
                if isinstance(item, dict) and isinstance(item.get("text"), str):
                    catalog.add(item["text"], relative, note=f"{note}.text")
        elif key == "guides" and isinstance(value, list):
            # A school's guide (families.json, 战斗拍数 D): what it teaches, its lesson's lines and verdicts.
            for guide in value:
                if not isinstance(guide, dict):
                    continue
                for text in guide.get("teach", []):
                    if isinstance(text, str):
                        catalog.add(text, relative, note=f"{note} {guide.get('skill', '')} teach")
                if isinstance(guide.get("teach_topic"), str):
                    catalog.add_topic(guide["teach_topic"], relative, note=f"{note} {guide.get('skill', '')} teach_topic")
                lesson = guide.get("lesson", {})
                for field in ("accept", "earned", "not_earned", "player_earned", "refuse_hurt", "refuse_family", "refuse_elsewhere", "row", "row_hint"):
                    if isinstance(lesson.get(field), str):
                        catalog.add(lesson[field], relative, note=f"{note} {guide.get('skill', '')} lesson.{field}")
                # 师娘彩蛋 花紫会 H2: a lesson with a goal says why it will not go again tonight.
                goal = lesson.get("goal", {})
                if isinstance(goal, dict) and isinstance(goal.get("refuse_again"), str):
                    catalog.add(goal["refuse_again"], relative, note=f"{note} {guide.get('skill', '')} lesson.goal.refuse_again")
                # 师娘彩蛋 番坊 G2: a lesson of waiting says so to one who struck first.
                if isinstance(goal, dict) and isinstance(goal.get("struck_first"), str):
                    catalog.add(goal["struck_first"], relative, note=f"{note} {guide.get('skill', '')} lesson.goal.struck_first")
                for text in lesson.get("rounds", []):
                    if isinstance(text, str):
                        catalog.add(text, relative, note=f"{note} {guide.get('skill', '')} lesson.rounds")
        elif key == "question" and isinstance(value, dict):
            # A family's question to a newcomer (families.json, 练功 四): what is asked, the two
            # answers, and the line that comes back in a fight.
            for field in ("ask", "answer_missed", "answer", "echo"):
                if isinstance(value.get(field), str):
                    catalog.add(value[field], relative, note=f"{note} question.{field}")
        elif key == "hearsay" and isinstance(value, list):
            # The town's hearsay about a school (families.json): the topic it hangs on and the line.
            for line in value:
                if isinstance(line, dict):
                    for field in ("topic", "say"):
                        if isinstance(line.get(field), str):
                            catalog.add(line[field], relative, note=f"{note} {line.get('npc', '')} {field}")
        elif key == "valid_learn" and isinstance(value, dict):
            # A skill's valid_learn() lines, keyed by the rule that refuses.
            for rule, line in value.items():
                if isinstance(line, str):
                    catalog.add(line, relative, note=f"{note}.{rule}")
        elif isinstance(value, (dict, list)):
            _walk_json(value, relative, record_id, catalog, here)


def _walk_text(node: object, relative: str, note: str, catalog: Catalog) -> None:
    """Every string under `node` is text; dictionaries in it are walked as records."""
    if isinstance(node, str):
        catalog.add(node, relative, note=note)
    elif isinstance(node, list):
        for item in node:
            _walk_text(item, relative, note, catalog)
    elif isinstance(node, dict):
        for key, value in node.items():
            if key in ID_LIST_KEYS:
                continue
            if isinstance(value, str) and key in LINE_KEYS:
                catalog.add(value, relative, note=f"{note}.{key}")
            elif isinstance(value, (dict, list)):
                _walk_text(value, relative, f"{note}.{key}", catalog)


# --- Catalog ----------------------------------------------------------------------------


def _game_files(repository: Path, suffix: str) -> list[Path]:
    root = repository / GAME
    result: list[Path] = []
    for path in sorted(root.rglob(f"*{suffix}")):
        relative = path.relative_to(root).as_posix()
        if relative.startswith(SKIPPED_DIRECTORIES) or relative in DEV_ONLY_SCENES:
            continue
        result.append(path)
    return result


def build_catalog(repository: Path = REPOSITORY) -> Catalog:
    catalog = Catalog()
    root = repository / GAME
    for path in _game_files(repository, ".tscn"):
        extract_scene(path.read_text(encoding="utf-8"), path.relative_to(root).as_posix(), catalog)
    for path in _game_files(repository, ".gd"):
        extract_gdscript(path.read_text(encoding="utf-8"), path.relative_to(root).as_posix(), catalog)
    manifest = json.loads((repository / MANIFEST).read_text(encoding="utf-8"))
    for name in manifest["files"]:
        path = root / "data" / name
        extract_content(json.loads(path.read_text(encoding="utf-8")), f"data/{name}", catalog)
    # Words printed on the documents and the guard token shown during scenes.
    stage = root / "data/common/scene_stage.json"
    if stage.exists():
        data = json.loads(stage.read_text(encoding="utf-8"))
        for look in data.get("unroll", {}).get("looks", {}).values():
            for line in [look["line"], *look["added"]]:
                catalog.add(line, "data/common/scene_stage.json")
        catalog.add(data.get("open_ranks", {}).get("inscription", ""), "data/common/scene_stage.json")
    outlooks = root / "data/common/outlooks.json"
    if outlooks.exists():
        for spot in json.loads(outlooks.read_text(encoding="utf-8"))["spots"].values():
            for key in ("name", "line"):
                catalog.add(spot[key], "data/common/outlooks.json")
    # PersonLooks: only an outfit's inspection text is shown. Its art notes are private.
    for path in sorted((root / "data").glob("*/appearances.json")):
        source = path.relative_to(root).as_posix()
        for key, card in json.loads(path.read_text(encoding="utf-8"))["people"].items():
            if "long" in card:
                catalog.add(card["long"], source, note=f"{key} long")
    for path in sorted((root / "data").glob("*/passersby.json")):
        source = path.relative_to(root).as_posix()
        data = json.loads(path.read_text(encoding="utf-8"))
        for text in [*data["greetings"], *data["cries"], data["warning"]]:
            catalog.add(text, source)
        catalog.add(data.get("challenge", ""), source)
        if "show" in data:
            for key in ("opening", "finish", "learn", "paid", "short"):
                catalog.add(data["show"][key], source)
        for role in data["roles"].values():
            for text in [role["name"], *role["lines"]]:
                catalog.add(text, source)
        for call in data.get("calls", []):
            catalog.add(call["line"], source)
        for pair in data["exchanges"]:
            for text in (pair["ask"], pair["answer"]):
                catalog.add(text, source)
        for cue in data["chimes"].values():
            catalog.add(cue["text"], source)
    # Map presentation signs and entrance titles are also translated by the voxel view.
    for path in sorted((root / "data").glob("*/voxel/*.json")):
        config = json.loads(path.read_text(encoding="utf-8"))
        source = path.relative_to(root).as_posix()
        for prop in config.get("props", []):
            for key in SIGN_KEYS:
                catalog.add_sign(prop, source, key)
            # A city gate's name board (gate_tower's `plaque`).
            catalog.add_sign(prop.get("plaque"), source)
        for entrance in config.get("entrances", {}).values():
            if isinstance(entrance.get("title"), str):
                catalog.add(entrance["title"], source)
        # A building's board over its door, the pennant hung out beside it and the sign hung
        # square off its wall (雪亭镇立面细化's `blade_sign`), the name a child's growth is notched
        # under on the jamb (`height_marks`). A banner pole over a roof is a layout look
        # (`pole_banner`), its text read with the painted scene's furnishings.
        for building in config.get("buildings", []):
            for key in ("signboard", "hanging_flag", "blade_sign"):
                catalog.add_sign(building.get(key), source)
            catalog.add_sign(building, source, "height_marks")
        # The great word painted on a door (the 当铺's 当).
        for look in config.get("door_looks", {}).values():
            catalog.add_sign(look, source)
    catalog.add_readings()
    return catalog


def lint_repository(repository: Path = REPOSITORY) -> list[str]:
    root = repository / GAME
    errors: list[str] = []
    for path in _game_files(repository, ".gd"):
        errors.extend(lint_concatenation(path.read_text(encoding="utf-8"), path.relative_to(root).as_posix()))
    return errors


def _po_string(text: str) -> str:
    escaped = text.replace("\\", "\\\\").replace('"', '\\"').replace("\t", "\\t").replace("\r", "\\r")
    lines = escaped.split("\n")
    if len(lines) == 1:
        return f'"{lines[0]}"'
    parts = [f'"{line}\\n"' for line in lines[:-1]]
    if lines[-1]:
        parts.append(f'"{lines[-1]}"')
    return '""\n' + "\n".join(parts)


def render_pot(catalog: Catalog) -> str:
    blocks = [HEADER]
    for entry in catalog.entries():
        lines: list[str] = []
        lines.extend(f"#. {note}" for note in entry.notes)
        lines.append("#: " + " ".join(entry.sources))
        if entry.context:
            lines.append(f"msgctxt {_po_string(entry.context)}")
        lines.append(f"msgid {_po_string(entry.msgid)}")
        lines.append('msgstr ""')
        blocks.append("\n".join(lines) + "\n")
    return "\n".join(blocks)


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--repository", type=Path, default=REPOSITORY)
    parser.add_argument("--check", action="store_true", help="fail when the committed template is out of date")
    return parser


def main(argv: list[str] | None = None) -> int:
    args = _parser().parse_args(argv)
    repository = args.repository.resolve()
    text = render_pot(build_catalog(repository))
    target = repository / POT_PATH
    if args.check:
        current = target.read_text(encoding="utf-8") if target.is_file() else ""
        if current != text:
            print(f"ERROR: {POT_PATH} is out of date: run python tools/l10n/extract_pot.py", file=sys.stderr)
            return 1
        print(f"{POT_PATH} is current")
        return 0
    target.parent.mkdir(parents=True, exist_ok=True)
    with target.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    print(f"wrote {POT_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
