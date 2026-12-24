package com.academy.arena.client;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.pm.ApplicationInfo;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.webkit.CookieManager;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

/** Vỏ Android của game: mở client classic từ server trong WebView toàn màn hình. Mọi logic game vẫn ở server. */
public class MainActivity extends Activity {

    /** Địa chỉ game, dạng https://host không có dấu / cuối. Đổi địa chỉ thì build lại APK. */
    private static final String SERVER = "https://arena-academy.ap.vn";
    /** Có trong templates/index.html; dùng để nhận ra đúng server game trước khi mở. */
    private static final String GAME_MARKER = "classicRoot";
    private static final int CHECK_TIMEOUT_MS = 8000;
    private static final int LIST_TIMEOUT_MS = 30000;
    private static final long SPARE_BYTES = 100L << 20;

    private FrameLayout root;
    private WebView web;
    private String backScript;
    /** Tài nguyên có trong máy; nạp ở luồng kiểm tra server. */
    private volatile LocalPack pack;
    private PackStore.Download download;
    /** Tăng mỗi lần đổi màn; kết quả kiểm tra server về trễ của màn cũ sẽ bị bỏ qua. */
    private int screenSeq;
    private boolean exitDialogOpen;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        root = new FrameLayout(this);
        root.setBackgroundColor(Color.rgb(7, 8, 15));
        setContentView(root);
        if ((getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
            WebView.setWebContentsDebuggingEnabled(true);
        }
        backScript = readAsset("back.js");
        connect();
    }

    // ------------------------------------------------------------------ kết nối server

