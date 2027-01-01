#!/usr/bin/env python3
"""Validate all 7 WenyanQuest JSON data files against docs/SPEC.md."""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any

DATA_DIR = Path(__file__).resolve().parent.parent / "WenyanQuest" / "Resources" / "Data"

VALID_TEXT_CATEGORIES = {"語錄與諸子", "史傳表議", "山水遊記", "唐詩宋詞"}
VALID_LEXICON_CATEGORIES = {"實詞", "虛詞", "通假字", "古今異義", "一詞多義", "詞類活用"}
VALID_DIFFICULTIES = {"入門", "進階", "DSE實戰"}
VALID_QUESTION_TYPES = {"multipleChoice", "wordOrder", "matchPairs", "clozeFill"}


class Validator:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.question_ids: dict[str, str] = {}
        self.text_ids: set[str] = set()
        self.lexicon_ids: set[str] = set()
        self.passage_ids: set[str] = set()
        self.guide_ids: set[str] = set()
        self.unit_ids: set[str] = set()
        self.lesson_ids: set[str] = set()
        self.cloze_ids: set[str] = set()
        self.paragraph_ids: set[str] = set()
        self.quote_ids: set[str] = set()
        self.framework_ids: set[str] = set()
        self.drill_ids: set[str] = set()

    def err(self, ctx: str, msg: str) -> None:
        self.errors.append(f"[{ctx}] {msg}")

    def non_empty_str(self, obj: dict[str, Any], key: str, ctx: str) -> str:
        val = obj.get(key)
        if not isinstance(val, str) or not val.strip():
            self.err(ctx, f"missing or empty string field '{key}'")
            return ""
        return val

    def check_unique(self, bucket: set[str], value: str, label: str, ctx: str) -> None:
        if not value:
            return
        if value in bucket:
            self.err(ctx, f"duplicate {label} id '{value}'")
        bucket.add(value)

    def load_json(self, filename: str) -> Any:
        path = DATA_DIR / filename
        if not path.is_file():
            self.err(filename, f"file not found: {path}")
            return None
        try:
            with path.open("r", encoding="utf-8") as f:
                return json.load(f)
        except json.JSONDecodeError as exc:
            self.err(filename, f"invalid JSON: {exc}")
            return None

    def validate_glosses(self, glosses: Any, ctx: str) -> None:
        if not isinstance(glosses, list) or not glosses:
            self.err(ctx, "'glosses' must be a non-empty array")
            return
        for idx, g in enumerate(glosses):
            gctx = f"{ctx}.glosses[{idx}]"
            if not isinstance(g, dict):
                self.err(gctx, "must be an object")
                continue
            self.non_empty_str(g, "word", gctx)
            self.non_empty_str(g, "meaning", gctx)
            self.non_empty_str(g, "pos", gctx)

    def validate_question(self, q: Any, ctx: str) -> None:
        if not isinstance(q, dict):
            self.err(ctx, "question must be an object")
            return
        qid = self.non_empty_str(q, "id", ctx)
        if qid:
            if qid in self.question_ids:
                self.err(ctx, f"duplicate question id '{qid}' (also at {self.question_ids[qid]})")
            else:
                self.question_ids[qid] = ctx
        qtype = self.non_empty_str(q, "type", ctx)
        self.non_empty_str(q, "skillTag", ctx)
        self.non_empty_str(q, "prompt", ctx)
        self.non_empty_str(q, "explanation", ctx)

        if qtype not in VALID_QUESTION_TYPES:
            self.err(ctx, f"invalid question type '{qtype}'")
            return

        if qtype == "multipleChoice":
            options = q.get("options")
            ci = q.get("correctIndex")
            if not isinstance(options, list) or len(options) < 2:
                self.err(ctx, "multipleChoice requires 'options' with at least 2 items")
            else:
                for i, opt in enumerate(options):
                    if not isinstance(opt, str) or not opt.strip():
                        self.err(ctx, f"options[{i}] must be a non-empty string")
                if not isinstance(ci, int) or isinstance(ci, bool) or not (0 <= ci < len(options)):
                    self.err(ctx, f"invalid correctIndex '{ci}' for {len(options)} options")

        elif qtype == "wordOrder":
            wb = q.get("wordBank")
            seq = q.get("correctSequence")
            if not isinstance(wb, list) or not wb:
                self.err(ctx, "wordOrder requires non-empty 'wordBank'")
                return
            if not isinstance(seq, list) or not seq:
                self.err(ctx, "wordOrder requires non-empty 'correctSequence'")
                return
            bank_counts: dict[str, int] = {}
            for tok in wb:
                if not isinstance(tok, str) or not tok.strip():
                    self.err(ctx, "wordBank items must be non-empty strings")
                else:
                    bank_counts[tok] = bank_counts.get(tok, 0) + 1
            used_counts: dict[str, int] = {}
            for tok in seq:
                if not isinstance(tok, str) or not tok.strip():
                    self.err(ctx, "correctSequence items must be non-empty strings")
                else:
                    used_counts[tok] = used_counts.get(tok, 0) + 1
                    if tok not in bank_counts:
                        self.err(ctx, f"correctSequence token '{tok}' missing from wordBank")
                    elif used_counts[tok] > bank_counts[tok]:
                        self.err(ctx, f"correctSequence uses '{tok}' more times than wordBank provides")

        elif qtype == "matchPairs":
            pairs = q.get("pairs")
            if not isinstance(pairs, list) or len(pairs) < 2:
                self.err(ctx, "matchPairs requires at least 2 pairs")
                return
            lefts: set[str] = set()
            rights: set[str] = set()
            for i, p in enumerate(pairs):
                pctx = f"{ctx}.pairs[{i}]"
                if not isinstance(p, dict):
                    self.err(pctx, "pair must be an object")
                    continue
                left = self.non_empty_str(p, "left", pctx)
                right = self.non_empty_str(p, "right", pctx)
                if left in lefts:
                    self.err(pctx, f"duplicate left value '{left}'")
                if right in rights:
                    self.err(pctx, f"duplicate right value '{right}'")
                lefts.add(left)
                rights.add(right)

        elif qtype == "clozeFill":
            sentence = self.non_empty_str(q, "sentence", ctx)
            blanks = q.get("blanks")
            options = q.get("options")
            if not isinstance(blanks, list) or not blanks:
                self.err(ctx, "clozeFill requires non-empty 'blanks'")
                return
            if not isinstance(options, list) or not options:
                self.err(ctx, "clozeFill requires non-empty 'options'")
                return
            opt_set = set(options)
            for b in blanks:
                if not isinstance(b, str) or not b.strip():
                    self.err(ctx, "blank must be a non-empty string")
                    continue
                if sentence and b not in sentence:
                    self.err(ctx, f"blank '{b}' does not appear verbatim in sentence")
                if b not in opt_set:
                    self.err(ctx, f"blank '{b}' is not present in 'options'")

    def validate_prescribed_texts(self) -> int:
        all_texts: list[dict[str, Any]] = []
        for fn in ("prescribed_texts_part1.json", "prescribed_texts_part2.json"):
            data = self.load_json(fn)
            if not isinstance(data, list):
                self.err(fn, "expected top-level JSON array")
                continue
            for idx, item in enumerate(data):
                ctx = f"{fn}[{idx}]"
                if not isinstance(item, dict):
                    self.err(ctx, "expected object")
                    continue
                all_texts.append(item)
                tid = self.non_empty_str(item, "id", ctx)
                self.check_unique(self.text_ids, tid, "text", ctx)
                ctx = f"{fn}:{tid or idx}"
                if not isinstance(item.get("order"), int):
                    self.err(ctx, "'order' must be an integer")
                for field in ("title", "author", "dynasty", "source", "category", "examFocusTag", "themeSummary", "background", "crossTextTips"):
                    self.non_empty_str(item, field, ctx)
                cat = item.get("category")
                if cat not in VALID_TEXT_CATEGORIES:
                    self.err(ctx, f"invalid category '{cat}' (expected one of {sorted(VALID_TEXT_CATEGORIES)})")

                rps = item.get("rhetoricPoints")
                if not isinstance(rps, list) or not rps:
                    self.err(ctx, "'rhetoricPoints' must be a non-empty array")
                else:
                    for i, rp in enumerate(rps):
                        rctx = f"{ctx}.rhetoricPoints[{i}]"
                        if not isinstance(rp, dict):
                            self.err(rctx, "must be an object")
                            continue
                        self.non_empty_str(rp, "name", rctx)
                        self.non_empty_str(rp, "example", rctx)
                        self.non_empty_str(rp, "effect", rctx)

                traps = item.get("examTraps")
                if not isinstance(traps, list) or not traps or not all(isinstance(t, str) and t.strip() for t in traps):
                    self.err(ctx, "'examTraps' must be a non-empty array of strings")

                paras = item.get("paragraphs")
                if not isinstance(paras, list) or not paras:
                    self.err(ctx, "'paragraphs' must be a non-empty array")
                else:
                    for i, p in enumerate(paras):
                        pctx = f"{ctx}.paragraphs[{i}]"
                        if not isinstance(p, dict):
                            self.err(pctx, "must be an object")
                            continue
                        pid = self.non_empty_str(p, "id", pctx)
                        self.check_unique(self.paragraph_ids, pid, "paragraph", pctx)
                        self.non_empty_str(p, "heading", pctx)
                        self.non_empty_str(p, "original", pctx)
                        self.non_empty_str(p, "translation", pctx)
                        self.validate_glosses(p.get("glosses"), pctx)

                clozes = item.get("clozeQuotes")
                if not isinstance(clozes, list) or not clozes:
                    self.err(ctx, "'clozeQuotes' must be a non-empty array")
                else:
                    for i, c in enumerate(clozes):
                        cctx = f"{ctx}.clozeQuotes[{i}]"
                        if not isinstance(c, dict):
                            self.err(cctx, "must be an object")
                            continue
                        cid = self.non_empty_str(c, "id", cctx)
                        self.check_unique(self.cloze_ids, cid, "clozeQuote", cctx)
                        sentence = self.non_empty_str(c, "sentence", cctx)
                        blanks = c.get("blanks")
                        distractors = c.get("distractors")
                        if not isinstance(blanks, list) or not blanks:
                            self.err(cctx, "'blanks' must be a non-empty array")
                        else:
                            for b in blanks:
                                if not isinstance(b, str) or not b.strip():
                                    self.err(cctx, "blank must be non-empty string")
                                elif sentence and b not in sentence:
                                    self.err(cctx, f"cloze blank '{b}' not found verbatim in sentence '{sentence}'")
                        if not isinstance(distractors, list) or not distractors:
                            self.err(cctx, "'distractors' must be a non-empty array")

                qs = item.get("questions")
                if not isinstance(qs, list) or not qs:
                    self.err(ctx, "'questions' must be a non-empty array")
                else:
                    for i, q in enumerate(qs):
                        self.validate_question(q, f"{ctx}.questions[{i}]")

        if len(all_texts) != 12:
            self.err("prescribed_texts", f"expected 12 prescribed texts total across part1+part2, got {len(all_texts)}")
        orders = sorted(t.get("order") for t in all_texts if isinstance(t.get("order"), int))
        if orders != list(range(1, 13)):
            self.err("prescribed_texts", f"expected orders 1..12, got {orders}")
        return len(all_texts)

    def validate_units(self) -> tuple[int, int]:
        data = self.load_json("units.json")
        if not isinstance(data, list) or not data:
            self.err("units.json", "expected non-empty JSON array")
            return 0, 0
        lesson_count = 0
        for i, u in enumerate(data):
            uctx = f"units.json[{i}]"
            if not isinstance(u, dict):
                self.err(uctx, "must be an object")
                continue
            uid = self.non_empty_str(u, "id", uctx)
            self.check_unique(self.unit_ids, uid, "unit", uctx)
            if not isinstance(u.get("order"), int):
                self.err(uctx, "'order' must be an integer")
            for f in ("title", "subtitle", "colorHex", "icon"):
                self.non_empty_str(u, f, uctx)
            lessons = u.get("lessons")
            if not isinstance(lessons, list) or not lessons:
                self.err(uctx, "'lessons' must be non-empty array")
                continue
            for j, l in enumerate(lessons):
                lesson_count += 1
                lctx = f"{uctx}.lessons[{j}]"
                if not isinstance(l, dict):
                    self.err(lctx, "must be an object")
                    continue
                lid = self.non_empty_str(l, "id", lctx)
                self.check_unique(self.lesson_ids, lid, "lesson", lctx)
                self.non_empty_str(l, "title", lctx)
                self.non_empty_str(l, "icon", lctx)
                if not isinstance(l.get("xpReward"), int) or l["xpReward"] <= 0:
                    self.err(lctx, "'xpReward' must be a positive integer")
                qs = l.get("questions")
                if not isinstance(qs, list) or not qs:
                    self.err(lctx, "'questions' must be non-empty array")
                else:
                    for k, q in enumerate(qs):
                        self.validate_question(q, f"{lctx}.questions[{k}]")
        return len(data), lesson_count

    def validate_lexicon(self) -> int:
        data = self.load_json("lexicon.json")
        if not isinstance(data, list) or not data:
            self.err("lexicon.json", "expected non-empty JSON array")
            return 0
        for i, item in enumerate(data):
            ctx = f"lexicon.json[{i}]"
            if not isinstance(item, dict):
                self.err(ctx, "must be an object")
                continue
            lid = self.non_empty_str(item, "id", ctx)
            self.check_unique(self.lexicon_ids, lid, "lexicon", ctx)
            for f in ("word", "category", "jyutping", "pinyin", "trapTip"):
                self.non_empty_str(item, f, ctx)
            if item.get("category") not in VALID_LEXICON_CATEGORIES:
                self.err(ctx, f"invalid lexicon category '{item.get('category')}'")
            senses = item.get("senses")
            if not isinstance(senses, list) or not senses:
                self.err(ctx, "'senses' must be non-empty array")
            else:
                for j, s in enumerate(senses):
                    sctx = f"{ctx}.senses[{j}]"
                    if not isinstance(s, dict):
                        self.err(sctx, "must be an object")
                        continue
                    for f in ("meaning", "pos", "example", "exampleTranslation"):
                        self.non_empty_str(s, f, sctx)
        return len(data)

    def validate_extra_passages(self) -> int:
        data = self.load_json("extra_passages.json")
        if not isinstance(data, list) or not data:
            self.err("extra_passages.json", "expected non-empty JSON array")
            return 0
        for i, item in enumerate(data):
            ctx = f"extra_passages.json[{i}]"
            if not isinstance(item, dict):
                self.err(ctx, "must be an object")
                continue
            pid = self.non_empty_str(item, "id", ctx)
            self.check_unique(self.passage_ids, pid, "extraPassage", ctx)
            for f in ("title", "source", "difficulty", "summary", "original", "translation"):
                self.non_empty_str(item, f, ctx)
            if item.get("difficulty") not in VALID_DIFFICULTIES:
                self.err(ctx, f"invalid difficulty '{item.get('difficulty')}'")
            self.validate_glosses(item.get("glosses"), ctx)
            qs = item.get("questions")
            if not isinstance(qs, list) or not qs:
                self.err(ctx, "'questions' must be non-empty array")
            else:
                for j, q in enumerate(qs):
                    self.validate_question(q, f"{ctx}.questions[{j}]")
        return len(data)

    def validate_modern_reading(self) -> int:
        data = self.load_json("modern_reading.json")
        if not isinstance(data, list) or not data:
            self.err("modern_reading.json", "expected non-empty JSON array")
            return 0
        for i, item in enumerate(data):
            ctx = f"modern_reading.json[{i}]"
            if not isinstance(item, dict):
                self.err(ctx, "must be an object")
                continue
            gid = self.non_empty_str(item, "id", ctx)
            self.check_unique(self.guide_ids, gid, "modernReading", ctx)
            for f in ("title", "tag", "summary", "formula"):
                self.non_empty_str(item, f, ctx)
            for list_key in ("steps", "pitfalls"):
                lst = item.get(list_key)
                if not isinstance(lst, list) or not lst or not all(isinstance(x, str) and x.strip() for x in lst):
                    self.err(ctx, f"'{list_key}' must be non-empty array of strings")
            exs = item.get("examples")
            if not isinstance(exs, list) or not exs:
                self.err(ctx, "'examples' must be non-empty array")
            else:
                for j, ex in enumerate(exs):
                    ectx = f"{ctx}.examples[{j}]"
                    if not isinstance(ex, dict):
                        self.err(ectx, "must be an object")
                        continue
                    self.non_empty_str(ex, "excerpt", ectx)
                    self.non_empty_str(ex, "analysis", ectx)
            qs = item.get("questions")
            if not isinstance(qs, list) or not qs:
                self.err(ctx, "'questions' must be non-empty array")
            else:
                for j, q in enumerate(qs):
                    self.validate_question(q, f"{ctx}.questions[{j}]")
        return len(data)

    def validate_writing_materials(self) -> tuple[int, int, int]:
        data = self.load_json("writing_materials.json")
        if not isinstance(data, dict):
            self.err("writing_materials.json", "expected top-level JSON object")
            return 0, 0, 0
        fws = data.get("frameworks")
        quotes = data.get("quotes")
        drills = data.get("topicDrills")

        if not isinstance(fws, list) or not fws:
            self.err("writing_materials.json", "'frameworks' must be non-empty array")
            fws = []
        for i, fw in enumerate(fws):
            ctx = f"writing_materials.frameworks[{i}]"
            if not isinstance(fw, dict):
                self.err(ctx, "must be an object")
                continue
            self.check_unique(self.framework_ids, self.non_empty_str(fw, "id", ctx), "framework", ctx)
            for f in ("title", "genre", "summary", "tip"):
                self.non_empty_str(fw, f, ctx)
            st = fw.get("structure")
            if not isinstance(st, list) or not st or not all(isinstance(x, str) and x.strip() for x in st):
                self.err(ctx, "'structure' must be non-empty array of strings")

        if not isinstance(quotes, list) or not quotes:
            self.err("writing_materials.json", "'quotes' must be non-empty array")
            quotes = []
        for i, qt in enumerate(quotes):
            ctx = f"writing_materials.quotes[{i}]"
            if not isinstance(qt, dict):
                self.err(ctx, "must be an object")
                continue
            self.check_unique(self.quote_ids, self.non_empty_str(qt, "id", ctx), "quote", ctx)
            for f in ("quote", "author", "theme", "usage", "sampleSentence"):
                self.non_empty_str(qt, f, ctx)

        if not isinstance(drills, list) or not drills:
            self.err("writing_materials.json", "'topicDrills' must be non-empty array")
            drills = []
        for i, dr in enumerate(drills):
            ctx = f"writing_materials.topicDrills[{i}]"
            if not isinstance(dr, dict):
                self.err(ctx, "must be an object")
                continue
            self.check_unique(self.drill_ids, self.non_empty_str(dr, "id", ctx), "topicDrill", ctx)
            for f in ("topic", "genre", "goodAngle"):
                self.non_empty_str(dr, f, ctx)
            qs = dr.get("questions")
            if not isinstance(qs, list) or not qs:
                self.err(ctx, "'questions' must be non-empty array")
            else:
                for j, q in enumerate(qs):
                    self.validate_question(q, f"{ctx}.questions[{j}]")

        return len(fws), len(quotes), len(drills)

    def run(self) -> int:
        texts_n = self.validate_prescribed_texts()
        units_n, lessons_n = self.validate_units()
        lex_n = self.validate_lexicon()
        ep_n = self.validate_extra_passages()
        mr_n = self.validate_modern_reading()
        fw_n, qt_n, dr_n = self.validate_writing_materials()

        print(
            f"Summary: {texts_n} prescribed texts, {units_n} units / {lessons_n} lessons, "
            f"{lex_n} lexicon entries, {ep_n} extra passages, {mr_n} modern guides, "
            f"{fw_n} writing frameworks / {qt_n} quotes / {dr_n} topic drills, "
            f"{len(self.question_ids)} unique questions, {len(self.cloze_ids)} cloze quotes."
        )

        if self.errors:
            print(f"\nFAILED with {len(self.errors)} validation error(s):", file=sys.stderr)
            for e in self.errors:
                print(f"  - {e}", file=sys.stderr)
            return 1
        print("All 7 JSON data files passed validation.")
        return 0


if __name__ == "__main__":
    sys.exit(Validator().run())
