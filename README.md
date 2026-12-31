# Homebrew Explorer

A Flutter desktop frontend for Homebrew: browse what's installed, see and
apply upgrades, search formulae and casks, and explore your taps.

It drives the `brew` CLI directly (JSON output for queries, streamed output
for installs), so it needs Homebrew at `/opt/homebrew` or `/usr/local` and
runs **without the macOS App Sandbox** (see `macos/Runner/*.entitlements`),
since a sandboxed app can't launch `brew`.

When a cask needs `sudo`, the window showing brew's progress asks for your
password. brew runs without a terminal, so `sudo` runs a `SUDO_ASKPASS` helper,
which asks the app over a socket in a private temp folder
(`lib/brew/askpass.dart`). The password goes to `sudo` alone and isn't stored.

Homebrew loads nothing from a third-party tap until you trust it (`brew
trust`). The Taps page marks taps that aren't trusted and can trust or stop
trusting them, and Add tap trusts the new tap unless you untick it. A
package from an untrusted tap shows "not trusted", with a button to trust
just that package. When Homebrew refuses an install, upgrade or lookup for
this reason, the app asks whether to trust the package or its whole tap,
then tries again.

## Install

From Quine's Homebrew tap (macOS 12 or later):

    brew install --cask quine-global/tap/homebrew-explorer

The full name makes Homebrew add the tap, from its GitHub mirror, and trust
this cask alone.

The app updates itself with [Sparkle](https://sparkle-project.org/): it checks
at every launch and once a day, and with **Homebrew Explorer › Check for
Updates…**. `brew upgrade` therefore skips it unless you name it, which 1.0.2
and older need once, as they can't update themselves:

    brew update && brew upgrade --cask homebrew-explorer

Its website, [hbexplorer.quineglobal.com](https://hbexplorer.quineglobal.com),
is its own repo,
[quine-global/hbexplorer.quineglobal.com](https://git.quineglobal.com/quine-global/hbexplorer.quineglobal.com.git).

## Develop

Tasks are defined in `Taskfile.yml` ([go-task](https://taskfile.dev),
`brew install go-task`); run `task` to list them. Without Flutter on your
PATH they take it from the Nix flake's dev shell (`flake.nix`; the first
run downloads it); `task shell` opens that shell. `task install-nix` installs
Nix on an Apple silicon Mac.

    task run     # debug build; needs full Xcode, not just the Command Line Tools
    task watch   # demo with made-up data in Chrome, hot-reloading on save;
                 # no Xcode needed
    task check   # format check + analyze + tests (tests include read-only
                 # checks against your real brew)
    task install # release build copied to /Applications
    task icon    # render the app icon from macos/icon/app_icon.svg

## Release

Set `version` in `pubspec.yaml`, commit, then tag that commit and push the tag:

    git tag -a v1.0.0 -m "What's in it"
    git push origin v1.0.0

The tag's message is the release notes, which the update window shows.

`.forgejo/workflows/release.yml` builds the app, publishes the release and
updates the cask and the Sparkle appcast (`appcasts/homebrew-explorer.xml`) in
[the tap](https://git.quineglobal.com/quine-global/homebrew-tap.git). It needs
two secrets, from the `quine-global` organization or this repo:

- `HOMEBREW_TAP_SSH_KEY`, a deploy key with write access on the tap.
- `SPARKLE_PRIVATE_KEY`, which signs updates. It's the same key as
  Quintodrome's, Hyper's and Quple's; its public half is `SUPublicEDKey` in
  `macos/Runner/Info.plist`.

Sparkle compares `CFBundleVersion`, which is the workflow's run number, not
the version in `pubspec.yaml`.
