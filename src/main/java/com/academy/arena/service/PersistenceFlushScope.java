package com.academy.arena.service;

import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.hibernate.FlushMode;
import org.hibernate.Session;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.function.Supplier;

/**
 * PERF-2: chạy một khối chủ yếu-đọc (dựng đội hình, tính lực chiến...) với Hibernate FlushMode.MANUAL.
 *
 * <p>Mặc định (AUTO) mỗi câu truy vấn trong transaction sẽ auto-flush, tức là dirty-check TOÀN BỘ entity đang
 * quản lý trong persistence context. Khi một request dựng đội hình cho nhiều người chơi (Đấu Trường, Bảng Xếp
 * Hạng, Bạn Bè...), số entity tăng lên hàng nghìn và mỗi truy vấn sau lại quét lại tất cả → chi phí O(n²)
 * (đo bằng JFR: ~50% CPU của GET /api/original/arena nằm trong dirty-check của Hibernate).</p>
 *
 * <p>Cách dùng an toàn: flush các thay đổi đang chờ đúng 1 lần trước khi vào khối, trong khối không auto-flush,
 * sau khối khôi phục FlushMode cũ. Thay đổi phát sinh bên trong khối vẫn được ghi khi transaction commit
 * (insert dùng IDENTITY vẫn chạy ngay). Không có transaction / transaction read-only / đã MANUAL → chạy thẳng.</p>
 */
@Component
public class PersistenceFlushScope {

    @PersistenceContext
    private EntityManager entityManager;

    public <T> T readMostly(Supplier<T> work) {
        if (entityManager == null
                || !TransactionSynchronizationManager.isActualTransactionActive()
                || TransactionSynchronizationManager.isCurrentTransactionReadOnly()) {
            return work.get();
        }
        Session session;
        try {
            session = entityManager.unwrap(Session.class);
        } catch (RuntimeException ex) {
            return work.get();
        }
        FlushMode previous = session.getHibernateFlushMode();
        if (previous == FlushMode.MANUAL) {
            return work.get();
        }
        session.flush();
        session.setHibernateFlushMode(FlushMode.MANUAL);
        try {
            return work.get();
        } finally {
            session.setHibernateFlushMode(previous);
        }
    }

    /** Tiện ích cho phần code không có {@link PersistenceFlushScope} (unit test dựng service bằng tay). */
    public static <T> T readMostly(PersistenceFlushScope scope, Supplier<T> work) {
        return scope == null ? work.get() : scope.readMostly(work);
    }
}
