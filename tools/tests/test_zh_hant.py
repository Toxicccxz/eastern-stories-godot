"""tools/l10n/zh_hant.py: the Traditional Chinese draft and its rules (DECISIONS「繁體中文 (preview)」)."""

from __future__ import annotations

import importlib.util
import sys
import unittest
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPOSITORY / "tools/l10n"))

import zh_hant  # noqa: E402
from po_batch import Block  # noqa: E402


class RulesTest(unittest.TestCase):
    def test_the_rules_read(self) -> None:
        rules = zh_hant.load_rules()
        self.assertTrue(rules.phrases and rules.chars and rules.ui and rules.messages)
        for source, target in rules.phrases:
            self.assertEqual(len(source), len(target), source)
        self.assertEqual(rules.phrases, sorted(rules.phrases, key=lambda pair: len(pair[0])), "longer phrases come last and win")

    def test_interface_text_is_code_scenes_and_the_guide(self) -> None:
        self.assertTrue(zh_hant.is_interface(Block([], refs=["ui/world/map_page.gd"])))
        self.assertTrue(zh_hant.is_interface(Block([], refs=["data/common/codex.json"], notes=["guide.start paragraphs"])))
        self.assertFalse(zh_hant.is_interface(Block([], refs=["data/snow/rooms.json"], notes=["es2:d/snow/inn long"])))
        self.assertTrue(zh_hant.is_interface(Block([], refs=["data/common/tips.json"], notes=["popup hint"])))


@unittest.skipUnless(importlib.util.find_spec("opencc"), "OpenCC is a development tool (pip install opencc)")
class ConvertTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.converter = zh_hant.Converter()

    def test_the_story_keeps_its_words(self) -> None:
        cases = {
            "回雪亭镇的饮风客栈。": "回雪亭鎮的飲風客棧。",
            "额头上的汗还没干。": "額頭上的汗還沒乾。",
            "接过那卷抄本。": "接過那卷抄本。",
            "这里不准战斗。": "這裡不准戰鬥。",
            "接过信，就着窗口看了很久。": "接過信，就著窗口看了很久。",
            "卫沧澜……二十年没有消息了。": "衛滄瀾……二十年沒有消息了。",
            "他说：“这口剑。”": "他說：「這口劍。」",
            "风把萧辟尘送回了家。": "風把蕭辟塵送回了家。",
            "丑阴鬼卒": "丑陰鬼卒",
            "车上的箱子一只只吊进去": "車上的箱子一隻隻吊進去",
            "这里不比刀。要喂招，回研刀房来。": "這裡不比刀。要餵招，回研刀房來。",
            "船要停，就系缆。": "船要停，就繫纜。",
            "碑前的纸灰早被雨水冲没了。": "碑前的紙灰早被雨水沖沒了。",
            "摸上去是湿的。": "摸上去是濕的。",
            "会首只收替我们站过门口的人": "會首只收替我們站過門口的人",
            "草原先黑，天后黑。": "草原先黑，天後黑。",
            "隔夜再到院角听钟，别带钟槌。": "隔夜再到院角聽鐘，別帶鐘槌。",
            "你听钟嬷嬷说完。": "你聽鍾嬤嬤說完。",
            "两人的关系发生了变化。": "兩人的關係發生了變化。",
            "墙角潮湿发霉。": "牆角潮濕發霉。",
            "一绺湿发贴在颈边。": "一綹濕髮貼在頸邊。",
            "孩子举着面狮子跑过。": "孩子舉著麵獅子跑過。",
            "穿过松树林，绕到她身后。": "穿過松樹林，繞到她身後。",
            "你松指收杖。": "你鬆指收杖。",
            "浆糊还没干。": "漿糊還沒乾。",
            "一截系船，一截量过手腕。": "一截繫船，一截量過手腕。",
            "她准你说一句平日不敢说的话。": "她准你說一句平日不敢說的話。",
            "快清明了……": "快清明了……",
            "吁，慢些。": "吁，慢些。",
            "一封折了又折的信": "一封摺了又摺的信",
            "按八折算。": "按八折算。",
            "快克重，重克守。": "快剋重，重剋守。",
            "重招克守，你举着盾就得挨。": "重招剋守，你舉著盾就得挨。",
            "看布告的人": "看布告的人",
            "向潘军禅复命，当众复令。": "向潘軍禪復命，當眾復令。",
            "天蒙蒙亮，院里的牲口先醒了。": "天矇矇亮，院裡的牲口先醒了。",
            "那一枝，倒早替他扎了根。": "那一枝，倒早替他扎了根。",
            "白日里，莫要这样叫我。": "白日裡，莫要這樣叫我。",
        }
        for source, expected in cases.items():
            with self.subTest(source=source):
                self.assertEqual(self.converter.convert(source), expected)

    def test_a_word_alone(self) -> None:
        self.assertEqual(self.converter.convert("只"), "隻")
        self.assertEqual(self.converter.convert("坛"), "罈")
        self.assertEqual(self.converter.convert("克"), "剋")
        self.assertEqual(self.converter.convert("面"), "面", "a shield is counted by it")
        self.assertEqual(self.converter.convert("面", context="sign"), "麵", "over a noodle shop")
        self.assertEqual(self.converter.convert("面", context="topic"), "麵", "asked of its keeper")

    def test_the_interface_speaks_taiwan(self) -> None:
        self.assertEqual(self.converter.convert("切出窗口时暂停", interface=True), "切出視窗時暫停")
        self.assertEqual(self.converter.convert("语言已切换，但这项设置未能保存。", interface=True), "語言已切換，但這項設定未能儲存。")
        self.assertEqual(self.converter.convert("返回主菜单", interface=False), "返回主選單")
        self.assertEqual(self.converter.convert("这块屏幕放不下", interface=True), "這塊螢幕放不下")
        self.assertEqual(self.converter.convert("抢攻默认关。", interface=True), "搶攻預設關閉。")


if __name__ == "__main__":
    unittest.main()
