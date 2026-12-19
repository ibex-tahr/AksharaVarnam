"""Automated verification tests for the Telugu Akshara engine & curriculum seed pipeline."""

from __future__ import annotations

import json
from collections import deque
from pathlib import Path

from build_seed_data import (
    OUTPUT_DIR,
    build_assessments,
    build_crosswords,
    build_learning_graph,
    build_picture_words,
    build_varnamala_and_gunintalu,
    main,
)
from telugu_akshara import has_gunintam_or_ottu, tokenize_aksharas


def test_akshara_tokenization() -> None:
    assert tokenize_aksharas("పడవ") == ["ప", "డ", "వ"]
    assert tokenize_aksharas("తెలుగు") == ["తె", "లు", "గు"]
    assert tokenize_aksharas("అమ్మ") == ["అ", "మ్మ"]
    assert tokenize_aksharas("విద్యార్థి") == ["వి", "ద్యా", "ర్థి"]
    assert tokenize_aksharas("లక్ష్మి") == ["ల", "క్ష్మి"]
    assert tokenize_aksharas("దండ") == ["దం", "డ"]
    assert tokenize_aksharas("రాష్ట్రం") == ["రా", "ష్ట్రం"]
    assert tokenize_aksharas("దుఃఖం") == ["దుః", "ఖం"]


def test_learning_graph_dag_integrity() -> None:
    nodes = build_learning_graph()
    assert len(nodes) == 30, f"Expected 30 nodes, got {len(nodes)}"

    node_ids = {n["id"] for n in nodes}
    assert len(node_ids) == 30

    # Verify grades 1..10 are all covered
    grades = {n["grade"] for n in nodes}
    assert grades == set(range(1, 11)), f"Missing grades: {set(range(1, 11)) - grades}"

    # Verify strict DAG via Kahn's topological sort
    in_degree = {n["id"]: 0 for n in nodes}
    adj = {n["id"]: [] for n in nodes}
    for n in nodes:
        for prereq in n["prereqs"]:
            assert prereq in node_ids, f"Unknown prereq {prereq} in {n['id']}"
            adj[prereq].append(n["id"])
            in_degree[n["id"]] += 1

    q = deque([nid for nid, deg in in_degree.items() if deg == 0])
    visited = 0
    while q:
        curr = q.popleft()
        visited += 1
        for nxt in adj[curr]:
            in_degree[nxt] -= 1
            if in_degree[nxt] == 0:
                q.append(nxt)

    assert visited == len(nodes), "Cycle detected in Learning Graph!"


def test_crosswords_valid_akshara_grids() -> None:
    puzzles = build_crosswords()
    levels = {p["level"] for p in puzzles}
    assert levels == {1, 2, 3, 4, 5}, f"Expected levels 1..5, got {levels}"
    beginner_puzzles = [p for p in puzzles if p["level"] == 1]
    assert len(beginner_puzzles) >= 10, f"Expected >= 10 beginner puzzles, got {len(beginner_puzzles)}"

    for p in puzzles:
        grid = p["grid"]
        rows, cols = p["rows"], p["cols"]
        assert len(grid) == rows
        assert all(len(r) == cols for r in grid)
        assert len(p["clues"]) >= 4, f"Too few clues placed in {p['id']}"

        # Verify Level 1 truly has zero gunintalu or ottulu
        if p["level"] == 1:
            assert len(p["clues"]) >= 5, f"Beginner puzzle {p['id']} should place >= 5 words"
            for clue in p["clues"]:
                assert not has_gunintam_or_ottu(clue["word"]), (
                    f"Level 1 word {clue['word']} should not have gunintalu/ottulu"
                )

        # Verify every clue matches the grid cell-by-cell and never leaks the answer word
        for clue in p["clues"]:
            assert clue["word"] not in clue["clue_en"], (
                f"Clue EN leaks answer {clue['word']} in {p['id']}"
            )
            assert clue["word"] not in clue["clue_te"], (
                f"Clue TE leaks answer {clue['word']} in {p['id']}"
            )
            dr, dc = (0, 1) if clue["direction"] == "across" else (1, 0)
            aks = tokenize_aksharas(clue["word"])
            assert aks == clue["aksharas"]
            for i, ak in enumerate(aks):
                cell = grid[clue["row"] + dr * i][clue["col"] + dc * i]
                assert cell == ak, f"Mismatch in {p['id']} for {clue['word']} at index {i}"


