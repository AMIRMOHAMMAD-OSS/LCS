# Stillwork

An idle crafting game for the standard Godot 4 editor, targeting Godot 4.3. The player opens a mountain workshop with ten coins, earns the price of a spinning wheel by hand, and gradually fills the workbench with working stations. The game starts in English. Persian and right-to-left layout are available in Settings.

## Open and play

1. Launch Godot 4.3 Standard. In the Project Manager, choose **Import**, select the ZIP, and pick a destination folder. You can also extract the ZIP first and import the enclosed `project.godot`.
2. Open the project and let Godot import the bundled font and icon. Press **F6** with `main.tscn` open, or **F5** from anywhere in the project.
3. Select **Open workshop**. Tap the illustrated bench or **Craft by hand** five times. Buy the **Spinning wheel** for 15 coins. The balance starts growing at 0.5 coins per second.
4. Open **Rewards** to collect the daily gift or activate **Double shift**. Return to **Factory** to reinvest the earnings. Click, tap, or use Tab and Enter to operate the buttons. Escape closes Settings or returns from the workshop to the menu.

Godot builds the interface when the scene starts. The scene tree is visible in the editor's **Remote** view during play. All game assets are included. The game runs offline.

## Design and implementation workflow

| Stage | Design decision | Where it is implemented | Acceptance check |
|---|---|---|---|
| 1. Map the reference screens | The menu opens the workshop. Factory and Rewards share one wallet. Settings opens over either screen and returns to it. | `main.tscn`, `scripts/workshop_ui.gd` | Switch tabs and open Settings. The balance and purchased stations persist. |
| 2. Establish the first minute | Give the player enough coins to reach the first automatic station in five taps. Show its cost and per-level production before purchase. | `scripts/workshop_state.gd`, `scripts/workshop_ui.gd` | The first wheel costs 15 and generates 0.5 coins per second. |
| 3. Give progression a visible form | Compose the scene around a wooden wheel, arched window and hanging lamp. The wheel gains a treadle, then candles, a kettle, toys and a clock appear as their stations open. | `scripts/workshop_art.gd`, `icon.svg` | Buy a station and check the workbench. Switch to Day or Reduce motion in Settings. |
| 4. Implement the economy | One state object owns the wallet, prices, purchases and rewards. Both purchase quotes and debits use the same pricing function. | `scripts/workshop_state.gd` | Compare ten individual purchases with an affordable ×10 bundle from the same starting level. |
| 5. Design for touch and keyboard | Portrait places the shop below the workbench. Wide windows place it beside the workbench. Localized text, separate volume controls and a motion toggle support different players. | `scripts/workshop_ui.gd`, `scripts/workshop_settings.gd`, `scripts/workshop_audio.gd` | Navigate English and Persian, scroll to the last station, change both volumes and dismiss the sheet. |
| 6. Handle closing and returning | Store a versioned save, keep a recovery copy, and settle income from elapsed time. Separate the boosted and ordinary parts of an absence. | `scripts/workshop_state.gd` | Close and reopen after buying a wheel. Collect the gifted coins once per UTC date. |
| 7. Validate and package | Run the regression suite, use the first-minute playthrough, then export with the Windows Desktop preset when a standalone build is wanted. | `tests/smoke_test.gd`, `export_presets.cfg` | The test process exits with code 0. The final player build opens to the menu. |

## Economy reference

| Upgrade or station | First cost | Effect of each level before bonuses |
|---|---:|---|
| Hand tools | 50 | +1 coin per tap |
| Spinning wheel | 15 | +0.5 coins per second |
| Candle bench | 100 | +4 coins per second |
| Tea blender | 1,100 | +32 coins per second |
| Toy workshop | 12,000 | +240 coins per second |
| Clockmaker | 130,000 | +1,600 coins per second |

The base tap pays one coin. Each purchase costs `ceil(first_cost × 1.15^current_level)`. The ×10 button buys a full ten levels, and Max buys as many as the current balance allows. Each station and the hand upgrade have a limit of 1,000 levels.

- **Daily gift.** Once per UTC date, collect the larger of 50 coins or one minute of current production at the ordinary rate.
- **Double shift.** Tap income and station income both double for 120 seconds. A fresh shift becomes available when the timer expires.
- **Workshop stars.** The first star requires 100,000 coins earned during the current run. The award is `floor(sqrt(run_earnings / 100000))`. Confirming starts a new workshop with ten coins and resets the stations, hand tools, run earnings and booster. Each permanent star adds 10% of the base tap and production rates. Lifetime records and the daily claim date carry over.
- **Time away.** Stations earn income for up to the first eight hours of an absence. A running boost applies only to the seconds it actually covers.
- **Saving.** The game saves every five seconds and after purchases, rewards, settings changes and a normal exit. The main save is `user://workshop_save.json`. On Windows, the custom data directory is typically `%APPDATA%\Stillwork`. Erase progress in Settings requires a second confirmation and preserves preferences.

## Run the checks

From the extracted directory, with the Godot executable on your PATH, run these commands in order. On Windows, a full path to the Godot console executable also works.

```text
godot --headless --path . --import
godot --headless --path . --script res://tests/smoke_test.gd -- --stillwork-test --ui
```

The test flag selects a separate save path. The deterministic economy tests use their own clock to exercise exact prices, bulk buying, the daily reset, boost overlap, prestige, save recovery and the offline cap. The UI checks activate controls in the main scene. For a manual release check, play the opening in a portrait window, resize to landscape, toggle Persian, then reopen the game to check persistence. Check music and vibration on a device that can play them.

## Produce a standalone Windows build

1. In Godot, open **Editor → Manage Export Templates** and install the templates matching your editor version.
2. Open **Project → Export**, select the included **Windows Desktop** preset, choose **Export Project** and save as `Stillwork.exe`.
3. Keep `Stillwork.exe` and its adjacent `Stillwork.pck` together. Launch the executable and repeat the first-minute check before distributing both files.

The same export can be run from the project directory after installing the templates.

```text
godot --headless --path . --export-release "Windows Desktop" ../Stillwork.exe
```

For an Android build, install the Android export requirements for your Godot version and add an Android preset. Enable the **Vibrate** permission to support haptics. The project already requests portrait orientation on handheld devices.

## Assets and engine guides

The workshop illustration, station icons and audio are generated by the included project code. The bundled DejaVu Sans font supports English and Persian. Its redistribution notice is in `assets/fonts/DejaVu-LICENSE.txt`. The English display headings use an available local serif face.

[Godot 4.3 downloads](https://godotengine.org/download/archive/4.3-stable/) · [Importing a project](https://docs.godotengine.org/en/4.3/tutorials/editor/project_manager.html) · [Exporting a project](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_projects.html)
