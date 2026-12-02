CT2 Studio v0.2.3 is a downloadable local application with user-owned model connections.

This update adds screenshots to chat:

- Attach with **Image** or paste into the message box with **Ctrl+V** (**Cmd+V** on macOS). Each message accepts up to 3 PNG, JPEG, or WebP images, limited to 5 MiB each and 10 MiB combined.
- Image requests are formatted for OpenAI, Gemini, Anthropic, OpenAI-compatible APIs, and Ollama. The selected model and endpoint must support images; a text connection test does not verify that capability. Requests follow your selected provider's API billing and data handling.
- Raw images stay in memory for the current request and are not written to CT2 Studio's disk logs or reports. Filenames, attachment metadata, and the assistant's written interpretation may be saved in history. Follow-up messages retain the written interpretation; attach the image again for another inspection.
- Twist screenshots can be discussed as user-supplied feedback. Blurred coordinates need confirmation, and full-construct positions need a confirmed insert offset before guiding edits. An image upload alone does not edit DNA, call the Twist assessment API, or establish vendor approval.

The model-loading and setup fixes from v0.2.2 remain included:

- The ordinary CT2 loading path now prepares the genuine Windows system C++ runtime before importing PyTorch. This fixes the Anaconda runtime conflict reproduced as `WinError 1114` / `c10.dll` on a Windows installation; no separate workaround launcher or system-DLL replacement is needed.
- Missing inference packages and Windows DLL initialization failures receive distinct, actionable errors.
- `check_setup.py --root MODEL_FOLDER` verifies dependencies, the ModernBERT import, and model/supporting-file hashes. Add `--load-model` to test an actual model load.
- Gemini suggests the editable model ID `gemini-3.5-flash-lite`, verified with a live account during preparation. Provider availability and account access still require **Test & connect**.
- Provider failures include bounded, redacted JSON error details when supplied. API keys remain in memory; raw error bodies, headers, and HTML are not displayed. Provider outages and timeouts can still occur.
- Windows instructions use the app virtual environment, the pinned CPU PyTorch wheel, and direct checkpoint download into its final folder to avoid an extra 1.60 GB copy.

**Download:** [ct2-studio-v0.2.3.zip](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.3/ct2-studio-v0.2.3.zip).

**Upgrading:** stop Studio, extract the new application files over the existing `ct2-studio` folder, keep `.venv` and your model folder, run `check_setup.py` with your existing model root, then restart normally. Existing checkpoint and dependency installations can be reused. Reconnect your API provider after restart. See README.md for exact commands.

**Checkpoint required:** the application ZIP excludes model weights. Download `update_000273192.ckpt`, a separate 1,596,499,650-byte file (about 1.60 GB), from [CT2 model 273192](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192). Its approved SHA-256 is `2181e8b94eb9f969d38377855244375684415b516ce936bc1f34adf859b7673a`. The existing approved checkpoint 222395 remains supported; both use the bundled `ct2_assets_222395` helpers.

API-connected chat works independently of CT2 weights. CT2 generation requires a verified checkpoint and working inference dependencies. The release workflow requires software checks on Windows, Linux, and macOS, plus real CPU inference on Linux and Windows with independent translation checks before publishing the ZIP. Provider tests use simulated responses; they do not establish live image support for every model. These checks do not establish biological performance, compatibility with every machine/provider, or Twist acceptance.

Python 3.10+ is needed for API chat; the pinned inference environment targets Python 3.10-3.12. Python 3.11 is used in the Windows setup instructions.
