# LCS

## CT2 Studio

A local conversation workspace for protein-to-DNA design. Connect your own OpenAI, Gemini, Anthropic, OpenAI-compatible API, or Ollama model.

**[Download CT2 Studio v0.2.1](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.1/ct2-studio-v0.2.1.zip)** · **[Setup instructions](studio/README.md)** · **[Source](studio/)**

Extract the ZIP and open `launch_windows.bat` on Windows, or run `bash launch.sh` on macOS/Linux. Python 3.10+ is required. Add your provider's API key in **Model & setup**; API access and billing are separate from a ChatGPT subscription.

**This is a software preview.** The app, chat-provider connections, CT2 inference code, tokenizer, and species map are included in the small software ZIP. Chat works with your API connection. DNA generation and refinement require a separate approved checkpoint: `update_000273192.ckpt`, or the supported earlier `update_000222395.ckpt`. The app prefers 273192 when installed and clearly reports missing weights without simulating CT2 output.

Download checkpoint 273192 separately from **[CT2 model 273192](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192)** (about **1.60 GB**). The approved hash and installation commands are in the [setup instructions](studio/README.md#enable-ct2-generation). Both supported checkpoints use the unchanged bundled `ct2_assets_222395` helper files. The app ZIP release requires cross-platform software checks and a real CPU inference with an independent protein-translation check.

CT2 generates candidates and Python verifies protein preservation. Synthesis concerns are local checks, not Twist acceptance. See the [complete instructions and interpretation limits](studio/README.md).

The repository's existing CT2, NeurALPS, and other research files remain in their original folders.
