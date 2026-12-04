CodonTransformer Robot v0.2.5 fixes an upgrade problem where the browser could display new buttons while an older Python process still handled requests.

- The web interface checks the local server version before sending new requests. If the two versions differ, the page shows both and explains how to restart. Existing reports remain accessible.
- On Windows the app takes exclusive use of its local port. A second launch displays instructions if a process already holds the port. The startup line now shows the application version.
- Each release uses a distinct, reproducible timestamp in its ZIP. On a fresh launch, Python can detect updated source files even when their sizes match the previous release.

**Upgrade:** Press Ctrl+C in the terminal running Robot, extract the ZIP over the existing app folder, launch it again and refresh the browser. Use the same Python environment and model folder. The [Windows upgrade commands](https://github.com/AMIRMOHAMMAD-OSS/LCS/blob/studio-v0.2.5/studio/README.md#upgrade-an-existing-installation) verify the archive and stop before extraction if the default port is occupied.

**Download:** [ct2-studio-v0.2.5.zip](https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download/studio-v0.2.5/ct2-studio-v0.2.5.zip).
