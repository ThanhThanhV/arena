package android.webkit;

/** Chỉ dùng lúc biên dịch (android.jar API 23 chưa có lớp này). Không đóng vào APK: máy Android 8+ dùng lớp thật. */
public abstract class RenderProcessGoneDetail {
    public abstract boolean didCrash();
}
