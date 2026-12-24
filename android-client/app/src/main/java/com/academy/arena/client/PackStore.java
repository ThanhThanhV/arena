package com.academy.arena.client;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.io.Writer;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URISyntaxException;
import java.net.URL;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicLong;
import java.util.zip.CRC32;

/**
 * Tài nguyên có trong máy: phần đóng sẵn trong APK và phần tải thêm về bộ nhớ của app. Đối chiếu CRC với danh sách của
 * server để biết file nào dùng được, file nào phải tải. Không dùng lớp Android nào để chạy thử được bằng Java thường.
 */
final class PackStore {

    /** Tài nguyên gốc của game: khi không lấy được danh sách của server thì vẫn tin bản trong máy. */
    private static final String FIXED = "/classic-game/";
    private static final String UI = "/assets/hvbv-pack/";
    private static final int THREADS = 6;
    private static final int TRIES = 3;
    private static final int TIMEOUT_MS = 15000;

    static final class Item {
        final String path;
        final String crc;
        final long size;

        Item(String path, String crc, long size) {
            this.path = path;
            this.crc = crc;
            this.size = size;
        }
    }

    /** Một lượt tải; giao diện đọc tiến độ từ đây. */
    static final class Download {
        final List<Item> items;
        final long totalBytes;
        final AtomicLong doneBytes = new AtomicLong();
        volatile boolean cancelled;
        private final AtomicInteger next = new AtomicInteger();
        private final AtomicInteger failed = new AtomicInteger();

        Download(List<Item> items) {
            this.items = items;
            long sum = 0;
            for (Item i : items) {
                sum += i.size;
            }
            totalBytes = sum;
        }
    }

    private final Map<String, String> bundled;
    private final Set<String> bundledDirs = new HashSet<String>();
    private final File root;
    private final File journal;
    private final File temp;
    /** Đường dẫn → CRC của file đã tải xong. */
    private final Map<String, String> saved = new HashMap<String, String>();
    private volatile Set<String> fromApk = Collections.emptySet();
    /** WebView đọc từ luồng khác trong lúc còn đang tải. */
    private final Map<String, File> fromDisk = new ConcurrentHashMap<String, File>();

    PackStore(Map<String, String> bundled, File root) {
        this.bundled = bundled;
        this.root = root;
        journal = new File(root, "files.txt");
        temp = new File(root, "tmp");
        for (String path : bundled.keySet()) {
            bundledDirs.add(dir(path));
        }
        if (journal.isFile()) {
            try {
                for (Item i : read(new FileInputStream(journal))) {
                    saved.put(i.path, i.crc);
                }
            } catch (IOException e) {
                saved.clear();
            }
        }
    }

    boolean inApk(String path) {
        return fromApk.contains(path);
    }

    /** @return file đã tải về, hoặc null. */
    File onDisk(String path) {
        return fromDisk.get(path);
    }

    /**
     * Chọn nguồn cho từng file và dọn file tải về không còn dùng.
     *
     * @param list danh sách của server; null nếu không lấy được, khi đó dùng tạm tài nguyên gốc đang có
     * @return các file cần tải
     */
    synchronized List<Item> plan(List<Item> list) throws IOException {
        List<Item> missing = new ArrayList<Item>();
        Set<String> apk = new HashSet<String>();
        Map<String, File> disk = new HashMap<String, File>();
        if (list == null) {
            for (String path : saved.keySet()) {
                File f = file(path);
                if (path.startsWith(FIXED) && f.isFile()) {
                    disk.put(path, f);
                }
            }
            for (String path : bundled.keySet()) {
                if (path.startsWith(FIXED) && !disk.containsKey(path)) {
                    apk.add(path);
                }
            }
        } else {
            boolean hasFixed = false;
            Map<String, String> keep = new HashMap<String, String>();
            for (Item i : list) {
                hasFixed |= i.path.startsWith(FIXED);
                if (i.crc.equals(bundled.get(i.path))) {
                    apk.add(i.path);
                    continue;
                }
                if (!wanted(i.path)) {
                    continue;
                }
                File f = file(i.path);
                if (i.crc.equals(saved.get(i.path)) && f.length() == i.size && f.isFile()) {
                    disk.put(i.path, f);
                    keep.put(i.path, i.crc);
                } else {
                    missing.add(i);
                }
            }
            if (!hasFixed) { // server không khai báo thư mục game gốc
                for (String path : bundled.keySet()) {
                    if (path.startsWith(FIXED)) {
                        apk.add(path);
                    }
                }
            }
            for (String path : saved.keySet()) {
                if (!keep.containsKey(path)) {
                    file(path).delete();
                }
            }
            saved.clear();
            saved.putAll(keep);
            writeJournal();
        }
        File[] leftovers = temp.listFiles();
        if (leftovers != null) {
            for (File f : leftovers) {
                f.delete();
            }
        }
        fromApk = apk;
        fromDisk.clear();
        fromDisk.putAll(disk);
        return missing;
    }

    /** Chỉ tải thứ client có dùng: thư mục đã có trong APK và bộ giao diện. Thứ khác để game tự tải khi cần. */
    private boolean wanted(String path) {
        return !path.contains("..") && !bundled.isEmpty() && (path.startsWith(UI) || bundledDirs.contains(dir(path)));
    }

    long freeBytes() {
        root.mkdirs();
        return root.getUsableSpace();
    }

