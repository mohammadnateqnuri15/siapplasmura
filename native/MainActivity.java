package id.lasmura.pengurus;

import android.content.ContentResolver;
import android.content.ContentValues;
import android.net.Uri;
import android.os.Bundle;
import android.provider.MediaStore;
import android.util.Base64;
import android.webkit.WebView;
import android.webkit.JavascriptInterface;
import android.widget.Toast;
import androidx.activity.OnBackPressedCallback;
import com.getcapacitor.BridgeActivity;
import java.io.OutputStream;

public class MainActivity extends BridgeActivity {
  @Override
  public void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);
    getBridge().getWebView().addJavascriptInterface(new Saver(), "LasmuraAndroid");

    // Tombol Kembali: mundur di dalam aplikasi, lalu ke Beranda; tidak pernah menutup aplikasi.
    getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
      @Override
      public void handleOnBackPressed() {
        WebView w = getBridge().getWebView();
        String url = w.getUrl();
        String home = getBridge().getServerUrl();
        if (w.canGoBack()) w.goBack();
        else if (home != null && (url == null || !url.contains("page=home"))) w.loadUrl(home);
        else Toast.makeText(MainActivity.this, "Anda sudah di Beranda", Toast.LENGTH_SHORT).show();
      }
    });
  }

  private class Saver {
    // Muat ulang manual: buka lagi alamat web app (hanya host Google Apps Script). Cache tidak dikosongkan agar aset statis Google tetap cepat.
    @JavascriptInterface
    public void refresh(final String url) {
      runOnUiThread(() -> {
        WebView w = getBridge().getWebView();
        if (url != null && url.startsWith("https://script.google.com/")) w.loadUrl(url); else w.reload();
      });
    }

    @JavascriptInterface
    public void saveFile(String name, String mime, String base64) {
      String msg;
      try {
        byte[] data = Base64.decode(base64, Base64.DEFAULT);
        boolean img = mime != null && mime.startsWith("image/");
        ContentValues v = new ContentValues();
        v.put(MediaStore.MediaColumns.DISPLAY_NAME, name.replaceAll("[^A-Za-z0-9._-]", "_"));
        v.put(MediaStore.MediaColumns.MIME_TYPE, mime);
        v.put(MediaStore.MediaColumns.RELATIVE_PATH, img ? "Pictures/LASMURA" : "Download/LASMURA");
        ContentResolver r = getContentResolver();
        Uri base = img ? MediaStore.Images.Media.EXTERNAL_CONTENT_URI : MediaStore.Downloads.EXTERNAL_CONTENT_URI;
        Uri u = r.insert(base, v);
        if (u == null) throw new Exception("insert gagal");
        try (OutputStream o = r.openOutputStream(u)) { o.write(data); }
        msg = img ? "Tersimpan di Galeri (Pictures/LASMURA)" : "Tersimpan di Download/LASMURA";
      } catch (Exception e) {
        msg = "Gagal menyimpan file";
      }
      final String t = msg;
      runOnUiThread(() -> Toast.makeText(MainActivity.this, t, Toast.LENGTH_LONG).show());
    }
  }
}
