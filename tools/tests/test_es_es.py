"""tools/l10n/es_es.py: Spain's Spanish adapted from Latin America's (DECISIONS「Español (España)」)."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPOSITORY / "tools/l10n"))

import es_es  # noqa: E402
from po_batch import key_of, parse  # noqa: E402

SPAIN = REPOSITORY / "game/locale/es_ES.po"


def _po(*entries: tuple[str, str]) -> list:
    text = "".join(f'msgid "{msgid}"\nmsgstr "{msgstr}"\n\n' for msgid, msgstr in entries)
    return parse(text)


class RulesTest(unittest.TestCase):
    def setUp(self) -> None:
        self.rules = es_es.load_rules()

    def test_the_rules_read(self) -> None:
        self.assertTrue(self.rules.words and self.rules.keep and self.rules.ask)

    def test_words_change_whole_and_keep_their_capital(self) -> None:
        self.assertEqual(es_es.adapt("Arboleda de duraznos", "", self.rules), "Arboleda de melocotoneros")
        self.assertEqual(es_es.adapt("Inmortal Fruto de Durazno", "", self.rules), "Inmortal Fruto de Melocotón")
        self.assertEqual(es_es.adapt("Afuera empieza a llover. Allá afuera, en la plaza.", "", self.rules), "Fuera empieza a llover. Ahí fuera, en la plaza.")
        self.assertEqual(es_es.adapt("las afueras", "", self.rules), "las afueras", "a longer word is not touched")

    def test_a_kept_message_keeps_its_word(self) -> None:
        key = next(iter(self.rules.keep))
        word = next(iter(self.rules.keep[key]))
        self.assertEqual(es_es.adapt(f"más {word}", key, self.rules), f"más {word}")

    def test_draft_marks_what_a_person_reads(self) -> None:
        latin_america = _po(("你们走吧。", "Váyanse ustedes."), ("桃林", "Arboleda de duraznos"), ("门", "Puerta"))
        spain = _po(("门", "Puerta"))
        lines = es_es.draft(spain, latin_america, self.rules)
        self.assertEqual(lines[0], "# check: ustedes: vosotros when each one would be tú")
        self.assertIn(f"{key_of('', '你们走吧。')}\tVáyanse ustedes.", lines)
        self.assertIn(f"{key_of('', '桃林')}\tArboleda de melocotoneros", lines)
        self.assertFalse(any(line.startswith(key_of("", "门")) for line in lines), "a message es_ES.po has is not drafted again")

    def test_check_finds_a_missing_message_and_a_word_left(self) -> None:
        latin_america = _po(("桃林", "Arboleda de duraznos"), ("门", "Puerta"))
        problems = es_es.check(_po(("桃林", "Arboleda de duraznos")), latin_america, self.rules)
        self.assertEqual(len(problems), 2, problems)


class ShippedTest(unittest.TestCase):
    def test_es_es_is_adapted_from_every_latin_american_message(self) -> None:
        if not SPAIN.exists():
            self.skipTest("no es_ES.po")
        problems = es_es.check(parse(SPAIN.read_text(encoding="utf-8")), parse(es_es.LATIN_AMERICA.read_text(encoding="utf-8")), es_es.load_rules())
        self.assertEqual(problems, [], "\n".join(problems[:10]))


if __name__ == "__main__":
    unittest.main()
