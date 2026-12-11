# Homebrew tap for Set Me Free

Homebrew cask for [Set Me Free](https://github.com/112books/set-me-free), a macOS menu bar
app that shows memory pressure, lists the apps using the most RAM and lets you purge memory
or quit them safely.

## Install

The shortest way (Homebrew 6+ treats third-party taps as untrusted; a fully qualified name
trusts just this cask, nothing else):

```bash
brew install --cask 112books/tap/set-me-free
```

> **Coming from a manual install?** Homebrew refuses to overwrite an app it did not install. Quit the app, delete `/Applications/SetMeFree.app`, then run the command above.

Or tap first and trust the cask explicitly:

```bash
brew tap 112books/tap
brew trust --cask 112books/tap/set-me-free
brew install --cask set-me-free
```

In a `Brewfile`:

```ruby
tap "112books/tap", trusted: true
cask "set-me-free"
```

### Why the trust step

Casks are Ruby code, so since Homebrew 6.0.0 non-official taps are not loaded until you
trust them. `brew trust` only authorises loading the package definition; it does not change
anything else. Revoke it with `brew untrust --cask 112books/tap/set-me-free`.

### After installing

The app is signed ad hoc (no Apple Developer certificate), so macOS quarantines it on first
launch. Allow it once — either remove the quarantine flag:

```bash
xattr -dr com.apple.quarantine /Applications/SetMeFree.app
```

or open **System Settings → Privacy & Security** and choose **Open Anyway**.

## Update

```bash
brew upgrade --cask set-me-free
```

A scheduled GitHub Action bumps `version` and `sha256` in `Casks/set-me-free.rb` whenever a
new release is published upstream, so `brew upgrade` always picks up the latest build.

## Uninstall

```bash
brew uninstall --zap --cask set-me-free   # --zap also removes preferences
```

## Notes

- Apple Silicon only: the published binary is arm64.
- The cask does not use `auto_updates`: the app has no built-in updater, Homebrew is the
  update mechanism.