    /** Chạy tới khi xong, bị hủy hoặc mất mạng. @return số file chưa tải được */
    int download(final String server, final String userAgent, final Download d) throws IOException {
        temp.mkdirs();
        if (!temp.isDirectory()) {
            throw new IOException("Không tạo được thư mục lưu trong máy.");
        }
        final AtomicInteger saveCount = new AtomicInteger();
        List<Thread> workers = new ArrayList<Thread>();
        for (int t = 0; t < THREADS; t++) {
            Thread w = new Thread(new Runnable() {
                @Override
                public void run() {
                    int k;
                    while (!d.cancelled && d.failed.get() < THREADS && (k = d.next.getAndIncrement()) < d.items.size()) {
                        if (fetch(server, userAgent, d, d.items.get(k), k)) {
                            saveCount.incrementAndGet();
                        } else {
                            d.failed.incrementAndGet(); // vài file hỏng liền là mất mạng: dừng, không thử hết cả nghìn file
                        }
                    }
                }
            }, "pack-" + t);
            w.start();
            workers.add(w);
        }
        for (Thread w : workers) {
            try {
                w.join();
            } catch (InterruptedException e) {
                d.cancelled = true;
                Thread.currentThread().interrupt();
            }
        }
        return d.items.size() - saveCount.get();
    }

    private boolean fetch(String server, String userAgent, Download d, Item item, int k) {
        File part = new File(temp, System.identityHashCode(d) + "-" + k);
        for (int attempt = 0; attempt < TRIES && !d.cancelled; attempt++) {
            long got = 0;
            HttpURLConnection c = null;
            try {
                // Kèm CRC trên đường dẫn để không dính bản cũ ở bộ nhớ đệm giữa đường
                String encoded = new URI(null, null, item.path, null).toASCIIString();
                c = (HttpURLConnection) new URL(server + encoded + "?c=" + item.crc).openConnection();
                c.setConnectTimeout(TIMEOUT_MS);
                c.setReadTimeout(TIMEOUT_MS);
                c.setRequestProperty("User-Agent", userAgent);
                if (c.getResponseCode() != 200) {
                    throw new IOException("HTTP " + c.getResponseCode());
                }
                CRC32 crc = new CRC32();
                InputStream in = c.getInputStream();
                FileOutputStream out = new FileOutputStream(part);
                try {
                    byte[] buf = new byte[32768];
                    int n;
                    while ((n = in.read(buf)) > 0) {
                        if (d.cancelled) {
                            throw new IOException("Đã dừng");
                        }
                        out.write(buf, 0, n);
                        crc.update(buf, 0, n);
                        got += n;
                        d.doneBytes.addAndGet(n);
                    }
                } finally {
                    out.close();
                    in.close();
                }
                if (!Long.toHexString(crc.getValue()).equals(item.crc)) {
                    throw new IOException("File không khớp");
                }
                return keep(d, item, part);
            } catch (IOException e) {
                d.doneBytes.addAndGet(-got);
                part.delete();
            } catch (URISyntaxException e) {
                return false;
            } finally {
                if (c != null) {
                    c.disconnect();
                }
            }
        }
        return false;
    }

    /** Ghi vào sổ ngay khi xong từng file: thoát giữa chừng thì lần sau tải tiếp phần còn lại. */
    private synchronized boolean keep(Download d, Item item, File part) throws IOException {
        if (d.cancelled) {
            part.delete();
            return false;
        }
        File target = file(item.path);
        target.getParentFile().mkdirs();
        target.delete();
        if (!part.renameTo(target)) {
            throw new IOException("Không lưu được " + item.path);
        }
        Writer w = new OutputStreamWriter(new FileOutputStream(journal, true), "UTF-8");
        try {
            w.write(item.crc + " " + item.size + " " + item.path + "\n");
        } finally {
            w.close();
        }
        saved.put(item.path, item.crc);
        fromDisk.put(item.path, target);
        return true;
    }

    private void writeJournal() throws IOException {
        root.mkdirs();
        File next = new File(root, "files.new");
        Writer w = new OutputStreamWriter(new FileOutputStream(next), "UTF-8");
        try {
            for (Map.Entry<String, String> e : saved.entrySet()) {
                w.write(e.getValue() + " " + file(e.getKey()).length() + " " + e.getKey() + "\n");
            }
        } finally {
            w.close();
        }
        journal.delete();
        if (!next.renameTo(journal)) {
            throw new IOException("Không ghi được danh sách tài nguyên.");
        }
    }

    private File file(String path) {
        return new File(root, path);
    }

    private static String dir(String path) {
        return path.substring(0, path.lastIndexOf('/'));
    }

    /** Mỗi dòng: CRC32 dạng hex, cỡ file, đường dẫn. */
    static List<Item> read(InputStream in) throws IOException {
        List<Item> out = new ArrayList<Item>();
        try {
            BufferedReader r = new BufferedReader(new InputStreamReader(in, "UTF-8"));
            String line;
            while ((line = r.readLine()) != null) {
                String[] p = line.split(" ", 3);
                if (p.length != 3 || !p[2].startsWith("/")) {
                    continue; // dòng ghi dở lúc app bị tắt
                }
                try {
                    out.add(new Item(p[2], p[0], Long.parseLong(p[1])));
                } catch (NumberFormatException ignored) {
                    // như trên
                }
            }
        } finally {
            in.close();
        }
        return out;
    }
}
