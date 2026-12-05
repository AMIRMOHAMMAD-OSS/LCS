CodonTransformer Robot v0.2.7 adds a local LM Studio connection and hosted presets for Mistral, DeepSeek, Kimi, and Qwen. In **Model & setup**, choose the service that runs your model. A model downloaded on your laptop uses the Ollama or LM Studio connection. Both local servers accept an empty API key with their default settings. Hosted presets use the selected provider's key.

When you paste a different protein, Robot distinguishes it from the protein in the current design, even if the sequences share a long stretch. When you ask about an external report, Robot explains the scope of its local checks before running a separate local refinement.

For screenshots, select a model that accepts images. **Test & connect** checks a text request. The setup guide explains how to test image input and why a report's coordinates can differ from positions in the current insert. [Model connection guide](https://github.com/AMIRMOHAMMAD-OSS/LCS/blob/studio-v0.2.7/studio/README.md#connect-your-model)

To upgrade, press Ctrl+C in the terminal running Robot and wait for the prompt. The Windows instructions check that the port is free, verify the ZIP, and reuse your installed environment and model. [Windows upgrade commands](https://github.com/AMIRMOHAMMAD-OSS/LCS/blob/studio-v0.2.7/studio/README.md#upgrade-an-existing-installation)

[Download CodonTransformer Robot v0.2.7](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.7/ct2-studio-v0.2.7.zip)
