# Kế hoạch rà từng tướng 5 sao

> Chủ dự án yêu cầu 2026-12-24. Thứ tự: Hỗn Loạn → Ma Ám → Thần Minh → Khoa Học → Ma Pháp → Chiến Đấu. Chỉ rà tướng 5 sao. Làm tới đâu sửa tới đó, gần hết phiên thì dừng và ghi lại ở đây.

## Mỗi tướng kiểm tra
1. **Số liệu:** script, mô tả và trị số mọi cấp.
2. **Cơ chế:** mục tiêu, tỉ lệ có chịu kháng khống không, thời hạn, cộng dồn, nội tại, Vũ Khí Độc Quyền.
3. **Tài nguyên FE:** Spine, hiệu ứng chiêu, cắt cảnh, icon, skin.
4. **Xem trận trên trình duyệt:** động tác, hiệu ứng trúng đòn, buff nằm đúng chỗ, tên buff, chữ nổi.

## Tiến độ (v276)
| Đợt | Hệ | Tướng | Bước 1–3 | Bước 4 |
|---|---|---|---|---|
| 1 | Hỗn Loạn | Yhwach, DIO, Rimuru, Kaguya | xong | xong |
| 2 | Ma Ám | Songoku, Hades, Beerus, Sesshomaru, Diablo, Iori, Asta, Meliodas, Kuroki Gai, Ainz, Orochi, Gojo, Menethil, Sasuke, Homura, Inori, Bayonetta | xong | xong |
| 3 | Thần Minh | Gioanna, Ishtar, Tohka, Luffy, Gilgamesh, Kurumi, Mikoto, Lelouch, Valkyrie, Saber, Thor, Asuka, Belldandy, Athena, Madoka, Orihime | xong | xong |
| 4 | Khoa Học | Mikasa, Levi, Saitama, Angemon, Angewomon, Maple, Miku, Rei | xong | xong |
| 5 | Ma Pháp | Ichigo, Tanjiro, Marisa, Shana, Esdese, Titania, Jotaro, Illya, Rem | xong | xong |
| 6 | Chiến Đấu | Akame, Kenshiro, BLACK, Krato, Asuna, Kirito, Kakashi, Hiei, Akuma, Tsunade | xong | xong |

Lỗi đã sửa: `docs/BE_ORIGINAL_AUDIT.md` mục 3cr.

Bước 4 làm bằng trận mẫu sinh từ `CombatEngineService`, phát qua `playBattle` trên Chrome, mỗi tướng 1 trận có đủ chiêu 1, tuyệt kỹ và đánh thường (Gojo, Akuma chỉ tung chiêu trong 6 hiệp mẫu). Chưa nghe âm thanh, chưa xem skin và Vũ Khí Độc Quyền trong trận.

## Việc còn lại
- [ ] Chạy `mvn -B test` đầy đủ.
- [ ] Đánh thử vài trận thật trên server của dự án.
- [x] Sửa các dòng ❌ và 🔸 trong `docs/DOI_CHIEU_BUFF_5_SAO.md` (v278).
- [ ] Đo lại trị số nội tại bằng biên bản `report_*`.
