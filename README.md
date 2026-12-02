# LCS

## CT2 Studio

A local conversation workspace for protein-to-DNA design. Connect your own OpenAI, Gemini, Anthropic, OpenAI-compatible API, or Ollama model.

**[Download CT2 Studio v0.2.2](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.2/ct2-studio-v0.2.2.zip)** | **[Setup instructions](studio/README.md)** | **[Source](studio/)**

Version 0.2.2 includes the Windows/Anaconda PyTorch runtime fix in the normal application, a local setup check, and clearer provider/model-loading errors. Gemini suggests `gemini-3.5-flash-lite`; use **Model & setup > Test & connect** to verify access with your own API key. Model IDs remain editable, and provider service availability is outside the app's control.

For a first installation, follow the [Windows CPU setup or macOS/Linux instructions](studio/README.md#enable-ct2-generation). Python 3.11 is recommended. The app opens locally at `http://127.0.0.1:11436`. API chat can run without CT2 weights; DNA generation needs the checkpoint and inference dependencies.

**Already installed?** Stop Studio, replace its application files with the new ZIP, retain `.venv` and the model folder, and follow [Upgrade an existing installation](studio/README.md#upgrade-an-existing-installation). There is no need to download the checkpoint again.

**This is a software preview.** The app, chat-provider connections, CT2 inference code, tokenizer, and species map are included in the small software ZIP. Download checkpoint 273192 separately from **[CT2 model 273192](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192)** (about **1.60 GB**). The approved hash and commands to download directly into the model folder are in the setup instructions. Approved checkpoint 222395 remains supported; both use the unchanged bundled `ct2_assets_222395` helper files.

The app ZIP release requires cross-platform software checks and real Linux/Windows CPU inference with independent protein-translation checks. CT2 generates candidates and Python verifies protein preservation. Synthesis concerns are local checks, not Twist acceptance. See the [complete instructions and interpretation limits](studio/README.md).

The repository's existing CT2, NeurALPS, and other research files remain in their original folders.
