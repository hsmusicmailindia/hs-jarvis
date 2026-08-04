# HS MUSIC AI

Premium Flutter app for personal music learning, Vocal AI practice, Smart
Tanpura, progress, artist scoring, student accounts and offline-first sync.

## Phase 9 – Cloud AI

Cloud AI Center brings login, offline-first backups, conflict-safe cross-device
restore, known-device tracking and Premium plan status into one mobile screen.
Automatic sync pauses if a newer copy exists on another device so the user can
choose which copy to keep.

Paid subscriptions are never activated by editable device data. Run
`supabase/PHASE_9_CLOUD_AI.sql` after the original Supabase setup. A trusted
Google Play/App Store verification webhook must write the subscription row;
the Flutter app has read-only access. Store billing credentials and product
configuration are release tasks and are intentionally not embedded in source.

## Phase 4.7

Parent Progress Hub adds weekly family reports, teacher and stage updates,
support goals, parent observations and verified Parent Feedback points. Parent
Hub data is included in backup schema v13.

## Phase 3.9

Smart Tanpura & Shruti Studio adds a playable on-device tanpura with 12 root
notes, Sa–Pa/Sa–Ma/Sa-only patterns, three voice registers, fine tuning, tempo,
volume, practice targets and saved sessions. Settings sync in backup schema v5.

## Phase 3.8

Patch 1.9.2 adds Audio Engine v3 with nine independently modelled instruments.
Older saved previews regenerate automatically when played.

This release adds the AI Music Studio Creator:

- Original Idea and Cover Practice creation modes;
- automatic chord progressions and complete song arrangements;
- on-device generated playable WAV previews;
- instrument, key, tempo, level and mood controls;
- saved creations and favorites;
- offline/cloud backup schema v4 for creator projects.

## Run

```bash
flutter clean
flutter pub get
flutter run
```

See `PHASE_4_7_README.txt` for the phone verification checklist.
