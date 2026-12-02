CT2 Studio v0.2.0 is a downloadable local application with user-owned model connections.

- OpenAI, Google Gemini, Anthropic Claude, OpenAI-compatible APIs and Ollama adapters.
- Provider selection, connection testing, configurable structured responses and output limits.
- API keys held only in server memory for each browser session, with explicit disconnect.
- Portable Windows/macOS/Linux launchers and CPU/MPS/CUDA device selection.
- Frozen CT2 inference helper code, tokenizer, species map and verified checksums included.
- Protein-preserving generation/refinement workflow and downloadable sequence reports.

**Checkpoint required:** `update_000222395.ckpt` is not included or publicly hosted by this release. API-connected chat works immediately. CT2 generation and refinement remain unavailable until the verified checkpoint and inference dependencies are installed. The app does not substitute a simulated generator.

The automated tests use simulated model dependencies. They verify application behavior and API request formats, not live provider access or biological performance. Actual provider keys and CT2 inference must be checked on the user's own installation. Local synthesis checks do not establish Twist acceptance.

Download the ZIP, extract it, and follow README.md. Python 3.10+ is needed for API chat; the pinned inference environment targets Python 3.10–3.12.
