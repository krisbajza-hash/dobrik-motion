# dobrik motion — starter

Cross-platform Flutter starter for an original mobile/desktop video editor UI.

## Included in this first prototype
- Responsive Android/Windows editor layout
- Preview placeholder
- Multi-track timeline with selectable tracks and playhead scrubbing
- Add-layer control
- Keyframe toggle/marker prototype
- Inspector panel and tool navigation for effects, masks, and audio
- Export entry point (currently an explanatory placeholder)

## Important
This is **not yet a complete video editor**. Real media import, decoding, audio mixing,
mask compositing, effect processing, keyframe interpolation, and MP4 rendering still
need implementation and platform testing.

## Run
1. Install Flutter stable and enable Windows desktop support if building on Windows.
2. Create platform folders if needed:
   - `flutter create --platforms=android,windows .`
3. `flutter pub get`
4. `flutter run -d <device>` or `flutter build apk` / `flutter build windows`

## Suggested next engineering milestones
1. Media picker/import and thumbnail generation.
2. Timeline model with clip trimming, snapping, zoom, and undo/redo.
3. Keyframe data model + interpolation (position, scale, rotation, opacity).
4. Effect and mask graph.
5. Audio waveform, gain, fades, and sync.
6. Render pipeline using a maintained FFmpeg integration or native platform rendering,
   with licensing and Android/Windows compatibility reviewed before shipping.
# dobrik-motion