def test_varnamala_picture_words_and_assessments() -> None:
    vg = build_varnamala_and_gunintalu()
    assert len(vg["achulu"]) == 15
    assert len(vg["hallulu"]) == 36
    assert all(len(h["gunintam"]) == 15 for h in vg["hallulu"])

    pws = build_picture_words()
    assert {pw["mode"] for pw in pws} == {1, 2, 3, 4}

    tests = build_assessments()
    for t in tests:
        for skill in ("pronunciation", "reading", "listening", "matching"):
            assert len(t[skill]) >= 1


def test_build_outputs_valid_json() -> None:
    main()
    for fname in (
        "learning_graph.json",
        "varnamala_and_gunintalu.json",
        "crosswords.json",
        "picture_words.json",
        "assessments.json",
        "grammar_labs.json",
        "textbook_picture_quiz.json",
    ):
        data = json.loads((OUTPUT_DIR / fname).read_text(encoding="utf-8"))
        assert data


def test_textbook_picture_quiz_assets() -> None:
    tb_path = OUTPUT_DIR / "textbook_picture_quiz.json"
    items = json.loads(tb_path.read_text(encoding="utf-8"))
    assert len(items) == 162, f"Expected 162 Class 1 textbook picture cards, got {len(items)}"
    app_dir = OUTPUT_DIR.parent.parent
    for item in items:
        img_file = app_dir / item["image_asset"]
        assert img_file.exists() and img_file.stat().st_size > 200, (
            f"Missing or empty textbook picture asset: {img_file}"
        )
        traps = item["trap_words"]
        assert len(traps) == 3, f"Expected 3 distractors for {item['word']}"
        assert item["word"] not in traps, f"Answer leaked into trap_words for {item['word']}"


def test_padya_ratnalu_assets() -> None:
    padya_path = OUTPUT_DIR / "padya_ratnalu.json"
    verses = json.loads(padya_path.read_text(encoding="utf-8"))
    assert len(verses) == 8, f"Expected 8 Padya Ratnalu verses, got {len(verses)}"
    manifest = json.loads((OUTPUT_DIR / "audio_manifest.json").read_text(encoding="utf-8"))
    app_dir = OUTPUT_DIR.parent.parent
    for v in verses:
        img_file = app_dir / v["image_asset"]
        assert img_file.exists() and img_file.stat().st_size > 200, f"Missing Padya art: {img_file}"
        assert len(v["lines"]) == 4, f"Expected 4 lines in {v['id']}"
        for line in v["lines"]:
            assert line["text"].strip() in manifest, f"Missing line audio for {line['text']}"
            assert line["duration_ms"] >= 400
            assert len(line["words"]) >= 2
            for w in line["words"]:
                if w["spoken"]:
                    assert w["spoken"] in manifest, f"Missing word audio for {w['spoken']}"


def test_voice_catalog_and_indic_pipeline() -> None:
    from generate_indic_voices import (
        CURATED_PARLER_PROFILES,
        VOICE_CATALOG_PATH,
        collect_phrases_for_scope,
        sync_voice_catalog,
    )

    catalog = sync_voice_catalog()
    assert VOICE_CATALOG_PATH.exists()
    voice_ids = {v["id"] for v in catalog["voices"]}
    assert "classic" in voice_ids
    assert "device_system" in voice_ids
    for p in CURATED_PARLER_PROFILES:
        assert p.id in voice_ids, f"Missing AI4Bharat profile {p.id}"

    core = collect_phrases_for_scope("core")
    expanded = collect_phrases_for_scope("all", include_dictionary=250)
    assert len(core) >= 500
    assert len(expanded) == len(core) + 250

    nb_path = Path(__file__).resolve().parent / "Generate_Indic_Telugu_Voices_Colab.ipynb"
    nb = json.loads(nb_path.read_text(encoding="utf-8"))
    assert nb["nbformat"] == 4
    assert len(nb["cells"]) >= 5

