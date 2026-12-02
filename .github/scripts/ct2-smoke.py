#!/usr/bin/env python3
"""Run one real CPU inference with the public CT2 checkpoint, without an LLM.

Run from a repository checkout after installing requirements-ct2.txt and the
approved weights: python .github/scripts/ct2-smoke.py --root /path/to/model-root
The script does not download anything, use API keys, or provide simulated model
dependencies. Reports go into a new temporary directory and are removed after
the check. The installed model directory is never a cleanup target.
"""
from __future__ import annotations

import argparse
import hashlib
from itertools import product
import json
import math
import os
from pathlib import Path
import sys
import tempfile
import time


EXPECTED_UPDATE = 273192
EXPECTED_SHA256 = "2181e8b94eb9f969d38377855244375684415b516ce936bc1f34adf859b7673a"
PROTEIN = "M" + "A" * 35
# Standard genetic code, with codons enumerated in T/C/A/G order. This table is
# independent of the application's decoder and translator.
STANDARD_CODE = dict(zip(
    ("".join(codon) for codon in product("TCAG", repeat=3)),
    "FFLLSSSSYY**CC*WLLLLPPPPHHQQRRRRIIIMTTTTNNKKSSRRVVVVAAAADDEEGGGG",
))


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def file_sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(8 * 1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def independently_translate(dna):
    require(isinstance(dna, str) and bool(dna), "The model returned no DNA sequence.")
    require(set(dna) <= set("ACGT") and len(dna) % 3 == 0,
            "The model returned invalid DNA or an incomplete codon.")
    return "".join(STANDARD_CODE[dna[start:start + 3]] for start in range(0, len(dna), 3))


def check_provenance(value, checkpoint, label):
    require(isinstance(value, dict), label + " has no real-model provenance.")
    require(value.get("completed_updates") == EXPECTED_UPDATE,
            label + " did not use checkpoint update 273192.")
    require(value.get("checkpoint_sha256") == EXPECTED_SHA256,
            label + " did not record the approved checkpoint SHA-256.")
    require(isinstance(value.get("checkpoint"), str)
            and Path(value["checkpoint"]).resolve() == checkpoint,
            label + " did not use the installed checkpoint path.")
    require(value.get("device") == "cpu" and value.get("frozen") is True,
            label + " did not use the frozen model on CPU.")
    require(isinstance(value.get("asset_sha256"), dict) and bool(value["asset_sha256"]),
            label + " has no verified supporting-asset hashes.")


def smoke(model_root):
    started = time.monotonic()
    model_root = model_root.expanduser().resolve()
    require(model_root.is_dir(), "The model root does not exist. Install the approved checkpoint first.")
    repository = Path(__file__).resolve().parents[2]
    studio = repository / "studio"
    require((studio / "engine.py").is_file() and (studio / "checkpoint_registry.py").is_file(),
            "The repository's studio/ source directory is missing.")
    sys.path.insert(0, str(studio))
    # Make the no-download and CPU-only scope explicit before importing PyTorch.
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1",
                      HF_HUB_DISABLE_TELEMETRY="1", CUDA_VISIBLE_DEVICES="",
                      TOKENIZERS_PARALLELISM="false")
    import checkpoint_registry
    import ct2_core
    import engine as engine_module

    for module in (checkpoint_registry, ct2_core, engine_module):
        require(Path(module.__file__).resolve() == (studio / (module.__name__ + ".py")).resolve(),
                "A CT2 module was imported from outside this repository's studio/ directory.")
    checkpoint, spec = checkpoint_registry.select_checkpoint(model_root)
    checkpoint = checkpoint.resolve()
    require(spec.get("update") == EXPECTED_UPDATE and spec.get("sha256") == EXPECTED_SHA256,
            "Install checkpoint273192: this smoke check does not accept a fallback checkpoint.")
    require(checkpoint.is_file(), "The approved update_000273192.ckpt weights are missing.")
    measured_sha256 = file_sha256(checkpoint)
    require(measured_sha256 == EXPECTED_SHA256, "The installed checkpoint SHA-256 is incorrect.")

    with tempfile.TemporaryDirectory(prefix="ct2-real-smoke-") as temporary:
        output = Path(temporary).resolve()
        require(output != model_root and output not in model_root.parents,
                "The smoke output directory must not contain the installed weights.")
        engine = engine_module.Engine(model_root, output, device="cpu")
        host = engine.resolve_host(dict(engine_module.DEFAULT_HOST))
        loaded_at = time.monotonic()
        adapter = engine._get_adapter(host, None)
        load_seconds = time.monotonic() - loaded_at
        require(type(adapter) is ct2_core.CT2Adapter,
                "The application did not construct its real CT2 checkpoint adapter.")
        check_provenance(adapter.provenance, checkpoint, "The checkpoint adapter")

        import torch
        from transformers import ModernBertForMaskedLM

        backbone = getattr(adapter.model, "model", None)
        require(isinstance(adapter.model, torch.nn.Module)
                and isinstance(backbone, ModernBertForMaskedLM),
                "The loaded checkpoint does not contain a real ModernBertForMaskedLM backbone.")
        require(not adapter.model.training and all(not parameter.requires_grad for parameter in adapter.model.parameters()),
                "The checkpoint is not frozen in evaluation mode.")
        require(all(parameter.device.type == "cpu" for parameter in adapter.model.parameters()),
                "The model parameters are not entirely on CPU.")
        observed = []

        def observe_forward(_module, _inputs, result):
            logits = getattr(result, "logits", None)
            require(isinstance(logits, torch.Tensor), "The real ModernBERT forward returned no logits.")
            observed.append(tuple(logits.shape))

        hook = backbone.register_forward_hook(observe_forward)
        generated_at = time.monotonic()
        try:
            design = engine.generate(PROTEIN, dict(engine_module.DEFAULT_HOST))
        finally:
            hook.remove()
        generation_seconds = time.monotonic() - generated_at
        require(observed == [(1, 512, 90)],
                "Expected exactly one observed real ModernBERT forward with shape (1, 512, 90).")
        provenance = design.get("provenance")
        require(isinstance(provenance, dict), "The generated design has no inference provenance.")
        check_provenance(provenance.get("ct2"), checkpoint, "The generated design")
        require(provenance.get("ct2_forward_calls") == 1 and adapter.calls == 1,
                "The recorded CT2 forward count does not match the observed model call.")
        require(design.get("protein") == PROTEIN and design.get("protein_preserved") is True,
                "The generated design did not record the exact input protein.")
        dna = design.get("dna")
        require(independently_translate(dna) == PROTEIN + "*",
                "Independent translation does not match the input protein plus a terminal stop.")
        require(len(dna) == 3 * (len(PROTEIN) + 1), "The generated coding DNA has the wrong length.")
        forward_seconds = provenance.get("generation", {}).get("forward_seconds")
        require(type(forward_seconds) in (int, float) and math.isfinite(forward_seconds) and forward_seconds > 0,
                "The generation report has no finite, positive forward timing.")
        evidence = {
            "status": "passed", "checkpoint_update": EXPECTED_UPDATE,
            "checkpoint_sha256": measured_sha256, "device": "cpu",
            "test_input": "synthetic M followed by 35 alanines",
            "protein_length_aa": len(PROTEIN), "dna_length_nt": len(dna),
            "protein_preserved": True, "modernbert_forward_calls": len(observed),
            "logits_shape": list(observed[0]), "load_seconds": round(load_seconds, 3),
            "generation_seconds": round(generation_seconds, 3),
            "forward_seconds": round(forward_seconds, 3),
            "elapsed_seconds": round(time.monotonic() - started, 3),
            "torch_version": adapter.provenance.get("torch_version"),
            "transformers_version": adapter.provenance.get("transformers_version"),
        }
    return evidence


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, required=True, help="Installed CT2 model root containing checkpoints/")
    args = parser.parse_args()
    try:
        evidence = smoke(args.root)
    except Exception as exc:
        print("CT2 real-checkpoint smoke failed: " + str(exc), file=sys.stderr)
        return 1
    print(json.dumps(evidence, sort_keys=True, allow_nan=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
