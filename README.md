<p align="center"><img src="assets/icon.png" width="128" alt="Simpla MD icon"></p>

# Simpla MD

[Українською](README.uk.md)

A small Markdown viewer for macOS 14+ with a Quick Look extension: press Space on a `.md` file in Finder
and see it rendered. The interface is in Ukrainian.

- Tables, task lists, footnotes, heading links, local images, light and dark themes
- **Копіювати** copies the whole document with formatting (HTML, RTF and plain text)
- **Копіювати як MD** copies the Markdown source
- Both buttons are in the app window and in the Quick Look preview
- The window updates when the file changes on disk
- Quick Look also shows `.toml`, `.yaml`, `.jsonl`, `.conf`, `.env`, `Dockerfile` and similar files as plain text

## Install

1. Download `SimplaMD.zip` from the [latest release](../../releases/latest) and unzip it.
2. Move **Simpla MD.app** to the **Applications** folder.
3. Open it once, so macOS registers the Quick Look extension. You can cancel the file dialog and quit.

The app is signed with Developer ID and notarized by Apple. It runs on Apple Silicon and Intel Macs.

## Turn on Quick Look

Select a `.md` file in Finder and press Space. If it is not rendered:

1. Open **System Settings → General → Login Items & Extensions**, find **Quick Look** under Extensions
   and turn on **Simpla MD**. On macOS 14 this is under **Privacy & Security → Extensions → Quick Look**.
2. Turn off other Markdown previewers there (MarkEdit, QLMarkdown and so on). macOS has no way to set
   a priority between them, so another one may be used instead.
3. Restart Quick Look and Finder:

   ```sh
   qlmanage -r && killall Finder
   ```

To check that the extension is registered:

```sh
pluginkit -m -v -i app.simpla.md.quicklook
```

## Open .md files in Simpla MD by default

In the app menu choose **Simpla MD → Відкривати .md у Simpla MD за замовчуванням**. Or in Finder: select a `.md` file,
press ⌘I, pick Simpla MD under **Open with** and click **Change All…**.

## Uninstall

Move **Simpla MD.app** to the Trash. The extension goes with it.

## Privacy

JavaScript is disabled in rendered documents. Quick Look never loads images from the network; the app window does.
To show images stored next to a document, the extension has read-only access to your files,
and the page itself can only receive images.

## Build

Requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
./scripts/install.sh                               # build and install to /Applications
DEVELOPMENT_TEAM=<team ID> ./scripts/release.sh    # signed and notarized SimplaMD.zip
xcodegen && xcodebuild -project SimplaMD.xcodeproj -scheme SimplaMD test
```

`install.sh` signs with `CODE_SIGN_IDENTITY`, else the first signing certificate in the keychain, else ad-hoc.

- `Shared/`: Markdown renderer (cmark-gfm to HTML), web view, buttons, clipboard
- `App/`: the app
- `QuickLook/`: the Quick Look extension
- `project.yml`: project definition. To preview another unknown text extension, add it to
  `app.simpla.md.text-file` there

Third-party licenses: [App/ThirdPartyLicenses.txt](App/ThirdPartyLicenses.txt).
