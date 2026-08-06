HS MUSIC AI — PHASE 4.9 STUDIO EXPORT
Version: 1.20.0+23
Cloud snapshot schema: 15

LOCKED BLUEPRINT SCOPE
- WAV Export
- MP3 Export
- Share
- Save Projects

IMPLEMENTED
- Studio Export available from Home, Studios and the Recording Studio Export tab
- Automatic stereo mixdown before audio export when needed
- Lossless 16-bit 44.1 kHz WAV master export
- High-quality 256 kbps MP3 export using the maintained FFmpeg audio build
- Native Android/iOS share sheet for Files, Drive, WhatsApp and compatible apps
- Complete .hsmusic.zip project bundle containing:
  - project.json metadata
  - every original PCM WAV track
  - current mixdown.wav when available
  - bundle README
- Recent export history with file format, size, time, share and delete controls
- Export files remain private on the device until the user chooses Share
- Cloud schema stores only safe export preferences/metadata, never audio bytes

PLATFORM BASELINES
- Android minSdk 24
- iOS deployment target 14.0
- Java 17 / existing AGP 9.0.1 / Gradle 9.1 remain compatible

FIRST TERMINAL RUN
1. flutter pub get
2. flutter run

The first Android build can take longer because the MP3 encoder's native audio
libraries are downloaded and linked. This happens during development/build and
does not require a paid API or server.

MOBILE CHECKLIST
1. Open Home > Studio Export, or Recording Studio > Export.
2. Select a recording project that contains at least one completed track.
3. Tap WAV save and confirm a recent WAV export appears.
4. Tap its send icon and confirm the phone share sheet opens.
5. Tap MP3 save; wait for encoding; share/play the resulting MP3.
6. Tap HS Project save and confirm a .hsmusic.zip entry appears.
7. Send one small export to Files/Drive/WhatsApp and confirm it arrives.
8. Close and reopen the app; confirm Recent Exports still appears.

LICENSE NOTE
- The selected FFmpeg audio package is LGPL 3.0 and its audio variant includes
  the LAME MP3 encoder. Preserve the package license notices for public release.
