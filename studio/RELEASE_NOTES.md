CT2 Studio v0.2.1 is a downloadable local application with user-owned model connections.

- OpenAI, Google Gemini, Anthropic Claude, OpenAI-compatible APIs and Ollama adapters.
- Provider selection, connection testing, configurable structured responses and output limits.
- API keys held only in server memory for each browser session, with explicit disconnect.
- Portable Windows/macOS/Linux launchers and CPU/MPS/CUDA device selection.
- Frozen CT2 inference helper code, tokenizer, species map and verified checksums included.
- Support for frozen checkpoint 273192, with legacy 222395 fallback. Both use the unchanged bundled `ct2_assets_222395` helpers.
- Protein-preserving generation/refinement workflow and downloadable sequence reports.

**Checkpoint required:** the small application ZIP excludes model weights. Download `update_000273192.ckpt`, a separate 1,596,499,650-byte file (about 1.60 GB), from [CT2 model 273192](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192). It fits below GitHub's per-release-asset limit of 2 GiB. Keep space for both the download and the installed copy.

Approved 273192 SHA-256: `2181e8b94eb9f969d38377855244375684415b516ce936bc1f34adf859b7673a`.

Install either supported checkpoint with `python model_assets.py install-checkpoint --checkpoint PATH --root ROOT`. The installer verifies its approved hash and uses the corresponding filename. An existing `update_000222395.ckpt` installation remains supported. CT2 Studio prefers 273192 when available.

API-connected chat works independently of CT2 weights. Generation and refinement remain unavailable until a verified checkpoint and inference dependencies are installed. The app does not substitute a simulated generator.

The offline tests use simulated model dependencies and check application behavior and API request formats. The release workflow additionally requires a real CPU inference with checkpoint 273192 and an independent translation check. These checks do not establish biological performance, live API access, or inference compatibility on every device. Use Test & connect for your own provider. Local synthesis checks do not establish Twist acceptance.

Download `ct2-studio-v0.2.1.zip` from application release `studio-v0.2.1`, extract it, and follow README.md. Python 3.10+ is needed for API chat; the pinned inference environment targets Python 3.10-3.12.
