#!/usr/bin/env python3


import csv
from pathlib import Path
from typing import Iterator, List, Optional, Set, Tuple

# -------------------------
# CONFIG
# -------------------------

COMPLEX_CONFIG = [
    {
        "name": "Complex 1",
        "csv_path": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/NonEuk_Complex1_SubunitTable Final - NonEuk_Complex1_SubunitTable.csv",
        "folder": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/Complex 1",
    },
    {
        "name": "Complex 2",
        "csv_path": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/NonEuk_Complex2_SubunitTable Final - NonEuk_Complex2_SubunitTable.csv",
        "folder": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/Complex 2",
    },
    {
        "name": "Complex 3",
        "csv_path": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/NonEuk_Complex3_SubunitTable Final - NonEuk_Complex3_SubunitTable.csv",
        "folder": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/Complex 3",
    },
    {
        "name": "Complex 4",
        "csv_path": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/NonEuk_Complex4_SubunitTable Final - NonEuk_Complex4_SubunitTable.csv",
        "folder": "/home/vchugh1/Non-Eukaryotes/HMMERsearches/Complex 4",
    },
]

FASTA_SUFFIX = "hmmerFullSequences.fasta"          # {Subunit}hmmerFullSequences.fasta
OUTPUT_SUFFIX = "SelectedSequences.fasta"          # {Subunit}SelectedSequences.fasta
WRAP_WIDTH = 60                                   # wrap output sequences to 60 chars/line


# -------------------------
# FASTA parsing (streaming)
# -------------------------

def iter_fasta_records(path: Path) -> Iterator[Tuple[str, str]]:
    """
    Stream FASTA records.
    Yields (header_without_gt, sequence_string).
    """
    header: Optional[str] = None
    seq_chunks: List[str] = []

    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line:
                continue

            if line.startswith(">"):
                if header is not None:
                    yield header, "".join(seq_chunks)
                header = line[1:].strip()
                seq_chunks = []
            else:
                seq_chunks.append(line.strip())

        if header is not None:
            yield header, "".join(seq_chunks)


def fasta_id_from_header(header: str) -> str:
    """
    ID = first whitespace-delimited token in FASTA header.
    """
    return header.split()[0]


def id_from_csv_cell(cell: str) -> Optional[str]:
    """
    One entry per cell. Presence is only indicated if the cell begins with '>'.
    Extract ID as first whitespace token after '>'.
    """
    if not cell:
        return None
    cell = cell.strip()
    if not cell.startswith(">"):
        return None
    after = cell[1:].strip()
    if not after:
        return None
    return after.split()[0]


# -------------------------
# CSV parsing
# -------------------------

def read_csv(csv_path: Path) -> Tuple[List[str], List[List[str]]]:
    with csv_path.open("r", encoding="utf-8", errors="replace", newline="") as f:
        reader = csv.reader(f)
        rows = list(reader)

    if not rows:
        raise ValueError(f"CSV appears empty: {csv_path}")

    return rows[0], rows[1:]


# -------------------------
# Core selection
# -------------------------

def select_sequences_for_subunit(
    subunit: str,
    complex_folder: Path,
    csv_rows: List[List[str]],
    col_idx: int,
) -> Tuple[int, int, int, Path]:
    """
    For a given subunit column:
    - Collect desired IDs from the CSV column (cells beginning with '>').
    - Scan the corresponding FASTA and write matching sequences to output.
    Returns: (num_requested, num_written, num_missing, output_path)
    """
    fasta_path = complex_folder / f"{subunit}{FASTA_SUFFIX}"
    out_path = complex_folder / f"{subunit}{OUTPUT_SUFFIX}"

    # Always overwrite output on rerun (per your requirement)
    out_path.write_text("", encoding="utf-8")

    if not fasta_path.exists():
        # Leave the empty output file created above.
        return 0, 0, 0, out_path

    wanted: Set[str] = set()
    for row in csv_rows:
        if col_idx >= len(row):
            continue
        seq_id = id_from_csv_cell(row[col_idx])
        if seq_id:
            wanted.add(seq_id)

    if not wanted:
        return 0, 0, 0, out_path

    found: Set[str] = set()
    written = 0

    with out_path.open("w", encoding="utf-8") as out:
        for header, seq in iter_fasta_records(fasta_path):
            rec_id = fasta_id_from_header(header)
            if rec_id in wanted:
                out.write(f">{header}\n")
                for i in range(0, len(seq), WRAP_WIDTH):
                    out.write(seq[i:i + WRAP_WIDTH] + "\n")
                written += 1
                found.add(rec_id)

    missing = len(wanted - found)
    return len(wanted), written, missing, out_path


def main() -> None:
    for cfg in COMPLEX_CONFIG:
        complex_name = cfg["name"]
        csv_path = Path(cfg["csv_path"])
        folder = Path(cfg["folder"])

        print(f"\n=== {complex_name} ===")
        print(f"CSV:    {csv_path}")
        print(f"Folder: {folder}")

        if not csv_path.exists():
            print(f"[ERROR] CSV not found: {csv_path}")
            continue
        if not folder.exists():
            print(f"[ERROR] Folder not found: {folder}")
            continue

        header, rows = read_csv(csv_path)
        if len(header) < 3:
            print(f"[ERROR] Expected subunits starting at 3rd column, but header has <3 cols.")
            continue

        subunits = [h.strip() for h in header[2:] if h.strip()]
        print(f"Subunits detected: {len(subunits)}")

        for offset, subunit in enumerate(subunits):
            col_idx = 2 + offset
            req, wrote, miss, out_path = select_sequences_for_subunit(
                subunit=subunit,
                complex_folder=folder,
                csv_rows=rows,
                col_idx=col_idx,
            )

            if req == 0 and wrote == 0 and miss == 0:
                # Could be no hits OR missing FASTA; disambiguate:
                fasta_path = folder / f"{subunit}{FASTA_SUFFIX}"
                if fasta_path.exists():
                    print(f"  {subunit}: no '>' hits in CSV -> created empty {out_path.name}")
                else:
                    print(f"  {subunit}: FASTA missing ({fasta_path.name}) -> created empty {out_path.name}")
            else:
                print(f"  {subunit}: requested={req}, written={wrote}, missing={miss} -> {out_path.name}")

        print(f"=== done {complex_name} ===")


if __name__ == "__main__":
    main()
