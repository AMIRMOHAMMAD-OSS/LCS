# CT2 Studio

A local chat application for CodonTransformer2. Connect your own language model, discuss a protein, generate host-conditioned coding DNA with CT2, and inspect or refine potential synthesis concerns.

**Version 0.2.1 is a software preview.** Chat works with your own API connection. The matching inference code, tokenizer, and species map are included. DNA generation and refinement require the separately supplied, verified CT2 checkpoint. This download does not contain that checkpoint, and it does not substitute a simulated generator when it is missing.

[Download CT2 Studio ZIP](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.1/ct2-studio-v0.2.1.zip) · [Source code](https://github.com/AMIRMOHAMMAD-OSS/LCS/tree/main/studio)

## Start the application

Install Python 3.10 or newer, download the ZIP, and extract it. Open a terminal in the extracted `ct2-studio` folder.

**Windows — PowerShell:**

```powershell
python app.py --open-browser
```

You can also double-click `launch_windows.bat`. It uses the application's `.venv` when available, then a CT2 virtual environment, then the Windows Python launcher or `python`.

**macOS or Linux:**

```bash
bash launch.sh
```

Or run `python3 app.py --open-browser`. `launch_mac.sh` is an alias for the same launcher. The launcher prefers the application's `.venv`, then the CT2 virtual environment under the configured model folder, then `python3` or `python`.

The app opens at **http://127.0.0.1:11436**. Keep the terminal open while using it; press Ctrl+C to stop. If that port is occupied, use `--port 11437`. The app serves only your own computer.

No additional Python packages are needed for the interface and API chat. Launching the application does not install packages, download weights, or start a local LLM server.

## Connect your model

1. Open **Settings**.
2. Select your provider and enter a model ID available to your account.
3. Enter the provider's API key, or the address of your local model server.
4. Choose **Test connection** to make a small model request, then start chatting. Connection tests and chat requests may use your provider's API credits.

| Provider | What to supply |
| --- | --- |
| OpenAI | An OpenAI API key and a compatible model ID |
| Gemini | A Gemini API key and a compatible model ID |
| Anthropic | An Anthropic API key and a Claude model ID |
| OpenAI-compatible API | The service's API base URL, key if required, and model ID |
| Ollama | Your running Ollama server's base URL and an installed model name |

**A ChatGPT subscription and OpenAI API access have separate billing.** This app uses an API key; signing into ChatGPT does not connect it. Create or manage keys through [OpenAI](https://platform.openai.com/api-keys), [Google AI Studio](https://aistudio.google.com/apikey), or [Anthropic Console](https://console.anthropic.com/).

Models must follow CT2 Studio's structured decisions. Compatibility depends on the selected model and endpoint; selecting a provider does not mean every model from that provider is supported. If an OpenAI-compatible service rejects JSON schema mode, try JSON object mode or text mode in Settings. Responses are validated before any CT2 operation runs.

## Enable CT2 generation

This release supports the frozen checkpoint **`update_000273192.ckpt`** and the earlier **`update_000222395.ckpt`**. CT2 Studio prefers 273192 when installed and otherwise uses 222395. Each checkpoint must match its approved SHA-256; an arbitrary training checkpoint cannot replace it.

The software ZIP is small. The 273192 checkpoint is a separate **1,596,499,650-byte download (about 1.60 GB)** from the [CT2 model release](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192). Download `update_000273192.ckpt` from that release's Assets section. The application release workflow requires this model download and a successful real CPU inference check before it publishes the app ZIP.

The unchanged helper code, tokenizer, species map, and checksums are included under `bundled_assets/ct2_assets_222395/` and are used for both supported checkpoints. The helper folder's name does not select the model version.

| Checkpoint 273192 | Verified identity |
| --- | --- |
| Filename | `update_000273192.ckpt` |
| Size | `1596499650` bytes |
| SHA-256 | `2181e8b94eb9f969d38377855244375684415b516ce936bc1f34adf859b7673a` |

The release workflow loads the actual checkpoint on CPU, observes a ModernBERT forward pass, and independently verifies that a short generated DNA sequence translates to the requested protein. This is a loading and generation smoke check, not a biological-performance benchmark or validation of every device. API-provider tests use simulated responses; use Test & connect for your own account and model.

Install the checkpoint into a model folder:

```bash
python model_assets.py install-checkpoint --checkpoint /path/to/update_000273192.ckpt --root /path/to/ct2-robot
```

The installer accepts either approved checkpoint hash and chooses its corresponding filename. To install the earlier version, pass the path to `update_000222395.ckpt` instead. CT2 Studio uses the bundled supporting files when the model folder has no `ct2_assets_222395` directory. An existing complete installation can use these paths directly:

| Path relative to the model root | Purpose |
| --- | --- |
| `checkpoints/update_000273192.ckpt` | Preferred frozen CT2 checkpoint |
| `checkpoints/update_000222395.ckpt` | Supported earlier checkpoint, used when 273192 is absent |
| `ct2_assets_222395/SHA256SUMS` | Checksums for the supporting files |
| `ct2_assets_222395/candidate_model.py` | Matching inference model code |
| `ct2_assets_222395/candidate_collator.py` | Matching codon/token helpers |
| `ct2_assets_222395/source/` | Tokenizer, species map, and other manifest-listed files |

Install inference dependencies in a virtual environment. Python 3.10–3.12 is recommended for this pinned inference environment.

**Windows:**

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-ct2.txt
.\.venv\Scripts\python.exe app.py --root "C:\path\to\ct2-robot" --open-browser
```

**macOS or Linux:**

```bash
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements-ct2.txt
.venv/bin/python app.py --root "$HOME/ct2-robot" --open-browser
```

If the existing Mac Studio setup already has the verified files and Python environment:

```bash
bash launch_mac.sh --root "$HOME/ct2-robot"
```

You may set `CT2_STUDIO_ROOT` to remember the model folder. Its default is `~/ct2-robot`. `--device auto` selects an available accelerator or CPU; `--device cpu`, `--device mps`, and `--device cuda` select a device explicitly. CUDA needs a compatible PyTorch installation; use the [PyTorch installation instructions](https://pytorch.org/get-started/locally/) for your system. CPU and accelerator speed and memory requirements have not been benchmarked for this public preview.

### Install a model bundle

The checkpoint release is separate from application release `studio-v0.2.1`. Download the checkpoint and use `install-checkpoint` above. [GitHub requires each release asset to be under 2 GiB](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas); this checkpoint fits as one separate asset. Keep space for both the downloaded file and its installed copy. The installer hashes and copies the file in bounded chunks. A complete model ZIP can alternatively be installed with:

```bash
python model_assets.py install --archive ct2-model.zip --root /path/to/ct2-robot
```

The installer checks the checkpoint and supporting files before installing them. It does not silently replace a different model installation.

**Maintainer export:** on a computer that already holds the verified checkpoint and supporting files, create the shareable model bundle with:

```bash
python model_assets.py export --root /path/to/ct2-robot --output ct2-model.zip
```

The export uses the selected supported checkpoint available in that model folder. Upload the checkpoint or complete bundle to the repository's GitHub release before telling users that model downloads are available. The exporter includes verified model files; it excludes conversation logs, API keys, and generated designs.

## Try a design

Start with a greeting, then ask for coding DNA for your protein. Choose the exact expression host and paste one protein sequence or a single FASTA record. **Try an example protein** uses EGFP through the same real CT2 workflow.

The current model accepts one complete protein that starts with **M**, contains the 20 standard amino acids, and is at most **509 residues** long. A single terminal `*` is accepted and normalized. It uses the standard genetic code.

CT2 returns a DNA card with GC content, the independent translation check, and highlighted regions of concern. Ask for an explanation or select **Refine this sequence** to request a synonymous repair. You can download the DNA FASTA and the complete report.

The language model handles conversation and chooses allowed actions. CT2 generates the DNA candidates. Python independently checks translation and measures the local constraints. No generated candidate is accepted if it changes the target protein.

## Interpret the results

- The local checks flag possible synthesis concerns. This application is not connected to Twist's assessment API and does not determine vendor acceptance.
- Refinement can stop with concerns remaining. It retains the last validated DNA when a search stalls or fails.
- Preserving the amino-acid sequence does not establish unchanged expression or folding. CT2 scores are model scores, not experimentally validated expression predictions.
- Pasted vendor feedback is retained as user-supplied context. Full-construct coordinates need a confirmed offset before they can guide insert edits. A changed DNA sequence needs a fresh vendor assessment.

## Keys, data, and saved reports

API keys entered in Settings are kept in the running application's memory for that browser session. They are not written to configuration files or browser storage. **Disconnect** removes the connection; stopping the app clears its in-memory connections. Closing a tab alone is not a guarantee that the server has cleared its session.

Conversation text, protein sequences, and relevant sequence measurements can be sent to the provider you select. Use a provider and account appropriate for your data. A local Ollama connection can keep model inference on your own computer.

Conversation and model-operation logs, designs, and reports are saved locally under `<model root>/outputs/chat_demo_runs/`. Completed reports remain after the app stops. Do not put an API key in a chat message or share report folders without reviewing their sequence and conversation content.

## Development checks

```bash
python -m unittest discover -s tests -p "test_*.py"
```

The offline tests use explicitly simulated model dependencies. They verify software behavior, not live API access, biological expression, or model performance. Use **Test connection** for your actual provider and a real CT2 run after installing the model assets.

To rebuild the software ZIP, run `python build_release.py`. The release builder includes only the application, documentation, tests, and other explicitly listed distribution files.
