cask "set-me-free" do
  version "0.2.2"
  sha256 "b1610ea603ec64a2cf554d8c403080461ce198908023aef140017e16e98635e0"

  url "https://github.com/112books/set-me-free/releases/download/v#{version}/SetMeFree-#{version}.zip"
  name "Set Me Free"
  desc "Menu bar RAM monitor with safe memory purge and app quitting"
  homepage "https://github.com/112books/set-me-free"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sonoma"
  depends_on arch: :arm64

  app "SetMeFree.app"

  caveats <<~EOS
    Set Me Free is signed ad hoc, without an Apple Developer certificate, so macOS
    blocks it the first time it starts. Allow it once with:

      xattr -dr com.apple.quarantine /Applications/SetMeFree.app

    or open System Settings → Privacy & Security and choose "Open Anyway".

    Update:    brew upgrade --cask set-me-free
    Uninstall: brew uninstall --cask set-me-free
  EOS

  zap trash: [
    "~/Library/Preferences/local.setmefree.plist",
  ]
end
