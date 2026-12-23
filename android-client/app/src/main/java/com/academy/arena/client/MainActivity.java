package com.academy.arena.client;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ApplicationInfo;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.text.InputType;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.view.inputmethod.InputMethodManager;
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
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;

/** Vỏ Android của game: mở client classic từ server trong WebView toàn màn hình. Mọi logic game vẫn ở server. */
public class MainActivity extends Activity {

    private static final String PREFS = "client";
    private static final String KEY_SERVER = "server";
    /** Có trong templates/index.html; dùng để nhận ra đúng server game trước khi mở. */
    private static final String GAME_MARKER = "classicRoot";
    private static final int CHECK_TIMEOUT_MS = 8000;

    private SharedPreferences prefs;
    private FrameLayout root;
    private WebView web;
    private String server;
    private String backScript;
    /** Tăng mỗi lần đổi màn; kết quả kiểm tra server về trễ của màn cũ sẽ bị bỏ qua. */
    private int screenSeq;
    private boolean exitDialogOpen;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
        root = new FrameLayout(this);
        root.setBackgroundColor(Color.rgb(7, 8, 15));
        setContentView(root);
        if ((getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
            WebView.setWebContentsDebuggingEnabled(true);
        }
        backScript = readAsset("back.js");
        server = prefs.getString(KEY_SERVER, null);
        if (server == null) {
            showServerForm(null);
        } else {
            connect(server);
        }
    }

    // ------------------------------------------------------------------ kết nối server

    private void connect(final String address) {
        final int seq = switchScreen();
        LinearLayout box = column();
        box.addView(text("Đang kết nối tới server…", 18, Color.WHITE));
        box.addView(text(address, 14, Color.LTGRAY));
        root.addView(box, fill());
        final String userAgent = WebSettings.getDefaultUserAgent(this);
        // Hỏi trang "/" trước: WebView tự chờ rất lâu khi gõ sai IP. Không gọi /api/** vì server sẽ tạo hồ sơ Khách mới.
        new Thread(new Runnable() {
            @Override
            public void run() {
                final String problem = checkServer(address, userAgent);
                runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        if (seq != screenSeq || isFinishing()) {
                            return;
                        }
                        if (problem != null) {
                            showError(address, problem);
                            return;
                        }
                        server = address;
                        prefs.edit().putString(KEY_SERVER, address).apply();
                        openGame();
                    }
                });
            }
        }, "server-check").start();
    }

    /** @return null nếu đúng là server game, ngược lại là lý do để hiện cho người chơi. */
    private static String checkServer(String address, String userAgent) {
        HttpURLConnection c = null;
        try {
            c = (HttpURLConnection) new URL(address + "/").openConnection();
            c.setConnectTimeout(CHECK_TIMEOUT_MS);
            c.setReadTimeout(CHECK_TIMEOUT_MS);
            c.setRequestProperty("User-Agent", userAgent);
            int code = c.getResponseCode();
            if (code != 200) {
                return "Server trả về lỗi " + code + ".";
            }
            if (!read(c.getInputStream()).contains(GAME_MARKER)) {
                return "Địa chỉ này có phản hồi nhưng không phải server của game.";
            }
            return null;
        } catch (IOException e) {
            return "Không kết nối được. Hãy kiểm tra server đang chạy, điện thoại cùng mạng với server và địa chỉ đã đúng.";
        } finally {
            if (c != null) {
                c.disconnect();
            }
        }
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
        web.loadUrl(server + "/");
        web.requestFocus();
        hideSystemBars();
    }

    private final class GameWebClient extends WebViewClient {

        @Override
        @SuppressWarnings("deprecation")
        public boolean shouldOverrideUrlLoading(WebView view, String url) {
            if (ServerAddress.sameServer(server, url)) {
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
                    showError(server, message);
                }
            }
        });
    }

    // ------------------------------------------------------------------ màn của vỏ app

    private void showServerForm(String current) {
        switchScreen();
        LinearLayout box = column();
        box.addView(text("Địa chỉ server", 22, Color.WHITE));
        box.addView(text("Ví dụ: 192.168.1.5 (server trong mạng nhà, cổng 8080) hoặc tên miền HTTPS", 14, Color.LTGRAY));
        final EditText input = new EditText(this);
        input.setSingleLine(true);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI);
        input.setTextColor(Color.WHITE);
        input.setHintTextColor(Color.GRAY);
        input.setHint("192.168.1.5");
        if (current != null) {
            input.setText(current);
        }
        box.addView(input, row());
        final TextView warn = text("", 14, Color.rgb(255, 140, 120));
        box.addView(button("Vào game", new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                String address = ServerAddress.normalize(input.getText().toString());
                if (address == null) {
                    warn.setText("Địa chỉ chưa đúng, bạn kiểm tra lại nhé.");
                    return;
                }
                InputMethodManager imm = (InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                imm.hideSoftInputFromWindow(input.getWindowToken(), 0);
                connect(address);
            }
        }), row());
        box.addView(warn);
        root.addView(box, fill());
    }

    private void showError(final String address, String message) {
        switchScreen();
        LinearLayout box = column();
        box.addView(text(message, 17, Color.WHITE));
        box.addView(text(address, 14, Color.LTGRAY));
        box.addView(button("Thử lại", new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                connect(address);
            }
        }), row());
        box.addView(button("Đổi server", new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showServerForm(address);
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
                .setNeutralButton("Đổi server", new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface d, int which) {
                        showServerForm(server);
                    }
                })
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
