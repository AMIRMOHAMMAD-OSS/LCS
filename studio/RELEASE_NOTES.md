CodonTransformer Robot v0.2.4 improves diagnosis when a repair loses its connection to the selected AI provider. Local CT2 generation may have succeeded before that provider request fails; the previous generic message could incorrectly suggest a local CT2 server problem. Errors now identify the provider, and the assistant receives the last operation and actual CT2 load state. CT2 runs inside the local application process.

The application is now named **CodonTransformer Robot**. CT2 remains the inference model, and existing `ct2-studio` download names, installation folders, launch commands, and environment settings remain compatible.

The app uses the original logo from the CodonTransformer paper's project website, bundled with source and license attribution.

- **Send again** on user messages and **Retry response** on assistant replies resend the original user text and screenshots. Each action appends a new request using the current provider/model/settings, expression host, and design; it does not roll back history. Your unsent draft and attachments stay intact. Resending may use API credits or run another CT2 operation.
- Original screenshots are reused from browser memory. If an image is unavailable, the app asks you to reattach it and sends no request, instead of silently resending only the text.

- Recognized connection drops receive at most one automatic retry per provider request. HTTP errors, including authentication and quota errors, TLS certificate failures, permanent DNS failures, timeouts, and unknown failures are not automatically retried. Retries may use additional API credits.
- Provider errors remain bounded and redacted. A connection error does not by itself establish the cause or confirm a provider outage. The last validated DNA remains available if a repair fails.
- Repair is explicitly described as local heuristics on the coding insert. Screenshot coordinates are not automatically mapped or applied. A Twist-specific repair discussion needs exact warning text and a confirmed construct-to-insert mapping; local checks do not establish vendor acceptance.

Existing features remain included:

- **Image** attachments and **Ctrl+V** / **Cmd+V** paste: up to 3 PNG, JPEG, or WebP images per message, 5 MiB each and 10 MiB combined. OpenAI, Gemini, Anthropic, OpenAI-compatible APIs, and Ollama have image request formats; the selected model and endpoint must support images. Requests follow that provider's billing and data handling.
- The server handles raw images only within each request. The browser retains up to 40 MiB of sent image data in memory for resending, removing the oldest as needed. Starting a new conversation, disconnecting, reloading or leaving the page, or changing sessions clears that cache. Raw images are not saved to disk logs, reports, or persistent browser storage. Filenames, attachment metadata, and written interpretations may remain in history. After an image is removed from the cache, attach it again for another inspection. Uploading an image alone does not edit DNA or call the Twist assessment API.
- The Windows/Anaconda PyTorch runtime fix is included in normal startup, with distinct dependency/DLL errors. No separate workaround launcher or system-DLL replacement is needed. `check_setup.py --root MODEL_FOLDER` verifies dependencies, ModernBERT, and approved model-file hashes; add `--load-model` for an actual load.
- Gemini suggests the editable `gemini-3.5-flash-lite` model ID. Use **Model & setup > Test & connect** for your own account. Windows setup uses the app's virtual environment and pinned CPU PyTorch; downloading the checkpoint directly to its final folder avoids an extra 1.60 GB copy.

**Download:** [ct2-studio-v0.2.4.zip](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.4/ct2-studio-v0.2.4.zip).

**Upgrading:** stop CodonTransformer Robot, replace its application files, retain `.venv`, the model folder, and reports, then run `check_setup.py` with the existing model root and restart. Reconnect your API provider. Existing dependencies and checkpoints can be reused; see README.md for exact commands.

**Checkpoint required:** API chat works independently of CT2 weights. DNA generation needs the separately downloaded [checkpoint 273192](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192), a 1,596,499,650-byte file with SHA-256 `2181e8b94eb9f969d38377855244375684415b516ce936bc1f34adf859b7673a`. Approved checkpoint 222395 also remains supported. Both use the bundled `ct2_assets_222395` helpers.

**Validation:** the release workflow requires software checks on Windows, Linux, and macOS, plus real CPU inference on Linux and Windows with independent translation checks before publication. Provider and retry tests use simulated responses and errors; they do not establish live API reliability or image support for every model. These checks do not establish biological performance or Twist acceptance.

Python 3.10+ is needed for API chat; the pinned inference environment targets Python 3.10-3.12. Python 3.11 is used in the Windows setup instructions.
