# LCS

## CodonTransformer Robot

<img src="studio/web/codontransformer-logo.png" alt="CodonTransformer logo" width="88">

A local conversation workspace for protein-to-DNA design. Connect your own OpenAI, Gemini, Anthropic, OpenAI-compatible API, or Ollama model.

CodonTransformer Robot is the application name; CT2 is its DNA inference model. Downloads and installation folders keep the existing `ct2-studio` filenames for compatibility.

**[Download CodonTransformer Robot v0.2.4](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.4/ct2-studio-v0.2.4.zip)** | **[Setup instructions](studio/README.md)** | **[Source](studio/)**

Version 0.2.4 identifies the selected AI provider when a connection fails during chat or repair, and gives the assistant the last operation and actual CT2 load state. Recognized connection drops receive at most one automatic retry; HTTP errors (including authentication and quota errors), certificate failures, permanent DNS failures, timeouts, and unknown failures are not retried. CT2 runs inside the local application process. Screenshots, the Windows/Anaconda PyTorch runtime fix, and the local setup check remain included.

Gemini suggests `gemini-3.5-flash-lite`; use **Model & setup > Test & connect** to verify access with your own API key. Model IDs remain editable, and provider service availability is outside the app's control.

Use **Send again** on a user message or **Retry response** on an assistant reply to resend the original user text and screenshots. This appends a new request using the current model, settings, host, and design; it does not roll back history. Screenshots must still be in the browser's memory cache, otherwise reattach them before sending. Resending may use API credits.

Use **Image** or paste an image into the message box to discuss a Twist screenshot with an image-capable model. Messages accept up to 3 PNG, JPEG, or WebP images, limited to 5 MiB each and 10 MiB combined. Images are sent to your selected provider under its API billing; actual image support depends on the model. The server handles raw images only for the current request. The browser retains recent images in a bounded memory cache for resending; starting a new conversation, disconnecting, reloading or leaving the page, or changing sessions clears it. Raw images are not saved to disk logs or reports, but written interpretations and attachment metadata may remain in history. See [screenshot instructions](studio/README.md#discuss-a-screenshot). Uploading a screenshot does not automatically edit DNA or establish Twist approval.

For a first installation, follow the [Windows CPU setup or macOS/Linux instructions](studio/README.md#enable-ct2-generation). Python 3.11 is recommended. The app opens locally at `http://127.0.0.1:11436`. API chat can run without CT2 weights; DNA generation needs the checkpoint and inference dependencies.

**Already installed?** Stop CodonTransformer Robot, replace its application files with the new ZIP, retain `.venv` and the model folder, and follow [Upgrade an existing installation](studio/README.md#upgrade-an-existing-installation). There is no need to download the checkpoint again.

**This is a software preview.** The app, chat-provider connections, CT2 inference code, tokenizer, and species map are included in the small software ZIP. Download checkpoint 273192 separately from **[CT2 model 273192](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192)** (about **1.60 GB**). The approved hash and commands to download directly into the model folder are in the setup instructions. Approved checkpoint 222395 remains supported; both use the unchanged bundled `ct2_assets_222395` helper files.

The app ZIP release requires cross-platform software checks and real Linux/Windows CPU inference with independent protein-translation checks. CT2 generates candidates and Python verifies protein preservation. Repair uses local heuristics on the coding insert. A screenshot does not automatically map Twist coordinates to that insert; exact warning text and a confirmed construct mapping are needed for targeted discussion. These local checks do not establish Twist acceptance. See the [complete instructions and interpretation limits](studio/README.md).

The repository's existing CT2, NeurALPS, and other research files remain in their original folders.

