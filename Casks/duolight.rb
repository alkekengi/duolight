cask "duolight" do
  version "0.1.0"
  sha256 "318a4b7d20e880df9ab74d22276db0cc1588936e382b028ee612adfaa588d7d0"

  url "https://github.com/owanesh/duolight/releases/download/v#{version}/DuoLight-#{version}.zip"
  name "DuoLight"
  desc "Switch a single app between light and dark"
  homepage "https://github.com/owanesh/duolight"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "DuoLight.app"

  uninstall quit: "local.duolight.app"

  zap trash: "~/Library/Preferences/local.duolight.app.plist"

  caveats <<~EOS
    DuoLight is not notarized by Apple, so macOS blocks it the first time.
    Open it once, then choose Open Anyway in:
      System Settings > Privacy & Security

    Then turn it on in:
      System Settings > Privacy & Security > Accessibility
    macOS asks for this again after every update. If DuoLight is already in
    the list, remove it with the minus button first.
  EOS
end
