# Android update contract — candidate, not released

The stable README download address is `/releases/latest/download/MaSoeurLaLune.apk`.
An installed older package needs a one-time manual installation of the first updater-enabled,
correctly signed release. Thereafter it checks the published stable release asynchronously on
the title screen, or manually via Updates. Android's package installer must authorize APK
installation. Do not uninstall; the signing identity and application ID must stay unchanged.
This is a whole APK update, not a binary delta patch or silent installation.

Before a real release:
- Set BUILD to a new stable version, never reuse an existing release tag.
- Replace the UNRELEASED patch_notes.json placeholder with the exact new version and only
  tested changes. The packaged notes are shown offline on the first title after installation
  and remain available in Updates.
- Verify the original 4.1.2 APK certificate against the new APK certificate and versionCode.
  Use the original key from secrets, not a regenerated or debug/test key. The workflow
  rejects missing release credentials but does not prove the key matches a prior APK.
- On a Galaxy A55 and another real Android device, install over 4.1.2 without clearing data;
  validate save/settings, next region transitions, airplane mode, update check/dismissal,
  installation and restart, and that the exact installed patch notes appear once.
- Verify the final APK digest, release asset and stable URL. The workflow publishes the
  stable version only after complete upload and digest verification. Pre-releases must not
  replace the stable release. Update announcements are presented when the game is opened,
  not an OS push notification when it is closed.
- Future differential downloads or unattended delivery require a separately designed and
  tested signed installer/update channel; Android consent and OS restrictions still apply.

No APK was built or published by this source-only candidate.
