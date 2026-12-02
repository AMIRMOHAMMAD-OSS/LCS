# LCS

## CT2 Studio

A local conversation workspace for protein-to-DNA design. Connect your own OpenAI, Gemini, Anthropic, OpenAI-compatible API, or Ollama model.

**[Download CT2 Studio v0.2.0](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.0/ct2-studio-v0.2.0.zip)** · **[Setup instructions](studio/README.md)** · **[Source](studio/)**

Extract the ZIP and open `launch_windows.bat` on Windows, or run `bash launch.sh` on macOS/Linux. Python 3.10+ is required. Add your provider's API key in **Model & setup**; API access and billing are separate from a ChatGPT subscription.

**This is a software preview.** The app, chat-provider connections, CT2 inference code, tokenizer, and species map are included. The frozen CT2 checkpoint is not yet available in this repository. Chat works with your API connection; DNA generation and refinement require `update_000222395.ckpt`. The application clearly reports missing model files and does not simulate CT2 output.

CT2 generates candidates and Python verifies protein preservation. Synthesis concerns are local checks, not Twist acceptance. See the [complete instructions and interpretation limits](studio/README.md).

The repository's existing CT2, NeurALPS, and other research files remain in their original folders.
