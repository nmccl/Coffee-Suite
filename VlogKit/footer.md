
---

## Closing shots (montage and outro)

1. **Demo data:** Xcode → Product → Scheme → Edit Scheme → Run → Arguments, then add `-demoData`. Delete the app and run it.
   You get a week of history, two favorites, café visits and beans. It's `#if DEBUG` only, so it can't ship.
2. **Dark mode:** Settings → Appearance → Dark. Spin the dial once, tear a ticket, then switch back to System.
3. **Show Barista:** Menu → Cortado → Show Barista. Hold the phone up to the camera like you're at the counter.
4. **Accessibility beat (optional, 10s):** turn on Reduce Motion, and the dial fades instead of spinning.
5. **Outro (B):** "Everything here, the colors, the subtexts and the dial, lives in one `DESIGN.md`, so my next app starts in the same world."

---

## If something goes wrong

| Problem | Fix |
|---|---|
| A step doesn't compile | Compare the file with `VlogKit/Pieces/` (🤖 steps) or this doc (⌨️ steps). Indentation doesn't matter, but every brace does. |
| Claude's version came out different | Paste the matching file from `VlogKit/Pieces/`. The later steps' **find** blocks expect that exact text. |
| The preview won't load | Product → Clean Build Folder (⇧⌘K), then resume the canvas. Some steps are checked by running the app (⌘R) instead. |
| The menu is empty when the app runs | Delete the app from the simulator. The starter menu only seeds into an empty store. |
| You want the finished app back | `sh VlogKit/restore-finished.sh` |
| You want to start over | `sh VlogKit/reset-to-start.sh` |
