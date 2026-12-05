# CodonTransformer Robot

<img src="web/codontransformer-logo.png" alt="CodonTransformer logo" width="88">

A local chat application for CodonTransformer2. Connect your own language model, discuss a protein, generate host-conditioned coding DNA with CT2, and inspect or refine potential synthesis concerns.

The application is named **CodonTransformer Robot**; **CT2** remains the DNA inference model. Existing `ct2-studio` archive/folder names, launch commands, and `CT2_STUDIO_ROOT` remain unchanged for compatible installations.

The official project logo is included unchanged. See [logo source and attribution](THIRD_PARTY_NOTICES.md).

**Version 0.2.7 is a software preview.** Chat works with your own API connection and supports screenshots with an image-capable model. The matching inference code, tokenizer, and species map are included. DNA generation and refinement require the separately supplied, verified CT2 checkpoint. This download does not contain that checkpoint, and it does not substitute a simulated generator when it is missing.

[Download CodonTransformer Robot ZIP](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.7/ct2-studio-v0.2.7.zip) · [Source code](https://github.com/AMIRMOHAMMAD-OSS/LCS/tree/main/studio)

## Start the application

Install Python 3.11, download the ZIP, and extract it. Open a terminal in the extracted `ct2-studio` folder. This section starts API chat; complete **Enable CT2 generation** below to install the local DNA model.

**Windows — PowerShell:**

```powershell
py -3.11 app.py --open-browser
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

1. Open **Model & setup**.
2. Select the service that runs the model. Enter the exact model ID shown by that service.
3. For a hosted service, enter its API key. For a local server, check its address and enter a token only if the server requires one.
4. Choose **Test & connect** to make a small model request, then start chatting. Connection tests and chat requests may use your provider's API credits.

| Provider | What to supply |
| --- | --- |
| OpenAI | An OpenAI API key and a compatible model ID |
| Gemini | A Gemini API key; start with `gemini-3.5-flash-lite` if available to your account |
| Anthropic | An Anthropic API key and a Claude model ID |
| Mistral | A Mistral API key and a model enabled for your account |
| DeepSeek | A DeepSeek API key and a model enabled for your account |
| Kimi | A Moonshot AI API key and a Kimi model enabled for your account |
| Qwen | An Alibaba Cloud Model Studio API key and a model available in the key's region |
| OpenAI-compatible API | The service's API base URL, key if required, and model ID |
| Local Ollama | Your running Ollama server's address and a downloaded model tag |
| LM Studio | Your LM Studio server's address and a model ID it exposes |

### Use a model on your computer

**Ollama.** Open Ollama. Run `ollama list` in Terminal and copy the full name of the downloaded model you want, including its tag. In **Model & setup**, choose **Local Ollama**, keep `http://127.0.0.1:11434`, paste the name into **Model ID**, leave **API key** empty, and select **Test & connect**. For screenshots, choose a model that accepts image input. [Ollama local authentication](https://docs.ollama.com/api/authentication) · [Ollama vision support](https://docs.ollama.com/capabilities/vision)

**LM Studio and Bionic.** Open Bionic and choose a downloaded local chat model. With the current LM Studio CLI, run the following in Terminal. When Bionic is the only LM Studio app running, the CLI starts its API server. If LM Studio or llmster is already running, the CLI prefers that backend. [CLI app selection](https://github.com/lmstudio-ai/lms#local-app-selection)

```bash
lms server start --port 1234
curl -sS http://127.0.0.1:1234/v1/models
```

Copy the model's `id` from the response. In Robot, choose the LM Studio provider, use `http://127.0.0.1:1234/v1`, enter the model ID, and leave the key empty with default authentication settings. Select **Test & connect**. If you enabled server authentication, find the loaded model ID with `lms ps` and enter your existing server token in Robot. In the LM Studio desktop app, **Developer → Start server** also starts the API. [Bionic overview](https://lmstudio.ai/docs/bionic) · [LM Studio server](https://lmstudio.ai/docs/developer/core/server) · [Local API tokens](https://lmstudio.ai/docs/developer/core/authentication)

For example, a Qwen model downloaded in Ollama uses the **Local Ollama** connection and its installed tag. The **Qwen** hosted preset uses an Alibaba Cloud account. For any hosted service with a different regional or workspace-specific URL, use the **OpenAI-compatible API** option with the address and key issued for that endpoint.

**A ChatGPT subscription and OpenAI API access have separate billing.** This app uses an API key; signing into ChatGPT does not connect it. Create or manage keys through [OpenAI](https://platform.openai.com/api-keys), [Google AI Studio](https://aistudio.google.com/apikey), or [Anthropic Console](https://console.anthropic.com/).

The Gemini suggestion `gemini-3.5-flash-lite` was verified in a live connection while preparing an earlier release. It remains editable, and availability depends on your API account. A successful model-list request does not verify generation access. Use **Test & connect** to check an actual model response. HTTP 503 or timeouts can still occur during provider service or connection problems; the app includes bounded, redacted provider error details when available.

Models must follow CodonTransformer Robot's structured decisions. Compatibility depends on the selected model and endpoint; selecting a provider does not mean every model from that provider is supported. If an OpenAI-compatible service rejects JSON schema mode, try JSON object mode or text mode in **Advanced connection options**. Responses are validated before any CT2 operation runs.

### Send a message again

Select **Send again** on a user message to resend its original text and screenshots. **Retry response** on an assistant reply resends the preceding user message. Both append a new request using the current provider, model, settings, expression host, and design. They do not roll back the conversation or restore an earlier design. Resending leaves any unsent draft and its attachments intact, and may use API credits or run another CT2 operation.

Screenshots are reused only while their original bytes remain in the browser's memory cache. If they have been removed or the cache has been cleared, the app asks you to reattach the originals and sends no request; it never silently resends an image message as text alone.

### Connection failures during chat or repair

A repair can generate CT2 candidates locally and then encounter a connection error when asking your selected AI provider to choose among them. Error messages name that provider, and the assistant receives the last operation and actual CT2 load state to explain which step failed. CT2 runs inside CodonTransformer Robot's Python process; it does not require a separate CT2 inference server. A provider connection error alone does not establish a provider outage or a local model failure.

For chat, **Test & connect**, and individual steps in an operation, a 503 response lets the app retry the same request with the same provider and model up to twice. Two successive 503s normally trigger waits of about one and two seconds, each with up to a quarter-second of random variation. When the provider supplies a valid `Retry-After` value, the app waits at least that long. It stops if the wait would exceed 15 seconds or leave no time in the original request timeout.

A recognized connection drop can trigger one retry. Each request gets at most three attempts across both kinds of failure. Authentication and quota errors are reported immediately. Repeated attempts may use API credits. If the provider remains unavailable, the app reports the error and retains any previously accepted work.

## Discuss a screenshot

Use **Image** beside the message box to attach a screenshot, or focus the message box and paste a copied image with **Ctrl+V** (**Cmd+V** on macOS). Add a question such as "Explain these Twist warnings," review the attachments, then send. Each message accepts up to **3 PNG, JPEG, or WebP images**, at most **5 MiB per image** and **10 MiB combined**.

Your selected model and endpoint must support images. **Test & connect** sends a text request. To check vision separately, attach a simple image with a clearly visible word or number and ask the model to read it. Images go to the selected server. A hosted provider's API billing and data handling apply when you use its endpoint.

For Twist screenshots, the assistant can describe the visible warnings. A number on a report can refer to a position in the full construct, while Robot numbers the coding insert from its first base. Even a correctly transcribed number can therefore point to a different location. Robot needs a confirmed reference before it can relate the two. If the screenshot omits that information, switching vision models cannot supply it.

The server handles raw images only for the current request. The browser keeps up to 40 MiB of sent image data in memory for resending and removes the oldest images as needed. Starting a new conversation, disconnecting, reloading or leaving the page, or changing sessions clears that cache. Raw images are not written to disk logs, reports, or persistent browser storage. Filenames, attachment metadata, and the assistant's written interpretation may be saved in conversation history. Follow-up messages can refer to the written interpretation. To inspect an image again, resend its original message while the image remains cached, or attach it to a new message.

## Enable CT2 generation

This release supports the frozen checkpoint **`update_000273192.ckpt`** and the earlier **`update_000222395.ckpt`**. CodonTransformer Robot prefers 273192 when installed and otherwise uses 222395. Each checkpoint must match its approved SHA-256; an arbitrary training checkpoint cannot replace it.

The software ZIP is small. The 273192 checkpoint is a separate **1,596,499,650-byte download (about 1.60 GB)** from the [CT2 model release](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/tag/ct2-model-273192). Download `update_000273192.ckpt` from that release's Assets section. The application release workflow requires this model download and a successful real CPU inference check before it publishes the app ZIP.

The unchanged helper code, tokenizer, species map, and checksums are included under `bundled_assets/ct2_assets_222395/` and are used for both supported checkpoints. The helper folder's name does not select the model version.

| Checkpoint 273192 | Verified identity |
| --- | --- |
| Filename | `update_000273192.ckpt` |
| Size | `1596499650` bytes |
| SHA-256 | `2181e8b94eb9f969d38377855244375684415b516ce936bc1f34adf859b7673a` |

The release workflow loads the actual checkpoint on Linux and Windows CPU runners, observes a ModernBERT forward pass, and independently verifies that a short generated DNA sequence translates to the requested protein. This is a loading and generation smoke check, not a biological-performance benchmark or validation of every device. API-provider tests use simulated responses; use Test & connect for your own account and model.

Install the checkpoint into a model folder:

```bash
python model_assets.py install-checkpoint --checkpoint /path/to/update_000273192.ckpt --root /path/to/ct2-robot
```

The installer accepts either approved checkpoint hash and chooses its corresponding filename. To install the earlier version, pass the path to `update_000222395.ckpt` instead. CodonTransformer Robot uses the bundled supporting files when the model folder has no `ct2_assets_222395` directory. An existing complete installation can use these paths directly:

| Path relative to the model root | Purpose |
| --- | --- |
| `checkpoints/update_000273192.ckpt` | Preferred frozen CT2 checkpoint |
| `checkpoints/update_000222395.ckpt` | Supported earlier checkpoint, used when 273192 is absent |
| `ct2_assets_222395/SHA256SUMS` | Checksums for the supporting files |
| `ct2_assets_222395/candidate_model.py` | Matching inference model code |
| `ct2_assets_222395/candidate_collator.py` | Matching codon/token helpers |
| `ct2_assets_222395/source/` | Tokenizer, species map, and other manifest-listed files |

Install inference dependencies in a virtual environment. Python 3.10–3.12 is recommended for this pinned inference environment.

**Windows - CPU setup:** run this from the extracted `ct2-studio` folder. Python 3.11 must be installed. An existing `.venv` can be reused.

```powershell
& {
    $ErrorActionPreference = "Stop"
    if (-not (Test-Path -LiteralPath ".venv\Scripts\python.exe")) {
        py -3.11 -m venv .venv
        if ($LASTEXITCODE -ne 0) { throw "Python environment setup failed." }
    }
    .\.venv\Scripts\python.exe -m pip install --no-cache-dir torch==2.9.1 --index-url https://download.pytorch.org/whl/cpu
    if ($LASTEXITCODE -ne 0) { throw "PyTorch installation failed." }
    .\.venv\Scripts\python.exe -m pip install --no-cache-dir -r requirements-ct2.txt
    if ($LASTEXITCODE -ne 0) { throw "Dependency installation failed." }
}
```

Download the checkpoint directly into the default model folder. This avoids keeping a second 1.60 GB checkpoint copy. The installer verifies the approved SHA-256 even when the file is already in its final location. Keep additional free disk space for the Python environment and downloads.

```powershell
& {
    $ErrorActionPreference = "Stop"
    $ct2Root = "$env:USERPROFILE\ct2-robot"
    $ct2Checkpoint = "$ct2Root\checkpoints\update_000273192.ckpt"
    New-Item -ItemType Directory -Force -Path "$ct2Root\checkpoints" | Out-Null
    if (-not (Test-Path -LiteralPath $ct2Checkpoint) -or (Get-Item -LiteralPath $ct2Checkpoint).Length -lt 1596499650) {
        curl.exe -fL --retry 3 -C - -o $ct2Checkpoint "https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/ct2-model-273192/update_000273192.ckpt"
        if ($LASTEXITCODE -ne 0) { throw "Checkpoint download failed; rerun this block to resume." }
    }
    .\.venv\Scripts\python.exe model_assets.py install-checkpoint --checkpoint $ct2Checkpoint --root $ct2Root
    if ($LASTEXITCODE -ne 0) { throw "Checkpoint verification failed." }
    .\.venv\Scripts\python.exe check_setup.py --root $ct2Root
    if ($LASTEXITCODE -ne 0) { throw "Resolve the setup check above before starting CT2." }
    .\.venv\Scripts\python.exe app.py --root $ct2Root --device cpu --open-browser
}
```

`check_setup.py` verifies the inference dependencies, ModernBERT import, and checkpoint/supporting-file hashes. Add `--load-model` to also load the actual CT2 model before opening CodonTransformer Robot.

The Windows runtime fix introduced in version 0.2.2 remains included: CT2 prepares the Windows system C++ runtime before importing PyTorch. This addresses the old Anaconda runtime conflict that caused `WinError 1114` while loading `c10.dll`. The fix is included in the normal `app.py` path and `launch_windows.bat`; a separate workaround launcher is unnecessary. Missing packages and DLL initialization failures have distinct instructions. No system DLLs are replaced.

For subsequent launches:

```powershell
.\.venv\Scripts\python.exe app.py --root "$env:USERPROFILE\ct2-robot" --device cpu --open-browser
```

**macOS or Linux:**

```bash
python3 -m venv .venv
.venv/bin/python -m pip install --no-cache-dir -r requirements-ct2.txt
.venv/bin/python check_setup.py --root "$HOME/ct2-robot"
.venv/bin/python app.py --root "$HOME/ct2-robot" --open-browser
```

If the existing Mac Studio setup already has the verified files and Python environment:

```bash
bash launch_mac.sh --root "$HOME/ct2-robot"
```

You may set `CT2_STUDIO_ROOT` to remember the model folder. Its default is `~/ct2-robot`. `--device auto` selects an available accelerator or CPU; `--device cpu`, `--device mps`, and `--device cuda` select a device explicitly. CUDA needs a compatible PyTorch installation; use the [PyTorch installation instructions](https://pytorch.org/get-started/locally/) for your system. CPU and accelerator speed and memory requirements have not been benchmarked for this public preview.

### Install a model bundle

The checkpoint release is separate from application release `studio-v0.2.7`. Download the checkpoint and use `install-checkpoint` above. [GitHub requires each release asset to be under 2 GiB](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas); this checkpoint fits as one separate asset. When installing from a different location, allow space for both the downloaded file and its installed copy. Downloading directly to `<model root>/checkpoints/update_000273192.ckpt` and passing that same path to `install-checkpoint` verifies it without making a second copy. The installer hashes and copies files in bounded chunks. A complete model ZIP can alternatively be installed with:

```bash
python model_assets.py install --archive ct2-model.zip --root /path/to/ct2-robot
```

The installer checks the checkpoint and supporting files before installing them. It does not silently replace a different model installation.

**Maintainer export:** on a computer that already holds the verified checkpoint and supporting files, create the shareable model bundle with:

```bash
python model_assets.py export --root /path/to/ct2-robot --output ct2-model.zip
```

The export uses the selected supported checkpoint available in that model folder. Upload the checkpoint or complete bundle to the repository's GitHub release before telling users that model downloads are available. The exporter includes verified model files; it excludes conversation logs, API keys, and generated designs.

## Upgrade an existing installation

1. Press Ctrl+C in the terminal that launched CodonTransformer Robot and wait for the shell prompt. Closing the browser leaves the Python server running.
2. Download the v0.2.7 ZIP and extract its `ct2-studio` contents over your existing application folder, replacing the application files. Keep the existing `.venv` directory, model folder, and saved reports. The ZIP does not contain a replacement environment or checkpoint.
3. Run `check_setup.py` with the Python executable from that environment and the same model root used previously. On Windows:

   ```powershell
   .\.venv\Scripts\python.exe check_setup.py --root "$env:USERPROFILE\ct2-robot"
   .\.venv\Scripts\python.exe app.py --root "$env:USERPROFILE\ct2-robot" --device cpu --open-browser
   ```

If your original model folder is elsewhere, substitute its path in both commands; do not download another checkpoint. Environments already using `torch==2.9.1` and `transformers==4.51.3` can be reused. If the check reports missing packages, follow the dependency installation commands above. Re-enter your API connection after restarting, because keys are held only in server memory.

For a Windows installation under `$env:USERPROFILE\CT2-Studio`, the PowerShell block below checks that the default port is free, verifies the release ZIP, and starts the new server with the existing environment and model folder.

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $root = Join-Path $env:USERPROFILE 'CT2-Studio'
    $app = Join-Path $root 'ct2-studio'
    $py = Join-Path $app '.venv\Scripts\python.exe'
    if (-not (Test-Path -LiteralPath $py -PathType Leaf)) { throw "Python environment missing at $py" }
    if ([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 11436) {
        throw 'Port 11436 is still in use. Stop the previous Robot in its terminal, then run this block again.'
    }
    $file = 'ct2-studio-v0.2.7.zip'
    $url = "https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.7/$file"
    $zip = Join-Path $env:TEMP $file
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $zip
    Invoke-WebRequest -UseBasicParsing -Uri "${url}.sha256" -OutFile "${zip}.sha256"
    $checksum = ((Get-Content -Raw -LiteralPath "${zip}.sha256").Trim() -split "\s+")[0]
    if ($checksum -notmatch '^[0-9a-fA-F]{64}$' -or (Get-FileHash -LiteralPath $zip).Hash -ne $checksum) { throw 'Release checksum mismatch.' }
    Expand-Archive -LiteralPath $zip -DestinationPath $root -Force
    & $py (Join-Path $app 'app.py') --root (Join-Path $root 'model') --device cpu --open-browser
}
```

The startup line prints the running version. From a second PowerShell window you can also run `(Invoke-RestMethod 'http://127.0.0.1:11436/api/health').version`. For this release it should print `0.2.7`. Reload the browser after restarting the server.

## Try a design

Start with a greeting, then ask for coding DNA for your protein. Choose the exact expression host and paste one protein sequence or a single FASTA record. **Try an example protein** uses EGFP through the same real CT2 workflow.

The current model accepts one complete protein that starts with **M**, contains the 20 standard amino acids, and is at most **509 residues** long. A single terminal `*` is accepted and normalized. It uses the standard genetic code.

CT2 returns a DNA card with GC content, the independent translation check, and highlighted regions of concern. Ask for an explanation or select **Refine this sequence** to request a synonymous repair guided by local heuristics on the coding insert. This repair does not automatically target positions read from a Twist screenshot. You can download the DNA FASTA and the complete report.

The language model handles conversation and chooses allowed actions. CT2 generates the DNA candidates. Python independently checks translation and measures the local constraints. No generated candidate is accepted if it changes the target protein.

## Interpret the results

- The local checks and repair heuristics assess the coding insert. This application is not connected to Twist's assessment API, does not assess an unprovided full construct, and does not determine vendor acceptance.
- Refinement can stop with concerns remaining. It retains the last validated DNA when a search stalls or fails.
- Preserving the amino-acid sequence does not establish unchanged expression or folding. CT2 scores are model scores, not experimentally validated expression predictions.
- Pasted or pictured vendor feedback is retained as user-supplied context. Exact warning text and a confirmed construct-to-insert mapping are needed before discussing targeted edits. Screenshot coordinates are not automatically applied to the insert. A changed DNA sequence needs a fresh vendor assessment.

## Keys, data, and saved reports

API keys entered in **Model & setup** are kept in the running application's memory for that browser session. They are not written to configuration files or browser storage. **Disconnect** removes the connection; stopping the app clears its in-memory connections. Closing a tab alone is not a guarantee that the server has cleared its session.

Conversation text, protein sequences, attached images, and relevant sequence measurements can be sent to the provider you select. Use a provider and account appropriate for your data. A local Ollama connection can keep model inference on your own computer. The server handles raw images only within each request; the browser retains recent images in a bounded memory cache for resending. Starting a new conversation, disconnecting, reloading or leaving the page, or changing sessions clears that cache. Raw images are not saved to local logs, reports, or persistent browser storage. Written interpretations and attachment metadata may remain in history.

Conversation and model-operation logs, designs, and reports are saved locally under `<model root>/outputs/chat_demo_runs/`. Completed reports remain after the app stops. Do not put an API key in a chat message or share report folders without reviewing their sequence and conversation content.

## Development checks

```bash
python -m unittest discover -s tests -p "test_*.py"
```

The offline tests use explicitly simulated model dependencies. They verify software behavior, not live API access, biological expression, or model performance. Use **Test & connect** for your actual provider and a real CT2 run after installing the model assets.

To rebuild the software ZIP, run `python build_release.py`. The release builder includes only the application, documentation, tests, and other explicitly listed distribution files.
