#!/usr/bin/env bash
# Menyiapkan proyek iOS SIAPP LASMURA. Jalankan di Mac, dari akar repo.
set -euo pipefail
npm install
npm install @capacitor/ios@^6
[ -d ios ] || npx cap add ios

A=ios/App/App/AppDelegate.swift
S=ios/App/App/Base.lproj/Main.storyboard
P=ios/App/App/Info.plist

# Jembatan simpan file: web app tetap memanggil window.LasmuraAndroid, jadi Apps Script tidak perlu diubah.
if ! grep -q LasmuraViewController "$A"; then
cat >> "$A" <<'SWIFT'

import WebKit
import Photos

class LasmuraViewController: CAPBridgeViewController, WKScriptMessageHandler {
    override func capacitorDidLoad() {
        guard let controller = webView?.configuration.userContentController else { return }
        controller.add(self, name: "lasmura")
        let js = """
        window.LasmuraAndroid = {
          saveFile: function (name, mime, base64) {
            window.webkit.messageHandlers.lasmura.postMessage({action: 'save', name: name, mime: mime, data: base64});
          },
          refresh: function (url) {
            window.webkit.messageHandlers.lasmura.postMessage({action: 'refresh', url: url});
          }
        };
        """
        // forMainFrameOnly false: Apps Script menjalankan halaman di dalam iframe.
        controller.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: false))
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        let host = message.frameInfo.securityOrigin.host
        let trusted = host.isEmpty || host == "localhost" || host == "script.google.com" || host.hasSuffix(".googleusercontent.com")
        guard trusted, let body = message.body as? [String: Any], let action = body["action"] as? String else { return }

        if action == "refresh" {
            if let s = body["url"] as? String, s.hasPrefix("https://script.google.com/"), let url = URL(string: s) {
                webView?.load(URLRequest(url: url))
            } else {
                webView?.reload()
            }
            return
        }

        guard let base64 = body["data"] as? String,
              let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters),
              let mime = body["mime"] as? String, mime.hasPrefix("image/") else {
            show("Gagal menyimpan file")
            return
        }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                self.show("Izinkan akses Foto di Pengaturan")
                return
            }
            PHPhotoLibrary.shared().performChanges({
                PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
            }) { ok, _ in
                self.show(ok ? "Tersimpan di Foto" : "Gagal menyimpan file")
            }
        }
    }

    private func show(_ text: String) {
        DispatchQueue.main.async {
            let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
        }
    }
}
SWIFT
fi

sed -i.bak 's/customClass="CAPBridgeViewController" customModule="Capacitor"/customClass="LasmuraViewController" customModule="App" customModuleProvider="target"/' "$S" && rm "$S.bak"
grep -q LasmuraViewController "$S" || { echo "Storyboard gagal diubah"; exit 1; }

if ! grep -q NSPhotoLibraryAddUsageDescription "$P"; then
  node -e 'const f=require("fs"),p=process.argv[1];f.writeFileSync(p,f.readFileSync(p,"utf8").replace(/<\/dict>\s*<\/plist>/,"\t<key>NSPhotoLibraryAddUsageDescription</key>\n\t<string>Untuk menyimpan KTA ke Foto.</string>\n</dict>\n</plist>"))' "$P"
fi
# Izin simpan ke Foto (.addOnly) butuh minimal iOS 14.
sed -i.bak "s/platform :ios, '13.0'/platform :ios, '14.0'/" ios/App/Podfile && rm ios/App/Podfile.bak
J=ios/App/App.xcodeproj/project.pbxproj
sed -i.bak "s/IPHONEOS_DEPLOYMENT_TARGET = 13.0;/IPHONEOS_DEPLOYMENT_TARGET = 14.0;/" "$J" && rm "$J.bak"
npx cap sync ios
echo "Selesai. Buka dengan: npx cap open ios"
