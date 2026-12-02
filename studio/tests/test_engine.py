"""Offline engine tests with explicitly injected adapters; no live CT2/Qwen."""
import contextlib
import hashlib
import io
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

import ct2_core as core
from engine import DEFAULT_HOST, Engine, decode_synonymous_argmax, validate_protein


class FakeAdapter:
    def __init__(self, root):
        self.calls = 0
        self.last_call = {}
        self.provenance = {"TEST_ONLY": True, "frozen": True, "weights_loaded": False}

    def use_host(self, name, index):
        self.provenance.update(host=name, host_id=index)

    def propose(self, dna, positions, temperature, n_candidates, seed):
        self.calls += 1
        return [{"dna": dna, "masked_mean_logp": -1.0}]


class FakePlanner:
    def __init__(self, run_dir, model, progress):
        self.events = []

    def plan(self, state):
        self.events.append({"TEST_ONLY": True, "state": state})
        return {"action": "repair", "focus": "repeats", "temperature": 1.2, "n_candidates": 8,
                "reason": "SIMULATED test decision"}

    def choose(self, state, candidates):
        raise AssertionError("No candidate in this test should be eligible.")


class OfflineEngine(Engine):
    def _infer_generation(self, adapter, protein):
        adapter.calls += 1
        rows = []
        for residue in protein + "*":
            choices = [codon for codon, aa in core.CODE.items() if aa == residue]
            rows.append({codon: float(codon in ("GCT", "TAA", "AAA")) for codon in choices})
        result = decode_synonymous_argmax(protein, rows)
        result["forward_seconds"] = 0.0
        return result


class EngineTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        assets = self.root / "ct2_assets_222395"
        (assets / "source").mkdir(parents=True)
        self.mapping_file = assets / "source/species_to_id.json"
        self.mapping_file.write_text(json.dumps({DEFAULT_HOST["name"]: 7917,
                                               "Saccharomyces cerevisiae": 42,
                                               "Saccharomyces paradoxus": 43}))
        digest = hashlib.sha256(self.mapping_file.read_bytes()).hexdigest()
        (assets / "SHA256SUMS").write_text(digest + "  source/species_to_id.json\n")
        self.engine = OfflineEngine(self.root, self.root / "outputs", adapter_factory=FakeAdapter,
                                    planner_factory=FakePlanner)

    def tearDown(self):
        self.temporary.cleanup()

    def test_protein_input_is_exact_and_bounded(self):
        self.assertEqual(validate_protein(">one\nmv\nkl*\n"), "MVKL")
        for value in ("VKL", "MXX", "MK*L", "M" * 510, ">one\nMK\n>two\nMV"):
            with self.assertRaises(ValueError):
                validate_protein(value)

    def test_synonym_restricted_decoding_and_stop(self):
        rows = [{"ATG": 1.0}, {"AAA": 1.0, "AAG": 2.0}, {"TAA": 4.0, "TGA": 2.0, "TAG": 1.0}]
        result = decode_synonymous_argmax("MK", rows)
        self.assertEqual(result["dna"], "ATGAAGTAA")
        self.assertEqual(core.translate(result["dna"]), "MK*")
        rows[1]["GCT"] = 100.0
        with self.assertRaises(ValueError):
            decode_synonymous_argmax("MK", rows)

    def test_unverified_host_map_and_ambiguous_host_are_rejected(self):
        self.assertEqual(self.engine.resolve_host("E. coli"), DEFAULT_HOST)
        with self.assertRaises(ValueError):
            self.engine.resolve_host("Saccharomyces")
        with self.assertRaises(ValueError):
            self.engine.resolve_host({"name": DEFAULT_HOST["name"], "id": 42})
        self.mapping_file.write_text("{}")
        new_engine = Engine(self.root, self.root / "other_outputs")
        with self.assertRaises(ValueError):
            new_engine.hosts("")

    def test_k12_aliases_resolve_only_to_the_verified_k12_host(self):
        for alias in ("E. coli K-12 MG1655", "E coli K12 MG1655", "Escherichia coli K-12 MG1655",
                      "E. coli str. K-12 substr. MG1655", "Escherichia coli strain K12 substrain MG1655",
                      "ESCHERICHIA COLI STR. K-12 SUBSTR. MG1655"):
            with self.subTest(alias=alias):
                self.assertEqual(self.engine.resolve_host(alias), DEFAULT_HOST)
                self.assertEqual(self.engine.hosts(alias)[0], DEFAULT_HOST)
        for other_strain in ("E. coli BL21", "Escherichia coli O157:H7"):
            with self.assertRaises(ValueError):
                self.engine.resolve_host(other_strain)

    def test_generation_reports_real_operation_boundaries_and_model_reuse(self):
        events = []
        design = self.engine.generate("M" + "A" * 20, DEFAULT_HOST, events.append)
        adapter = self.engine._adapter
        second = self.engine.generate("MK", "Saccharomyces cerevisiae", events.append)
        self.assertIs(self.engine._adapter, adapter)
        self.assertEqual(adapter.calls, 2)
        self.assertEqual(second["host"]["name"], "Saccharomyces cerevisiae")
        self.assertEqual(design["provenance"]["ct2"]["host"], DEFAULT_HOST["name"])
        self.assertTrue(design["protein_preserved"])
        self.assertEqual(core.translate(design["dna"]), design["protein"] + "*")
        directory = self.engine.output_root / design["report_id"]
        self.assertIn("Twist assessment has not been performed", (directory / "report.html").read_text())
        with zipfile.ZipFile(directory / "bundle.zip") as archive:
            self.assertIn("report.html", archive.namelist())
            self.assertIn("protein.fasta", archive.namelist())
        self.assertEqual(json.loads((directory / "report.json").read_text())["twist"]["live_calls"], 0)

    def test_refinement_preserves_host_and_input_on_stall(self):
        design = self.engine.generate("M" + "A" * 35, "Saccharomyces cerevisiae")
        with contextlib.redirect_stdout(io.StringIO()):
            refined = self.engine.refine(design, feedback_text="Twist says repeat at 10-50; unverified construct coordinates.")
        self.assertEqual(refined["dna"], design["dna"])
        self.assertEqual(refined["status"], "stalled")
        self.assertEqual(refined["changes_count"], 0)
        self.assertEqual(refined["provenance"]["ct2_forward_calls"], 3)
        directory = self.engine.output_root / refined["report_id"]
        report = json.loads((directory / "report.json").read_text())
        self.assertEqual(report["llm_events"][0]["state"]["host"], "Saccharomyces cerevisiae")
        self.assertIn("repeat at 10-50", report["llm_events"][0]["state"]["manual_twist_context"]["text_excerpt"])
        html = (directory / "report.html").read_text()
        self.assertIn("Saccharomyces cerevisiae", html)
        self.assertIn("unverified context", html)


if __name__ == "__main__":
    unittest.main()
