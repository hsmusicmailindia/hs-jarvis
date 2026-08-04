HS MUSIC AI — PHASE 4.8 RECORDING STUDIO
Version: 1.19.0+22
Cloud snapshot schema: 14

LOCKED BLUEPRINT SCOPE
- Multi Track Recording
- Playback
- Loop Recording
- Mixdown

IMPLEMENTED
- Recording Studio available from Home and Studios
- Up to 8 microphone-recorded tracks per project
- 44.1 kHz mono PCM WAV source recording for natural voice/instrument tone
- Multi-track playback with per-track volume, mute, solo and loop
- Headphone-friendly overdub mode plays existing tracks during a new take
- Mixer volume and stereo pan controls
- Local 16-bit stereo PCM WAV mixdown (projects up to 10 minutes)
- Multiple local recording projects with BPM and key
- Device persistence and cloud-safe project metadata backup
- Raw audio stays on the device; it is never inserted into the JSON cloud snapshot

PHASE BOUNDARY
- WAV/MP3 external export, system sharing and final project packaging remain in
  locked Phase 4.9 Studio Export.

MOBILE CHECKLIST
1. Run flutter pub get, then flutter run.
2. Open Home > Recording Studio (also available under Studios).
3. Create a project with a name, BPM and key.
4. Tap the red microphone, create a Lead Vocal track and allow microphone access.
5. Record for at least 2 seconds, then tap the white stop button.
6. Confirm Track 1 appears and Play/Stop works.
7. Connect wired headphones, keep Loop recording ON, and record Track 2.
8. Confirm the first track is heard in headphones while Track 2 records.
9. Open Mixer; check Volume, Pan, Mute, Solo and Loop controls.
10. Tap Create WAV mix, then preview the completed mixdown.
11. Open Projects, create/select another project, then return to the first.

NOTE
- The flutter_timezone Built-in Kotlin warning is from the plugin and is not a
  Phase 4.8 compile failure.