    private void connect() {
        final int seq = switchScreen();
        LinearLayout box = column();
        final TextView status = text("Đang kết nối tới server…", 18, Color.WHITE);
        box.addView(status);
        root.addView(box, fill());
        final String userAgent = WebSettings.getDefaultUserAgent(this);
        // Hỏi trang "/" trước: WebView tự chờ rất lâu khi server không trả lời. Không gọi /api/** vì server sẽ tạo hồ sơ Khách mới.
        new Thread(new Runnable() {
            @Override
            public void run() {
                final String problem = checkServer(userAgent);
                if (problem == null) {
                    runOnUiThread(new Runnable() {
                        @Override
                        public void run() {
                            status.setText("Đang kiểm tra bản cập nhật…");
                        }
                    });
                }
                final List<PackStore.Item> missing = problem == null
                        ? checkUpdate(userAgent) : Collections.<PackStore.Item>emptyList();
                runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        if (seq != screenSeq || isFinishing()) {
                            return;
                        }
                        if (problem != null) {
                            showError(problem);
                            return;
                        }
                        if (missing.isEmpty()) {
                            openGame();
                        } else {
                            showUpdate(userAgent, missing);
                        }
                    }
                });
            }
        }, "server-check").start();
    }

    /** @return null nếu đúng là server game, ngược lại là lý do để hiện cho người chơi. */
    private static String checkServer(String userAgent) {
        HttpURLConnection c = null;
        try {
            c = (HttpURLConnection) new URL(SERVER + "/").openConnection();
            c.setConnectTimeout(CHECK_TIMEOUT_MS);
            c.setReadTimeout(CHECK_TIMEOUT_MS);
            c.setRequestProperty("User-Agent", userAgent);
            int code = c.getResponseCode();
            if (code >= 500) {
                return "Server đang tắt hoặc bảo trì, bạn thử lại sau ít phút nhé.";
            }
            if (code != 200) {
                return "Server trả về lỗi " + code + ".";
            }
            if (!read(c.getInputStream()).contains(GAME_MARKER)) {
                return "Server trả lời không đúng. Nếu đang dùng Wi-Fi công cộng, bạn hãy đăng nhập Wi-Fi trước.";
            }
            return null;
        } catch (IOException e) {
            return "Không kết nối được. Bạn kiểm tra mạng của điện thoại rồi thử lại nhé.";
        } finally {
            if (c != null) {
                c.disconnect();
            }
        }
    }

    /** So tài nguyên trong máy với server. @return các file cần tải; không so được thì rỗng, vẫn vào game được. */
    private List<PackStore.Item> checkUpdate(String userAgent) {
        LocalPack p = pack == null ? new LocalPack(getAssets(), new File(getFilesDir(), "pack")) : pack;
        List<PackStore.Item> missing = Collections.emptyList();
        HttpURLConnection c = null;
        try {
            if (!p.empty) {
                p.store.plan(null);
                c = (HttpURLConnection) new URL(SERVER + LocalPack.SERVER_LIST).openConnection();
                c.setConnectTimeout(CHECK_TIMEOUT_MS);
                c.setReadTimeout(LIST_TIMEOUT_MS);
                c.setRequestProperty("User-Agent", userAgent);
                if (c.getResponseCode() == 200) {
                    missing = p.store.plan(PackStore.read(c.getInputStream()));
                }
            }
        } catch (IOException ignored) {
            // Giữ kết quả plan(null): dùng tài nguyên gốc đang có, phần còn lại WebView tải từ server
        } finally {
            if (c != null) {
                c.disconnect();
            }
        }
        pack = p;
        return missing;
    }

    private void showUpdate(final String userAgent, final List<PackStore.Item> items) {
        final int seq = switchScreen();
        final PackStore.Download d = new PackStore.Download(items);
        download = d;
        LinearLayout box = column();
        box.addView(text("Đang tải bản cập nhật", 20, Color.WHITE));
        final ProgressBar bar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        bar.setMax(1000);
        box.addView(bar, row());
        final TextView detail = text("", 14, Color.LTGRAY);
        box.addView(detail);
        box.addView(text("Chỉ tải một lần, lần sau vào thẳng game.", 13, Color.GRAY));
        box.addView(button("Vào game luôn, tải sau", enterGame()), row());
        root.addView(box, fill());

        root.post(new Runnable() {
            @Override
            public void run() {
                if (seq != screenSeq) {
                    return;
                }
                long done = Math.min(d.totalBytes, Math.max(0, d.doneBytes.get()));
                bar.setProgress(d.totalBytes == 0 ? 0 : (int) (done * 1000 / d.totalBytes));
                detail.setText(megabytes(done) + " / " + megabytes(d.totalBytes) + " MB");
                root.postDelayed(this, 150);
            }
        });
        final PackStore store = pack.store;
        new Thread(new Runnable() {
            @Override
            public void run() {
                String problem;
                try {
                    if (store.freeBytes() < d.totalBytes + SPARE_BYTES) {
                        problem = "Điện thoại không đủ chỗ trống. Bản cập nhật cần " + megabytes(d.totalBytes + SPARE_BYTES) + " MB.";
                    } else {
                        int left = store.download(SERVER, userAgent, d);
                        problem = left == 0 ? null : "Mạng bị ngắt, còn " + left + " file chưa tải. Phần đã tải vẫn được giữ.";
                    }
                } catch (IOException e) {
                    problem = "Không lưu được bản cập nhật vào điện thoại.";
                }
                final String result = problem;
                runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        if (seq != screenSeq || isFinishing()) {
                            return;
                        }
                        if (result == null) {
                            openGame();
                        } else {
                            showUpdateProblem(result);
                        }
                    }
                });
            }
        }, "pack-update").start();
    }

    private void showUpdateProblem(String message) {
        switchScreen();
        LinearLayout box = column();
        box.addView(text(message, 17, Color.WHITE));
        box.addView(button("Tải tiếp", new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                connect();
            }
        }), row());
        box.addView(button("Vào game luôn, tải sau", enterGame()), row());
        root.addView(box, fill());
    }

    private View.OnClickListener enterGame() {
        return new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                openGame();
            }
        };
    }

    private static String megabytes(long bytes) {
        return String.format(new Locale("vi"), "%.1f", bytes / 1048576.0);
    }

    // ------------------------------------------------------------------ game trong WebView

    private void openGame() {
        switchScreen();
        web = new WebView(this);
        web.setBackgroundColor(Color.rgb(7, 8, 15));
        web.setOverScrollMode(View.OVER_SCROLL_NEVER);
        web.setVerticalScrollBarEnabled(false);
        web.setHorizontalScrollBarEnabled(false);
        // Giữ lâu không hiện menu chọn chữ/ảnh của trình duyệt; ô nhập liệu vẫn dán được.
        web.setHapticFeedbackEnabled(false);
        web.setOnLongClickListener(new View.OnLongClickListener() {
            @Override
            public boolean onLongClick(View v) {
                return web == null || web.getHitTestResult().getType() != WebView.HitTestResult.EDIT_TEXT_TYPE;
            }
        });

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setTextZoom(100); // cỡ chữ hệ thống lớn sẽ làm vỡ bố cục 720×1280
        s.setSupportZoom(false);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        CookieManager.getInstance().setAcceptCookie(true);

        web.setWebChromeClient(new WebChromeClient());
        web.setWebViewClient(new GameWebClient());
        root.addView(web, fill());
        web.loadUrl(SERVER + "/");
        web.requestFocus();
        hideSystemBars();
    }

    private final class GameWebClient extends WebViewClient {

        @Override
        public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest request) {
            LocalPack p = pack;
            return p == null ? null : p.open(SERVER, request);
        }

        @Override
        @SuppressWarnings("deprecation")
        public boolean shouldOverrideUrlLoading(WebView view, String url) {
            if (ServerAddress.sameServer(SERVER, url)) {
                return false;
            }
            // Liên kết ra ngoài mở bằng trình duyệt của máy, không để trang lạ chạy trong app.
            if (url.startsWith("http://") || url.startsWith("https://")) {
                try {
                    startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
                } catch (ActivityNotFoundException ignored) {
                    // Máy không có trình duyệt: bỏ qua
                }
            }
            return true;
        }

        @Override
        public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
            if (view == web && request.isForMainFrame()) {
                failLater("Mất kết nối tới server.");
            }
        }

        @Override
        public void onReceivedHttpError(WebView view, WebResourceRequest request, WebResourceResponse response) {
            if (view == web && request.isForMainFrame()) {
                failLater("Server trả về lỗi " + response.getStatusCode() + ".");
            }
        }

        /** Android 8+: tiến trình vẽ bị hệ thống tắt (thường do thiếu RAM). Không xử lý thì cả app văng theo. */
        public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
            if (view == web) {
                failLater("Game vừa bị dừng, thường do điện thoại thiếu bộ nhớ. Hãy đóng bớt ứng dụng khác rồi vào lại.");
            }
            return true;
        }
    }

    /** Đổi màn sau khi callback của WebView đã xong, vì đổi màn sẽ hủy chính WebView đó. */
    private void failLater(final String message) {
        final int seq = screenSeq;
        root.post(new Runnable() {
            @Override
            public void run() {
                if (seq == screenSeq && !isFinishing()) {
                    showError(message);
                }
            }
        });
    }

    // ------------------------------------------------------------------ màn của vỏ app

    private void showError(String message) {
        switchScreen();
        LinearLayout box = column();
        box.addView(text(message, 17, Color.WHITE));
        box.addView(button("Thử lại", new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                connect();
            }
        }), row());
        root.addView(box, fill());
    }

    private void askExit() {
        if (exitDialogOpen || isFinishing()) {
            return;
        }
        exitDialogOpen = true;
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setMessage("Bạn muốn thoát game?")
                .setPositiveButton("Thoát", new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface d, int which) {
                        finish();
                    }
                })
                .setNegativeButton("Ở lại", null)
                .create();
        dialog.setOnDismissListener(new DialogInterface.OnDismissListener() {
            @Override
            public void onDismiss(DialogInterface d) {
                exitDialogOpen = false;
                hideSystemBars();
            }
        });
        dialog.show();
    }

    // ------------------------------------------------------------------ vòng đời

    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() {
        if (web == null) {
            finish();
            return;
        }
        final WebView target = web;
        target.evaluateJavascript(backScript, new ValueCallback<String>() {
            @Override
            public void onReceiveValue(String result) {
                if (target == web && !"\"handled\"".equals(result)) {
                    askExit();
                }
            }
        });
    }

    @Override
    protected void onPause() {
        if (web != null) {
            web.onPause(); // trang nhận visibilitychange → audio.js tự tắt nhạc
        }
        CookieManager.getInstance().flush(); // giữ phiên đăng nhập nếu app bị hệ thống tắt
        super.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (web != null) {
            web.onResume();
        }
        hideSystemBars();
    }

    @Override
    protected void onDestroy() {
        switchScreen();
        super.onDestroy();
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) {
            hideSystemBars();
        }
    }

    @SuppressWarnings("deprecation")
    private void hideSystemBars() {
        getWindow().getDecorView().setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                        | View.SYSTEM_UI_FLAG_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                        | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }

    // ------------------------------------------------------------------ tiện ích

    /** Dọn màn hiện tại (hủy hẳn WebView để trả RAM) và trả về số thứ tự của màn mới. */
    private int switchScreen() {
        if (download != null) {
            download.cancelled = true; // đã xong thì không ảnh hưởng gì
            download = null;
        }
        root.removeAllViews();
        if (web != null) {
            WebView old = web;
            web = null;
            old.destroy();
        }
        return ++screenSeq;
    }

    private LinearLayout column() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        int pad = dp(28);
        box.setPadding(pad, pad, pad, pad);
        return box;
    }

    private TextView text(String value, int sp, int color) {
        TextView t = new TextView(this);
        t.setText(value);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp);
        t.setTextColor(color);
        t.setGravity(Gravity.CENTER);
        t.setPadding(0, dp(6), 0, dp(6));
        return t;
    }

    private Button button(String label, View.OnClickListener onClick) {
        Button b = new Button(this);
        b.setText(label);
        b.setAllCaps(false);
        b.setOnClickListener(onClick);
        return b;
    }

    private LinearLayout.LayoutParams row() {
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(dp(280), ViewGroup.LayoutParams.WRAP_CONTENT);
        p.topMargin = dp(10);
        return p;
    }

    private static FrameLayout.LayoutParams fill() {
        return new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    private String readAsset(String name) {
        try {
            return read(getAssets().open(name));
        } catch (IOException e) {
            throw new IllegalStateException("Thiếu file trong APK: " + name, e);
        }
    }

    private static String read(InputStream in) throws IOException {
        try {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int n;
            while ((n = in.read(buf)) > 0) {
                out.write(buf, 0, n);
            }
            return out.toString("UTF-8");
        } finally {
            in.close();
        }
    }
}
