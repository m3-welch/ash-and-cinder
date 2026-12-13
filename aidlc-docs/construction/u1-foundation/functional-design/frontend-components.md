# U1 Foundation: Front-End Components

U1's front end is a minimal shell for testing the foundation. The full menus arrive in U5 (join and class select) and U7 (title, pause, settings).

## Scene Tree

```
Main (Node)                                  # boot: loads the profile, starts GameSession
+-- ScreenRoot (Control, full window)
    +-- Frame (TextureRect, full window)     # decorative frame, whole-number scale (BR-VID-02)
    +-- GameArea (SubViewportContainer)      # centred, 384*scale x 216*scale
    |   +-- GameViewport (SubViewport 384x216, nearest filter)
    |       +-- WorldRoot (Node2D)           # views (test floor and boxes in U1)
    |       +-- HudNative (CanvasLayer)      # native-resolution gauges (from U2)
    +-- TextLayer (Control, clipped to GameArea)   # screen-resolution text: subtitles, notices, prompts
    +-- ShellUi (Control)                    # U1 placeholder title, join and pause panels
    +-- DebugOverlay (CanvasLayer)           # playtest builds only (BR-DBG-01)
```

## Components

| Component | State and inputs | Behaviour |
|---|---|---|
| **ScreenScaler** (script on ScreenRoot) | Window size | On resize: works out the scale (BR-VID-01), sizes and centres GameArea, and tells Frame and TextLayer the new game area |
| **Frame** | Scale, game area | Draws a placeholder frame texture (a plain dark border with a simple corner ornament) at the whole-number scale. The final frame art follows the U3 style references |
| **ShellUi: Title** | Notice key from load | "Press Start / Enter"; shows the damaged-save or newer-save notice if there is one (BR-SAVE-07, 08) |
| **ShellUi: Join** | Slots | Shows P1 to P4 panels: empty, joined (device name), keyboard refused. Any joined player confirms to start |
| **ShellUi: Pause** | Pause reason | Player pause: Resume, Quit to title. Disconnect pause: "Player N: reconnect a controller"; Resume appears only when every slot has a device (BR-FLOW-03) |
| **TestFloor** (WorldRoot) | WorldState | A flat floor band, with one coloured box per active slot that moves in x and depth. Each box has a P1 to P4 label as well as a colour (it doesn't rely on colour alone) |
| **DebugOverlay** | Per-tick stats, InputFrames | Frame and tick time (average and worst of the last 120), the input display per slot. Toggled with F3, or by holding Back and Start for 1 s |

## Interaction Flows

1. **Boot:** the profile loads (with a notice if needed), then the Title shell appears.
2. **Title:** a press from any device goes to Join, where that device joins as P1.
3. **Join:** other devices join P2 to P4 (only one keyboard); P1 or any joined player confirms; the test floor plays.
4. **Play:** each player moves their own box with their own controls. Pause or Start opens the Pause shell.
5. **Disconnect:** unplugging a pad pauses with the prompt; plugging any free pad back in (and pressing accept) fills the slot; Resume continues.

## Validation

- Text in the shell comes from translation keys (BR-SET-05).
- U1 has no settings menu. Settings are changed in tests and through a debug command in playtest builds. The real menus arrive in U7.
