"""Telugu Akshara-grid Crossword Generator (పదకేళి / గళ్ళనుడికట్టు).

Generates compact, intersection-verified Telugu crosswords where every grid cell
stores ONE complete Telugu Akshara (grapheme cluster), e.g.:
    "పడవ" -> ["ప", "డ", "వ"]
    "అమ్మ" -> ["అ", "మ్మ"]
    "తెలుగు" -> ["తె", "లు", "గు"]
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List, Optional, Tuple

from telugu_akshara import tokenize_aksharas


@dataclass(frozen=True)
class CrosswordEntry:
    word: str
    clue_en: str
    clue_te: str
    hint: str
    picture_emoji: str = ""
    translit: str = ""


@dataclass
class PlacedWord:
    entry: CrosswordEntry
    aksharas: List[str]
    row: int
    col: int
    direction: str  # "across" | "down"
    number: int = 0


def _can_place(
    grid: Dict[Tuple[int, int], str],
    aksharas: List[str],
    row: int,
    col: int,
    direction: str,
    placed: List[PlacedWord],
) -> Tuple[bool, int]:
    """Check whether placing aksharas at (row, col) is valid and count intersections."""
    dr, dc = (0, 1) if direction == "across" else (1, 0)
    length = len(aksharas)

    # Cell immediately before start and immediately after end must be empty
    if (row - dr, col - dc) in grid:
        return False, 0
    if (row + dr * length, col + dc * length) in grid:
        return False, 0

    intersections = 0
    for idx, ak in enumerate(aksharas):
        r = row + dr * idx
        c = col + dc * idx
        existing = grid.get((r, c))

        if existing is not None:
            if existing != ak:
                return False, 0
            # Must not overlap another word going in the SAME direction
            for pw in placed:
                if pw.direction == direction:
                    pdr, pdc = (0, 1) if pw.direction == "across" else (1, 0)
                    for k in range(len(pw.aksharas)):
                        if (pw.row + pdr * k, pw.col + pdc * k) == (r, c):
                            return False, 0
            intersections += 1
        else:
            # Ensure no illegal perpendicular side-touching without intersecting
            perp_neighbors = (
                [(r - 1, c), (r + 1, c)]
                if direction == "across"
                else [(r, c - 1), (r, c + 1)]
            )
            for nr, nc in perp_neighbors:
                if (nr, nc) in grid:
                    return False, 0

    return True, intersections


def _build_layout_with_anchor(
    tokenized: List[Tuple[CrosswordEntry, List[str]]],
    anchor_index: int,
) -> Tuple[Dict[Tuple[int, int], str], List[PlacedWord], int]:
    """Run multi-pass intersection placement starting from tokenized[anchor_index]."""
    grid: Dict[Tuple[int, int], str] = {}
    placed: List[PlacedWord] = []
    total_intersections = 0

    first_entry, first_aks = tokenized[anchor_index]
    for c, ak in enumerate(first_aks):
        grid[(0, c)] = ak
    placed.append(PlacedWord(first_entry, first_aks, 0, 0, "across"))

    remaining = [pair for i, pair in enumerate(tokenized) if i != anchor_index]
    for _ in range(4):
        next_remaining = []
        progress = False
        for entry, aks in remaining:
            best_candidate: Optional[Tuple[int, int, int, int, str]] = None
            for (gr, gc), cell_ak in list(grid.items()):
                for idx, ak in enumerate(aks):
                    if ak != cell_ak:
                        continue
                    for direction in ("across", "down"):
                        r = gr if direction == "across" else gr - idx
                        c = gc - idx if direction == "across" else gc
                        ok, inter = _can_place(grid, aks, r, c, direction, placed)
                        if ok and inter > 0:
                            all_rows = [p[0] for p in grid] + [
                                r + (0 if direction == "across" else len(aks) - 1)
                            ]
                            all_cols = [p[1] for p in grid] + [
                                c + (len(aks) - 1 if direction == "across" else 0)
                            ]
                            area = (max(all_rows) - min(all_rows) + 1) * (
                                max(all_cols) - min(all_cols) + 1
                            )
                            score = inter * 100 - area
                            if best_candidate is None or score > best_candidate[0]:
                                best_candidate = (score, inter, r, c, direction)

            if best_candidate is not None:
                _, inter, br, bc, bdir = best_candidate
                dr, dc = (0, 1) if bdir == "across" else (1, 0)
                for idx, ak in enumerate(aks):
                    grid[(br + dr * idx, bc + dc * idx)] = ak
                placed.append(PlacedWord(entry, aks, br, bc, bdir))
                total_intersections += inter
                progress = True
            else:
                next_remaining.append((entry, aks))
        remaining = next_remaining
        if not remaining or not progress:
            break

    return grid, placed, total_intersections


def generate_crossword(
    puzzle_id: str,
    title_te: str,
    title_en: str,
    level: int,
    grade_range: str,
    node_id: str,
    entries: List[CrosswordEntry],
) -> dict:
    """Build a compact, deterministic Telugu Akshara crossword puzzle JSON payload."""
    tokenized = [(e, tokenize_aksharas(e.word)) for e in entries]
    tokenized.sort(key=lambda pair: (-len(pair[1]), pair[0].word))

    best_grid: Dict[Tuple[int, int], str] = {}
    best_placed: List[PlacedWord] = []
    best_rank = (-1, -1, 0)

    for anchor_idx in range(len(tokenized)):
        g, p, inter = _build_layout_with_anchor(tokenized, anchor_idx)
        min_r = min(r for r, _ in g)
        max_r = max(r for r, _ in g)
        min_c = min(c for _, c in g)
        max_c = max(c for _, c in g)
        area = (max_r - min_r + 1) * (max_c - min_c + 1)
        rank = (len(p), inter, -area)
        if rank > best_rank:
            best_rank = rank
            best_grid, best_placed = g, p

    grid, placed = best_grid, best_placed

    # Normalize coordinates to 0-based (0..rows-1, 0..cols-1)
    min_r = min(r for r, _ in grid)
    max_r = max(r for r, _ in grid)
    min_c = min(c for _, c in grid)
    max_c = max(c for _, c in grid)

    rows = max_r - min_r + 1
    cols = max_c - min_c + 1

    matrix: List[List[Optional[str]]] = [[None for _ in range(cols)] for _ in range(rows)]
    for (r, c), ak in grid.items():
        matrix[r - min_r][c - min_c] = ak

    for pw in placed:
        pw.row -= min_r
        pw.col -= min_c

    # Assign classic crossword clue numbers (top-to-bottom, left-to-right)
    start_coords = sorted({(pw.row, pw.col) for pw in placed})
    coord_to_num = {coord: idx + 1 for idx, coord in enumerate(start_coords)}
    for pw in placed:
        pw.number = coord_to_num[(pw.row, pw.col)]

    placed.sort(key=lambda pw: (pw.direction, pw.number))

    # Build Akshara tile bank (unique syllables in puzzle) for touch-friendly input
    tile_bank = sorted({ak for pw in placed for ak in pw.aksharas})

    return {
        "id": puzzle_id,
        "title_te": title_te,
        "title_en": title_en,
        "level": level,
        "grade_range": grade_range,
        "node_id": node_id,
        "rows": rows,
        "cols": cols,
        "grid": matrix,
        "tile_bank": tile_bank,
        "clues": [
            {
                "number": pw.number,
                "direction": pw.direction,
                "row": pw.row,
                "col": pw.col,
                "word": pw.entry.word,
                "aksharas": pw.aksharas,
                "translit": pw.entry.translit,
                "clue_en": pw.entry.clue_en,
                "clue_te": pw.entry.clue_te,
                "hint": pw.entry.hint,
                "picture_emoji": pw.entry.picture_emoji,
            }
            for pw in placed
        ],
    }
