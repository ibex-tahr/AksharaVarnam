"""Automated tests for AksharaVarnam Backend Progress Sync, Telugu Analyzer & 6-Role RBAC."""

from __future__ import annotations

import tempfile
from pathlib import Path

from main import (
    analyze_telugu_text,
    create_content_item,
    load_progress,
    publish_content_item,
    save_progress,
    validate_content_item,
)


def test_telugu_analyzer() -> None:
    res = analyze_telugu_text("నాకు తెలుగు పుస్తకాలు ఇష్టం")
    assert res["word_count"] == 4
    assert res["words"][1]["aksharas"] == ["తె", "లు", "గు"]
    assert any("Dative" in n for n in res["words"][0]["grammar_notes"])
    assert any("Plural" in n for n in res["words"][2]["grammar_notes"])


def test_progress_sync_roundtrip() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        db = Path(tmp) / "test.db"
        payload = {"xp": 120, "resume": {"tabIndex": 2, "crosswordPuzzleIdx": 1}}
        save_progress("student_1", payload, db_path=db)
        loaded = load_progress("student_1", db_path=db)
        assert loaded is not None
        assert loaded["payload"]["xp"] == 120
        assert loaded["payload"]["resume"]["crosswordPuzzleIdx"] == 1


def test_rbac_create_validate_publish_enforced() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        db = Path(tmp) / "rbac.db"

        # Student cannot create content
        try:
            create_content_item(
                role="student",
                item_id="c1",
                content_type="picture_word",
                grade=1,
                node_id="LG-01",
                telugu_word="మల్లె",
                translit="malle",
                meaning_en="Jasmine",
                emoji="🌸",
                created_by="Student",
                db_path=db,
            )
            raise AssertionError("Student should not be able to create content")
        except PermissionError:
            pass

        # Creator creates draft -> pending_validation
        created = create_content_item(
            role="creator",
            item_id="c1",
            content_type="picture_word",
            grade=1,
            node_id="LG-01",
            telugu_word="మల్లె",
            translit="malle",
            meaning_en="Jasmine",
            emoji="🌸",
            created_by="Creator Ravi",
            db_path=db,
        )
        assert created["status"] == "pending_validation"
        assert created["aksharas"] == ["మ", "ల్లె"]

        # Publisher cannot publish before Validator approves
        try:
            publish_content_item("publisher", "c1", True, "Pub", db_path=db)
            raise AssertionError("Publisher must not publish unvalidated content")
        except ValueError:
            pass

        # Validator approves -> validated
        validated = validate_content_item("validator", "c1", True, "Val Sita", "Looks clean!", db_path=db)
        assert validated["status"] == "validated"

        # Publisher publishes -> published
        published = publish_content_item("publisher", "c1", True, "Pub Kiran", db_path=db)
        assert published["status"] == "published"


if __name__ == "__main__":
    test_telugu_analyzer()
    test_progress_sync_roundtrip()
    test_rbac_create_validate_publish_enforced()
    print("ALL BACKEND RBAC & SYNC TESTS PASSED!")
