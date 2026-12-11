# Homebrew tap for Set Me Free

Homebrew cask for [Set Me Free](https://github.com/112books/set-me-free), a macOS menu bar
app that shows memory pressure, lists the apps using the most RAM and lets you purge memory
or quit them safely.

## Install

```bash
brew tap 112books/tap
brew install --cask set-me-free
```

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
brew uninstall --cask set-me-free   # brew uninstall --zap --cask set-me-free also removes preferences
```

## Notes

- Apple Silicon only: the published binary is arm64.
- The cask does not use `auto_updates`: the app has no built-in updater, Homebrew is the
  update mechanism.
