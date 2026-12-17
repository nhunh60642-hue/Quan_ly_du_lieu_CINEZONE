-- =====================================================================
-- CINEZONE - 02_seed.sql  (dữ liệu giả lập phục vụ học tập và kiểm thử)
-- Chạy sau 01_schema.sql:  mysql --default-character-set=utf8mb4 -u root -p < 02_seed.sql
-- Quy ước: ma_suat = 1 là suất SC01, ma_phong = 1 là phòng P01, ma_don = 1 là đơn mẫu của
--          "Tình huống tích hợp" (A01 thường 80.000 + D01 đôi 160.000 + 2 combo 55.000 = 350.000).
-- Quy mô : 17 bảng đều có dữ liệu; 32 đơn (28 đơn trong 3 ngày 13-15/12/2026), 6 khách, 6 nhân viên,
--          19 suất / 4 phòng; đủ tình huống thành công, thanh toán thất bại rồi thử lại, hết hạn, hủy,
--          đang xử lý thanh toán, vé chưa soát, lượt soát bị từ chối.
-- @seed_mode = 1 : bỏ qua các kiểm tra luồng/thời gian (dữ liệu quá khứ); ràng buộc toàn vẹn
--          (PK, FK, UNIQUE, CHECK, trùng lịch, trùng ghế, đúng phòng, có giá, giá trị...) vẫn hiệu lực.
-- =====================================================================
SET NAMES utf8mb4;
SET time_zone = '+07:00';
USE cinezone;
SET @seed_mode = 1;

-- ---------------------------------------------------------------- Danh mục
INSERT INTO the_loai (ma_the_loai, ten_the_loai, mo_ta) VALUES
 (1,'Hành động','Phim có nhiều cảnh hành động, rượt đuổi'),
 (2,'Hài','Phim hài hước, giải trí'),
 (3,'Kinh dị','Phim gây sợ hãi, rùng rợn'),
 (4,'Tình cảm','Phim lãng mạn, tình yêu'),
 (5,'Hoạt hình','Phim hoạt hình'),
 (6,'Khoa học viễn tưởng','Phim về khoa học, tương lai, không gian'),
 (7,'Gia đình','Phim phù hợp xem cùng gia đình'),
 (8,'Hình sự - Trinh thám','Phim điều tra, tội phạm'),
 (9,'Phiêu lưu','Phim hành trình khám phá'),
 (10,'Tâm lý','Phim khai thác nội tâm nhân vật');

INSERT INTO phim (ma_phim, ten_phim, dao_dien, dien_vien, thoi_luong, quoc_gia, ngon_ngu, phan_loai_tuoi,
                  ngay_khoi_chieu, ngay_ket_thuc, mo_ta, trang_thai) VALUES
 (1,'Mùa Hè Rực Rỡ','Trần Quang Huy','Lê Hạ Vy, Nguyễn Khánh Duy',105,'Việt Nam','Tiếng Việt','T13','2026-11-28','2027-02-28','Chuyện tình tuổi học trò trong một mùa hè đáng nhớ.','DANG_CHIEU'),
 (2,'Chiến Binh Ngân Hà','Marcus Reed','Jake Holden, Mia Chen',140,'Mỹ','Tiếng Anh','T13','2026-11-20','2027-02-28','Cuộc chiến bảo vệ thiên hà trước đế chế xâm lược.','DANG_CHIEU'),
 (3,'Căn Nhà Hoang','Phạm Gia Bảo','Hoàng Yến, Minh Tâm',98,'Việt Nam','Tiếng Việt','T18','2026-11-25','2027-02-28','Một gia đình chuyển đến ngôi nhà cũ chứa nhiều bí ẩn.','DANG_CHIEU'),
 (4,'Vương Quốc Phép Thuật','Emma Wallace','Lồng tiếng: Anna Lee, Tom Hart',95,'Mỹ','Tiếng Anh','P','2026-11-27','2027-02-28','Cô bé tìm đường cứu vương quốc khỏi lời nguyền.','DANG_CHIEU'),
 (5,'Truy Lùng Bóng Ma','Park Min-jae','Kim Do-hyun, Lee Seo-yeon',120,'Hàn Quốc','Tiếng Hàn','T16','2026-11-30','2027-02-28','Thám tử truy tìm kẻ giết người hàng loạt bí ẩn.','DANG_CHIEU'),
 (6,'Gia Đình Tôi Yêu','Vũ Thanh Lam','Ngô Kiến Phong, Thu Hiền',110,'Việt Nam','Tiếng Việt','K','2026-12-01','2027-02-28','Những câu chuyện ấm áp của một gia đình ba thế hệ.','DANG_CHIEU'),
 (7,'Đường Đua Sinh Tử','Oliver Grant','Liam Brooks, Zoe Palmer',125,'Anh','Tiếng Anh','T16','2026-12-20','2027-02-28','Tay đua trở lại giải đấu nguy hiểm nhất hành tinh.','SAP_CHIEU'),
 (8,'Chuyện Tình Mùa Đông','Kenji Watanabe','Aoi Sato, Ren Mori',102,'Nhật Bản','Tiếng Nhật','T13','2026-11-01','2026-12-10','Mối tình dang dở giữa hai người xa lạ ở Hokkaido.','NGUNG_CHIEU');

INSERT INTO phim_the_loai (ma_phim, ma_the_loai) VALUES
 (1,4),(1,2),(2,1),(2,6),(2,9),(3,3),(4,5),(4,7),(4,9),(5,8),(5,1),(6,7),(6,10),(7,1),(8,4),(8,10);

INSERT INTO phong_chieu (ma_phong, ten_phong, loai_phong, vi_tri, trang_thai, mo_ta) VALUES
 (1,'Phòng 1','THUONG','Tầng 2 - Cánh trái','HOAT_DONG','Phòng chiếu 2D tiêu chuẩn'),
 (2,'Phòng 2','3D','Tầng 2 - Cánh phải','HOAT_DONG','Phòng chiếu 3D'),
 (3,'Phòng 3','IMAX','Tầng 3','HOAT_DONG','Phòng màn hình lớn IMAX'),
 (4,'Phòng 4','THUONG','Tầng 3 - Cuối hành lang','BAO_TRI','Đang sửa chữa hệ thống âm thanh');

INSERT INTO loai_ghe (ma_loai_ghe, ten_loai_ghe, suc_chua, mo_ta) VALUES
 (1,'Ghế thường',1,'Ghế tiêu chuẩn cho 1 người'),
 (2,'Ghế VIP',1,'Ghế rộng, vị trí trung tâm'),
 (3,'Ghế đôi',2,'Ghế dành cho 2 người ngồi cạnh nhau (tính là 1 đơn vị ghế)');

-- Sơ đồ ghế: P01,P02 = A,B thường x6; C VIP x6; D đôi x3 | P03 = A thường x5; B VIP x5; C đôi x3 | P04 = A thường x4
INSERT INTO ghe (ma_phong, ma_loai_ghe, hang_ghe, so_ghe)
SELECT l.ma_phong, l.ma_loai_ghe, l.hang, n.i
FROM (SELECT 1 AS ma_phong, 1 AS ma_loai_ghe, 'A' AS hang, 6 AS so_luong UNION ALL
      SELECT 1,1,'B',6 UNION ALL SELECT 1,2,'C',6 UNION ALL SELECT 1,3,'D',3 UNION ALL
      SELECT 2,1,'A',6 UNION ALL SELECT 2,1,'B',6 UNION ALL SELECT 2,2,'C',6 UNION ALL SELECT 2,3,'D',3 UNION ALL
      SELECT 3,1,'A',5 UNION ALL SELECT 3,2,'B',5 UNION ALL SELECT 3,3,'C',3 UNION ALL
      SELECT 4,1,'A',4) l
JOIN (SELECT 1 AS i UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6) n
  ON n.i <= l.so_luong
ORDER BY l.ma_phong, l.hang, n.i;
UPDATE ghe SET trang_thai_vat_ly = 'BAO_TRI_HU_HONG' WHERE ma_phong = 1 AND hang_ghe = 'C' AND so_ghe = 6;

INSERT INTO nhan_vien (ma_nhan_vien, ho_ten, dien_thoai, email, vai_tro_chinh, ngay_vao_lam, trang_thai) VALUES
 (1,'Trần Minh Quân','0901000001','quan.tm@cinezone.vn','QUAN_LY','2024-01-15','DANG_LAM'),
 (2,'Lê Thị Thu Hà','0901000002','ha.ltt@cinezone.vn','LICH_CHIEU','2024-03-01','DANG_LAM'),
 (3,'Phạm Quốc Bảo','0901000003','bao.pq@cinezone.vn','THU_NGAN','2025-02-10','DANG_LAM'),
 (4,'Võ Thị Ngọc Anh','0901000004','anh.vtn@cinezone.vn','THU_NGAN','2025-06-20','DANG_LAM'),
 (5,'Đặng Hoàng Long','0901000005','long.dh@cinezone.vn','SOAT_VE','2025-09-01','DANG_LAM'),
 (6,'Nguyễn Thị Mai','0901000006','mai.nt@cinezone.vn','SOAT_VE','2026-01-05','DANG_LAM');

INSERT INTO khach_hang (ma_khach, ho_ten, dien_thoai, email, ngay_sinh, gioi_tinh, ngay_dang_ky, trang_thai) VALUES
 (1,'Nguyễn Văn An','0912345601','an.nv@example.com','1998-05-12','NAM','2026-01-10','HOAT_DONG'),
 (2,'Trần Thị Bích','0912345602','bich.tt@example.com','2000-09-30','NU','2026-02-14','HOAT_DONG'),
 (3,'Lê Hoàng Cường','0912345603','cuong.lh@example.com','1995-12-01','NAM','2026-03-03','HOAT_DONG'),
 (4,'Phạm Thu Dung','0912345604','dung.pt@example.com','2002-07-21','NU','2026-04-18','HOAT_DONG'),
 (5,'Hoàng Minh Đức','0912345605',NULL,'1990-03-08','NAM','2026-05-25','HOAT_DONG'),
 (6,'Võ Thanh Giang','0912345606','giang.vt@example.com',NULL,'KHAC','2026-08-09','HOAT_DONG');

INSERT INTO mat_hang_do_an (ma_mat_hang, ten_mat_hang, loai, gia_hien_tai, trang_thai) VALUES
 (1,'Bắp rang bơ (vừa)','BAP',40000,'DANG_BAN'),
 (2,'Nước ngọt (ly)','NUOC',25000,'DANG_BAN'),
 (3,'Snack khoai tây','DO_AN_NHE',20000,'DANG_BAN'),
 (4,'Combo 1 (1 bắp + 1 nước)','COMBO',55000,'DANG_BAN'),
 (5,'Combo 2 (1 bắp lớn + 2 nước)','COMBO',85000,'DANG_BAN'),
 (6,'Combo Halloween','COMBO',70000,'NGUNG_BAN');

-- ---------------------------------------------------------------- Suất chiếu và bảng giá
-- (ma_suat, phim, phòng, người lập, bắt đầu, kết thúc [= bắt đầu + thời lượng + 15 phút dọn phòng], định dạng, phiên bản, trạng thái)
INSERT INTO suat_chieu (ma_suat, ma_phim, ma_phong, ma_nguoi_lap, thoi_gian_bat_dau, thoi_gian_ket_thuc, dinh_dang, phien_ban, trang_thai) VALUES
 (1 ,1,1,2,'2026-12-14 19:00:00','2026-12-14 21:00:00','2D','PHU_DE','DA_KET_THUC'),     -- SC01 tại P01
 (2 ,4,1,2,'2026-12-13 09:00:00','2026-12-13 10:50:00','2D','LONG_TIENG','DA_KET_THUC'),
 (3 ,1,1,2,'2026-12-13 11:00:00','2026-12-13 13:00:00','2D','PHU_DE','DA_KET_THUC'),
 (4 ,2,2,2,'2026-12-13 14:00:00','2026-12-13 16:35:00','3D','PHU_DE','DA_KET_THUC'),
 (5 ,3,1,2,'2026-12-13 19:00:00','2026-12-13 20:53:00','2D','PHU_DE','DA_KET_THUC'),
 (6 ,5,3,2,'2026-12-13 20:00:00','2026-12-13 22:15:00','IMAX','PHU_DE','DA_KET_THUC'),
 (7 ,4,1,2,'2026-12-14 15:00:00','2026-12-14 16:50:00','2D','LONG_TIENG','DA_KET_THUC'),
 (8 ,2,2,2,'2026-12-14 19:30:00','2026-12-14 22:05:00','3D','PHU_DE','DA_KET_THUC'),
 (9 ,6,3,2,'2026-12-14 18:00:00','2026-12-14 20:05:00','2D','NGUYEN_BAN','DA_KET_THUC'),
 (10,5,2,2,'2026-12-14 15:00:00','2026-12-14 17:15:00','2D','PHU_DE','DA_KET_THUC'),
 (11,1,1,2,'2026-12-15 10:00:00','2026-12-15 12:00:00','2D','PHU_DE','DA_KET_THUC'),
 (12,6,1,2,'2026-12-15 14:00:00','2026-12-15 16:05:00','2D','NGUYEN_BAN','DA_KET_THUC'),
 (13,2,2,2,'2026-12-15 20:00:00','2026-12-15 22:35:00','3D','PHU_DE','DA_KET_THUC'),
 (14,5,3,2,'2026-12-15 19:00:00','2026-12-15 21:15:00','IMAX','PHU_DE','DA_KET_THUC'),
 (15,3,1,2,'2026-12-15 21:00:00','2026-12-15 22:53:00','2D','PHU_DE','DA_KET_THUC'),
 (16,2,2,2,'2026-12-18 19:00:00','2026-12-18 21:35:00','3D','PHU_DE','SAP_CHIEU'),
 (17,4,1,2,'2026-12-18 09:00:00','2026-12-18 10:50:00','2D','LONG_TIENG','SAP_CHIEU'),
 (18,7,3,2,'2026-12-20 19:00:00','2026-12-20 21:20:00','IMAX','PHU_DE','SAP_CHIEU'),
 (19,1,1,2,'2026-12-15 16:00:00','2026-12-15 18:00:00','2D','PHU_DE','HUY');             -- suất bị hủy, không chiếm phòng

-- Giá theo định dạng: 2D 80/100/160 ; 3D 100/120/200 ; IMAX 120/150/240 (nghìn đồng: thường/VIP/đôi)
INSERT INTO bang_gia_ve (ma_suat, ma_loai_ghe, gia_ve, thoi_diem_cap_nhat)
SELECT s.ma_suat, l.ma_loai_ghe,
       CASE s.dinh_dang
         WHEN '2D'   THEN CASE l.ma_loai_ghe WHEN 1 THEN  80000 WHEN 2 THEN 100000 ELSE 160000 END
         WHEN '3D'   THEN CASE l.ma_loai_ghe WHEN 1 THEN 100000 WHEN 2 THEN 120000 ELSE 200000 END
         ELSE             CASE l.ma_loai_ghe WHEN 1 THEN 120000 WHEN 2 THEN 150000 ELSE 240000 END
       END,
       s.thoi_gian_bat_dau - INTERVAL 7 DAY
FROM suat_chieu s CROSS JOIN loai_ghe l;

-- ---------------------------------------------------------------- Đơn đặt vé
INSERT INTO don_dat_ve (ma_don, ma_suat, ma_khach, ma_nhan_vien_lap, thoi_diem_tao, kenh_dat, han_giu_ghe, trang_thai, ghi_chu) VALUES
 (1 ,1 ,1   ,NULL,'2026-12-14 18:00:00','TRUC_TUYEN','2026-12-14 18:10:00','HOAN_TAT','Đơn mẫu SC01: tình huống tích hợp'),
 -- ngày 13/12
 (2 ,2 ,1   ,NULL,'2026-12-13 07:40:00','TRUC_TUYEN','2026-12-13 07:50:00','HOAN_TAT',NULL),
 (3 ,2 ,NULL,3   ,'2026-12-13 08:20:00','TAI_QUAY'  ,'2026-12-13 08:30:00','HOAN_TAT',NULL),
 (4 ,2 ,2   ,NULL,'2026-12-13 08:00:00','TRUC_TUYEN','2026-12-13 08:10:00','HOAN_TAT','Khách thanh toán lỗi 1 lần; không đến xem'),
 (5 ,3 ,3   ,NULL,'2026-12-13 10:20:00','TRUC_TUYEN','2026-12-13 10:30:00','HOAN_TAT',NULL),
 (6 ,3 ,4   ,NULL,'2026-12-13 10:00:00','TRUC_TUYEN','2026-12-13 10:10:00','HET_HAN','Thanh toán thất bại rồi hết hạn'),
 (7 ,4 ,5   ,NULL,'2026-12-13 13:20:00','TRUC_TUYEN','2026-12-13 13:30:00','HOAN_TAT',NULL),
 (8 ,4 ,1   ,4   ,'2026-12-13 13:25:00','TAI_QUAY'  ,'2026-12-13 13:35:00','HOAN_TAT','1 vé không đến xem'),
 (9 ,4 ,2   ,NULL,'2026-12-13 13:00:00','TRUC_TUYEN','2026-12-13 13:10:00','DA_HUY','Khách tự hủy'),
 (10,5 ,3   ,NULL,'2026-12-13 18:05:00','TRUC_TUYEN','2026-12-13 18:15:00','HOAN_TAT','Thất bại 2 lần rồi thành công'),
 (11,5 ,NULL,3   ,'2026-12-13 18:40:00','TAI_QUAY'  ,'2026-12-13 18:50:00','HOAN_TAT','Có lượt soát lại bị từ chối'),
 (12,6 ,4   ,NULL,'2026-12-13 19:15:00','TRUC_TUYEN','2026-12-13 19:25:00','HOAN_TAT',NULL),
 -- ngày 14/12
 (13,7 ,2   ,NULL,'2026-12-14 14:25:00','TRUC_TUYEN','2026-12-14 14:35:00','HOAN_TAT',NULL),
 (14,7 ,NULL,4   ,'2026-12-14 14:45:00','TAI_QUAY'  ,'2026-12-14 14:55:00','HOAN_TAT',NULL),
 (15,8 ,6   ,NULL,'2026-12-14 18:50:00','TRUC_TUYEN','2026-12-14 19:00:00','HOAN_TAT',NULL),
 (16,8 ,3   ,NULL,'2026-12-14 19:00:00','TRUC_TUYEN','2026-12-14 19:10:00','HET_HAN','Bỏ dở không thanh toán'),
 (17,8 ,NULL,3   ,'2026-12-14 19:05:00','TAI_QUAY'  ,'2026-12-14 19:15:00','HOAN_TAT','Không đến xem'),
 (18,9 ,5   ,NULL,'2026-12-14 17:20:00','TRUC_TUYEN','2026-12-14 17:30:00','HOAN_TAT',NULL),
 (19,9 ,1   ,NULL,'2026-12-14 17:00:00','TRUC_TUYEN','2026-12-14 17:10:00','DA_HUY','Khách tự hủy'),
 (20,10,4   ,NULL,'2026-12-14 14:30:00','TRUC_TUYEN','2026-12-14 14:40:00','HOAN_TAT','2 vé không đến xem'),
 -- ngày 15/12
 (21,11,1   ,NULL,'2026-12-15 09:20:00','TRUC_TUYEN','2026-12-15 09:30:00','HOAN_TAT',NULL),
 (22,12,6   ,NULL,'2026-12-15 13:25:00','TRUC_TUYEN','2026-12-15 13:35:00','HOAN_TAT',NULL),
 (23,12,NULL,4   ,'2026-12-15 13:50:00','TAI_QUAY'  ,'2026-12-15 14:00:00','HOAN_TAT',NULL),
 (24,13,2   ,NULL,'2026-12-15 19:25:00','TRUC_TUYEN','2026-12-15 19:35:00','HOAN_TAT',NULL),
 (25,13,3   ,NULL,'2026-12-15 19:35:00','TRUC_TUYEN','2026-12-15 19:45:00','DA_HUY','Khách tự hủy'),
 (26,14,5   ,NULL,'2026-12-15 18:15:00','TRUC_TUYEN','2026-12-15 18:25:00','HOAN_TAT',NULL),
 (27,15,4   ,NULL,'2026-12-15 20:15:00','TRUC_TUYEN','2026-12-15 20:25:00','HOAN_TAT',NULL),
 (28,15,6   ,3   ,'2026-12-15 20:40:00','TAI_QUAY'  ,'2026-12-15 20:50:00','HOAN_TAT',NULL),
 -- suất sắp chiếu (đơn còn hiệu lực / đang xử lý)
 (29,16,3   ,NULL,'2026-12-15 21:00:00','TRUC_TUYEN','2026-12-15 21:10:00','DA_THANH_TOAN','Đã thanh toán, chờ đến ngày chiếu'),
 (30,16,4   ,NULL,'2026-12-15 21:10:00','TRUC_TUYEN','2026-12-15 21:20:00','CHO_THANH_TOAN','Quá hạn giữ ghế - chờ job hết hạn xử lý'),
 (31,17,NULL,NULL,'2026-12-15 21:30:00','TRUC_TUYEN',NULL,'NHAP','Đơn nháp chưa chọn ghế'),
 (32,17,2   ,NULL,'2026-12-15 21:40:00','TRUC_TUYEN','2026-12-15 21:50:00','CHO_THANH_TOAN','Đang xử lý thanh toán - không được hết hạn');

-- ---------------------------------------------------------------- Vé (ma_ve cố định; giá = giá lúc đặt)
-- Vé giữ chỗ ban đầu; vé của đơn hủy/hết hạn tạo ở trạng thái DA_HUY. Phát hành vé thực hiện sau khi có thanh toán.
INSERT INTO ve_xem_phim (ma_ve, ma_don, ma_ghe, don_gia_luc_dat, trang_thai_ve) VALUES
 (1 ,1 ,fn_ghe(1,'A',1), 80000,'GIU_CHO'),(2 ,1 ,fn_ghe(1,'D',1),160000,'GIU_CHO'),
 (3 ,2 ,fn_ghe(1,'A',1), 80000,'GIU_CHO'),(4 ,2 ,fn_ghe(1,'A',2), 80000,'GIU_CHO'),
 (5 ,3 ,fn_ghe(1,'B',3), 80000,'GIU_CHO'),
 (6 ,4 ,fn_ghe(1,'A',5), 80000,'GIU_CHO'),(7 ,4 ,fn_ghe(1,'A',6), 80000,'GIU_CHO'),
 (8 ,5 ,fn_ghe(1,'C',1),100000,'GIU_CHO'),(9 ,5 ,fn_ghe(1,'C',2),100000,'GIU_CHO'),
 (10,6 ,fn_ghe(1,'A',3), 80000,'DA_HUY'),(11,6 ,fn_ghe(1,'A',4), 80000,'DA_HUY'),
 (12,7 ,fn_ghe(2,'D',1),200000,'GIU_CHO'),(13,7 ,fn_ghe(2,'A',1),100000,'GIU_CHO'),
 (14,8 ,fn_ghe(2,'B',1),100000,'GIU_CHO'),(15,8 ,fn_ghe(2,'B',2),100000,'GIU_CHO'),(16,8 ,fn_ghe(2,'B',3),100000,'GIU_CHO'),
 (17,9 ,fn_ghe(2,'C',3),120000,'DA_HUY'),
 (18,10,fn_ghe(1,'A',1), 80000,'GIU_CHO'),(19,10,fn_ghe(1,'A',2), 80000,'GIU_CHO'),
 (20,10,fn_ghe(1,'A',3), 80000,'GIU_CHO'),(21,10,fn_ghe(1,'A',4), 80000,'GIU_CHO'),
 (22,11,fn_ghe(1,'D',1),160000,'GIU_CHO'),
 (23,12,fn_ghe(3,'B',1),150000,'GIU_CHO'),(24,12,fn_ghe(3,'B',2),150000,'GIU_CHO'),(25,12,fn_ghe(3,'C',1),240000,'GIU_CHO'),
 (26,13,fn_ghe(1,'A',1), 80000,'GIU_CHO'),(27,13,fn_ghe(1,'A',2), 80000,'GIU_CHO'),(28,13,fn_ghe(1,'A',3), 80000,'GIU_CHO'),
 (29,14,fn_ghe(1,'B',1), 80000,'GIU_CHO'),
 (30,15,fn_ghe(2,'C',1),120000,'GIU_CHO'),(31,15,fn_ghe(2,'C',2),120000,'GIU_CHO'),(32,15,fn_ghe(2,'D',2),200000,'GIU_CHO'),
 (33,16,fn_ghe(2,'A',5),100000,'DA_HUY'),(34,16,fn_ghe(2,'A',6),100000,'DA_HUY'),
 (35,17,fn_ghe(2,'A',1),100000,'GIU_CHO'),
 (36,18,fn_ghe(3,'A',1), 80000,'GIU_CHO'),(37,18,fn_ghe(3,'A',2), 80000,'GIU_CHO'),(38,18,fn_ghe(3,'B',1),100000,'GIU_CHO'),
 (39,19,fn_ghe(3,'C',1),160000,'DA_HUY'),
 (40,20,fn_ghe(2,'A',1), 80000,'GIU_CHO'),(41,20,fn_ghe(2,'A',2), 80000,'GIU_CHO'),
 (42,20,fn_ghe(2,'A',3), 80000,'GIU_CHO'),(43,20,fn_ghe(2,'A',4), 80000,'GIU_CHO'),
 (44,21,fn_ghe(1,'A',1), 80000,'GIU_CHO'),(45,21,fn_ghe(1,'A',2), 80000,'GIU_CHO'),
 (46,22,fn_ghe(1,'B',4), 80000,'GIU_CHO'),(47,22,fn_ghe(1,'B',5), 80000,'GIU_CHO'),
 (48,23,fn_ghe(1,'A',1), 80000,'GIU_CHO'),
 (49,24,fn_ghe(2,'D',1),200000,'GIU_CHO'),(50,24,fn_ghe(2,'D',2),200000,'GIU_CHO'),
 (51,25,fn_ghe(2,'C',3),120000,'DA_HUY'),
 (52,26,fn_ghe(3,'A',1),120000,'GIU_CHO'),(53,26,fn_ghe(3,'A',2),120000,'GIU_CHO'),(54,26,fn_ghe(3,'C',2),240000,'GIU_CHO'),
 (55,27,fn_ghe(1,'C',1),100000,'GIU_CHO'),(56,27,fn_ghe(1,'C',2),100000,'GIU_CHO'),
 (57,28,fn_ghe(1,'D',1),160000,'GIU_CHO'),
 (58,29,fn_ghe(2,'A',1),100000,'GIU_CHO'),(59,29,fn_ghe(2,'A',2),100000,'GIU_CHO'),
 (60,30,fn_ghe(2,'C',1),120000,'GIU_CHO'),
 (61,32,fn_ghe(1,'A',1), 80000,'GIU_CHO');

-- ---------------------------------------------------------------- Đồ ăn (đơn giá lúc bán)
INSERT INTO chi_tiet_do_an (ma_don, ma_mat_hang, so_luong, don_gia_luc_ban) VALUES
 (1,4,2,55000),(2,4,1,55000),(3,1,1,40000),(3,2,1,25000),(5,5,1,85000),(7,5,1,85000),
 (8,1,3,40000),(8,2,3,25000),(10,4,2,55000),(11,2,2,25000),(11,3,1,20000),(12,5,2,85000),
 (13,4,1,55000),(14,1,1,40000),(14,2,1,25000),(15,5,1,85000),(17,2,2,25000),(18,4,1,55000),
 (20,5,1,85000),(20,3,2,20000),(21,4,2,55000),(22,2,2,25000),(23,1,1,40000),(24,5,2,85000),
 (26,4,2,55000),(27,3,2,20000),(28,2,1,25000);

-- ---------------------------------------------------------------- Thanh toán (mỗi đơn tối đa 1 lần THANH_CONG)
INSERT INTO lan_thanh_toan (ma_lan, ma_don, phuong_thuc, so_tien, thoi_diem_bat_dau, thoi_diem_ket_thuc, ket_qua, ma_tham_chieu, ma_nhan_vien) VALUES
 (1 ,1 ,'CHUYEN_KHOAN',350000,'2026-12-14 18:03:00','2026-12-14 18:04:00','THAT_BAI'  ,'CK-000001',NULL),
 (2 ,1 ,'CHUYEN_KHOAN',350000,'2026-12-14 18:06:00','2026-12-14 18:07:00','THANH_CONG','CK-000002',NULL),
 (3 ,2 ,'CHUYEN_KHOAN',215000,'2026-12-13 07:43:00','2026-12-13 07:44:00','THANH_CONG','CK-000003',NULL),
 (4 ,3 ,'TIEN_MAT'    ,145000,'2026-12-13 08:23:00','2026-12-13 08:24:00','THANH_CONG',NULL,3),
 (5 ,4 ,'VI_DIEN_TU'  ,160000,'2026-12-13 08:03:00','2026-12-13 08:04:00','THAT_BAI'  ,'VI-000005',NULL),
 (6 ,4 ,'VI_DIEN_TU'  ,160000,'2026-12-13 08:06:00','2026-12-13 08:07:00','THANH_CONG','VI-000006',NULL),
 (7 ,5 ,'THE'         ,285000,'2026-12-13 10:23:00','2026-12-13 10:24:00','THANH_CONG','THE-000007',NULL),
 (8 ,6 ,'THE'         ,160000,'2026-12-13 10:03:00','2026-12-13 10:04:00','THAT_BAI'  ,'THE-000008',NULL),
 (9 ,7 ,'VI_DIEN_TU'  ,385000,'2026-12-13 13:23:00','2026-12-13 13:24:00','THANH_CONG','VI-000009',NULL),
 (10,8 ,'TIEN_MAT'    ,495000,'2026-12-13 13:28:00','2026-12-13 13:29:00','THANH_CONG',NULL,4),
 (11,10,'THE'         ,430000,'2026-12-13 18:08:00','2026-12-13 18:09:00','THAT_BAI'  ,'THE-000011',NULL),
 (12,10,'VI_DIEN_TU'  ,430000,'2026-12-13 18:10:00','2026-12-13 18:11:00','THAT_BAI'  ,'VI-000012',NULL),
 (13,10,'CHUYEN_KHOAN',430000,'2026-12-13 18:12:00','2026-12-13 18:13:00','THANH_CONG','CK-000013',NULL),
 (14,11,'TIEN_MAT'    ,230000,'2026-12-13 18:43:00','2026-12-13 18:44:00','THANH_CONG',NULL,3),
 (15,12,'VI_DIEN_TU'  ,710000,'2026-12-13 19:18:00','2026-12-13 19:19:00','THANH_CONG','VI-000015',NULL),
 (16,13,'THE'         ,295000,'2026-12-14 14:28:00','2026-12-14 14:29:00','THANH_CONG','THE-000016',NULL),
 (17,14,'TIEN_MAT'    ,145000,'2026-12-14 14:48:00','2026-12-14 14:49:00','THANH_CONG',NULL,4),
 (18,15,'VI_DIEN_TU'  ,525000,'2026-12-14 18:53:00','2026-12-14 18:54:00','THAT_BAI'  ,'VI-000018',NULL),
 (19,15,'VI_DIEN_TU'  ,525000,'2026-12-14 18:56:00','2026-12-14 18:57:00','THANH_CONG','VI-000019',NULL),
 (20,17,'TIEN_MAT'    ,150000,'2026-12-14 19:08:00','2026-12-14 19:09:00','THANH_CONG',NULL,3),
 (21,18,'CHUYEN_KHOAN',315000,'2026-12-14 17:23:00','2026-12-14 17:24:00','THANH_CONG','CK-000021',NULL),
 (22,20,'THE'         ,445000,'2026-12-14 14:33:00','2026-12-14 14:34:00','THANH_CONG','THE-000022',NULL),
 (23,21,'CHUYEN_KHOAN',270000,'2026-12-15 09:23:00','2026-12-15 09:24:00','THANH_CONG','CK-000023',NULL),
 (24,22,'VI_DIEN_TU'  ,210000,'2026-12-15 13:28:00','2026-12-15 13:29:00','THAT_BAI'  ,'VI-000024',NULL),
 (25,22,'VI_DIEN_TU'  ,210000,'2026-12-15 13:31:00','2026-12-15 13:32:00','THANH_CONG','VI-000025',NULL),
 (26,23,'TIEN_MAT'    ,120000,'2026-12-15 13:53:00','2026-12-15 13:54:00','THANH_CONG',NULL,4),
 (27,24,'THE'         ,570000,'2026-12-15 19:28:00','2026-12-15 19:29:00','THANH_CONG','THE-000027',NULL),
 (28,26,'VI_DIEN_TU'  ,590000,'2026-12-15 18:18:00','2026-12-15 18:19:00','THANH_CONG','VI-000028',NULL),
 (29,27,'CHUYEN_KHOAN',240000,'2026-12-15 20:18:00','2026-12-15 20:19:00','THAT_BAI'  ,'CK-000029',NULL),
 (30,27,'CHUYEN_KHOAN',240000,'2026-12-15 20:21:00','2026-12-15 20:22:00','THANH_CONG','CK-000030',NULL),
 (31,28,'TIEN_MAT'    ,185000,'2026-12-15 20:43:00','2026-12-15 20:44:00','THANH_CONG',NULL,3),
 (32,29,'THE'         ,200000,'2026-12-15 21:03:00','2026-12-15 21:04:00','THANH_CONG','THE-000032',NULL),
 (33,32,'THE'         , 80000,'2026-12-15 21:43:00',NULL                ,'DANG_XU_LY','THE-000033',NULL);

-- Phát hành vé (RB06: sau khi đơn có thanh toán thành công), mỗi vé một mã QR duy nhất (RB07)
UPDATE ve_xem_phim v
  JOIN lan_thanh_toan t ON t.ma_don = v.ma_don AND t.ket_qua = 'THANH_CONG'
   SET v.trang_thai_ve = 'DA_PHAT_HANH',
       v.ma_qr = CONCAT('CZ', LPAD(v.ma_ve, 8, '0'), '-SEED'),
       v.thoi_diem_phat_hanh = t.thoi_diem_ket_thuc
 WHERE v.trang_thai_ve = 'GIU_CHO';

-- ---------------------------------------------------------------- Soát vé (trigger tự chuyển vé sang DA_SU_DUNG khi thành công)
INSERT INTO luot_soat_ve (ma_ve, ma_nhan_vien, thoi_diem, ket_qua, ly_do_tu_choi) VALUES
 (3 ,5,'2026-12-13 08:35:00','THANH_CONG',NULL),(4 ,5,'2026-12-13 08:35:20','THANH_CONG',NULL),
 (5 ,5,'2026-12-13 08:40:00','THANH_CONG',NULL),
 (8 ,6,'2026-12-13 10:25:00','TU_CHOI','Chưa đến giờ vào phòng chiếu'),
 (8 ,6,'2026-12-13 10:40:00','THANH_CONG',NULL),(9 ,6,'2026-12-13 10:41:00','THANH_CONG',NULL),
 (12,6,'2026-12-13 13:45:00','THANH_CONG',NULL),(13,6,'2026-12-13 13:45:30','THANH_CONG',NULL),
 (14,5,'2026-12-13 13:50:00','THANH_CONG',NULL),(15,5,'2026-12-13 13:50:30','THANH_CONG',NULL),
 (18,5,'2026-12-13 18:45:00','THANH_CONG',NULL),(19,5,'2026-12-13 18:45:20','THANH_CONG',NULL),
 (20,5,'2026-12-13 18:46:00','THANH_CONG',NULL),(21,5,'2026-12-13 18:46:20','THANH_CONG',NULL),
 (22,6,'2026-12-13 18:55:00','THANH_CONG',NULL),
 (22,6,'2026-12-13 18:58:00','TU_CHOI','Vé đã được sử dụng'),
 (23,6,'2026-12-13 19:40:00','THANH_CONG',NULL),(24,6,'2026-12-13 19:40:30','THANH_CONG',NULL),
 (25,6,'2026-12-13 19:41:00','THANH_CONG',NULL),
 (1 ,5,'2026-12-14 18:40:00','THANH_CONG',NULL),(2 ,5,'2026-12-14 18:40:30','THANH_CONG',NULL),
 (26,6,'2026-12-14 14:45:00','THANH_CONG',NULL),(27,6,'2026-12-14 14:45:20','THANH_CONG',NULL),
 (28,6,'2026-12-14 14:46:00','THANH_CONG',NULL),(29,5,'2026-12-14 14:55:00','THANH_CONG',NULL),
 (30,6,'2026-12-14 19:20:00','THANH_CONG',NULL),(31,6,'2026-12-14 19:20:20','THANH_CONG',NULL),
 (32,6,'2026-12-14 19:21:00','THANH_CONG',NULL),
 (36,5,'2026-12-14 17:45:00','THANH_CONG',NULL),(37,5,'2026-12-14 17:45:20','THANH_CONG',NULL),
 (38,5,'2026-12-14 17:46:00','THANH_CONG',NULL),
 (40,6,'2026-12-14 14:50:00','THANH_CONG',NULL),(41,6,'2026-12-14 14:50:20','THANH_CONG',NULL),
 (44,6,'2026-12-15 09:40:00','THANH_CONG',NULL),(45,6,'2026-12-15 09:40:20','THANH_CONG',NULL),
 (46,5,'2026-12-15 13:50:00','THANH_CONG',NULL),(47,5,'2026-12-15 13:50:20','THANH_CONG',NULL),
 (48,5,'2026-12-15 14:00:00','THANH_CONG',NULL),
 (49,6,'2026-12-15 19:45:00','THANH_CONG',NULL),(50,6,'2026-12-15 19:45:20','THANH_CONG',NULL),
 (52,6,'2026-12-15 18:40:00','THANH_CONG',NULL),(53,6,'2026-12-15 18:40:20','THANH_CONG',NULL),
 (54,6,'2026-12-15 18:41:00','THANH_CONG',NULL),
 (55,5,'2026-12-15 20:40:00','THANH_CONG',NULL),(56,5,'2026-12-15 20:40:20','THANH_CONG',NULL),
 (57,6,'2026-12-15 20:52:00','THANH_CONG',NULL);

-- ---------------------------------------------------------------- Lịch sử trạng thái đơn (sinh theo vòng đời của từng đơn)
INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
SELECT ma_don, NULL, 'NHAP', thoi_diem_tao, kenh_dat, IF(kenh_dat='TAI_QUAY', ma_nhan_vien_lap, NULL), 'Tạo đơn'
  FROM don_dat_ve;
INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
SELECT ma_don, 'NHAP', 'DANG_GIU_GHE', thoi_diem_tao + INTERVAL 1 MINUTE, kenh_dat,
       IF(kenh_dat='TAI_QUAY', ma_nhan_vien_lap, NULL), 'Chọn ghế và giữ chỗ'
  FROM don_dat_ve WHERE trang_thai <> 'NHAP';
INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
SELECT ma_don, 'DANG_GIU_GHE', 'CHO_THANH_TOAN', thoi_diem_tao + INTERVAL 2 MINUTE, kenh_dat,
       IF(kenh_dat='TAI_QUAY', ma_nhan_vien_lap, NULL), 'Xác nhận nội dung và giá trị đơn'
  FROM don_dat_ve WHERE trang_thai IN ('CHO_THANH_TOAN','DA_THANH_TOAN','HOAN_TAT','HET_HAN','DA_HUY');
INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
SELECT d.ma_don, 'CHO_THANH_TOAN', 'DA_THANH_TOAN', t.thoi_diem_ket_thuc, d.kenh_dat,
       IF(d.kenh_dat='TAI_QUAY', t.ma_nhan_vien, NULL), 'Thanh toán thành công'
  FROM don_dat_ve d JOIN lan_thanh_toan t ON t.ma_don = d.ma_don AND t.ket_qua = 'THANH_CONG'
 WHERE d.trang_thai IN ('DA_THANH_TOAN','HOAN_TAT');
INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
SELECT d.ma_don, 'DA_THANH_TOAN', 'HOAN_TAT', s.thoi_gian_ket_thuc, 'HE_THONG', NULL, 'Suất chiếu kết thúc'
  FROM don_dat_ve d JOIN suat_chieu s ON s.ma_suat = d.ma_suat WHERE d.trang_thai = 'HOAN_TAT';
INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
SELECT ma_don, 'CHO_THANH_TOAN', 'HET_HAN', han_giu_ghe + INTERVAL 1 MINUTE, 'HE_THONG', NULL, 'Quá hạn giữ ghế'
  FROM don_dat_ve WHERE trang_thai = 'HET_HAN';
INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
SELECT ma_don, 'CHO_THANH_TOAN', 'DA_HUY', thoi_diem_tao + INTERVAL 4 MINUTE, kenh_dat,
       IF(kenh_dat='TAI_QUAY', ma_nhan_vien_lap, NULL), 'Khách hủy đơn'
  FROM don_dat_ve WHERE trang_thai = 'DA_HUY';

SET @seed_mode = NULL;

-- Kiểm tra nhanh sau khi nạp
SELECT 'phim' AS bang, COUNT(*) AS so_dong FROM phim UNION ALL SELECT 'the_loai', COUNT(*) FROM the_loai
UNION ALL SELECT 'phim_the_loai', COUNT(*) FROM phim_the_loai UNION ALL SELECT 'phong_chieu', COUNT(*) FROM phong_chieu
UNION ALL SELECT 'loai_ghe', COUNT(*) FROM loai_ghe UNION ALL SELECT 'ghe', COUNT(*) FROM ghe
UNION ALL SELECT 'suat_chieu', COUNT(*) FROM suat_chieu UNION ALL SELECT 'bang_gia_ve', COUNT(*) FROM bang_gia_ve
UNION ALL SELECT 'khach_hang', COUNT(*) FROM khach_hang UNION ALL SELECT 'nhan_vien', COUNT(*) FROM nhan_vien
UNION ALL SELECT 'don_dat_ve', COUNT(*) FROM don_dat_ve UNION ALL SELECT 've_xem_phim', COUNT(*) FROM ve_xem_phim
UNION ALL SELECT 'luot_soat_ve', COUNT(*) FROM luot_soat_ve UNION ALL SELECT 'lan_thanh_toan', COUNT(*) FROM lan_thanh_toan
UNION ALL SELECT 'lich_su_trang_thai_don', COUNT(*) FROM lich_su_trang_thai_don
UNION ALL SELECT 'mat_hang_do_an', COUNT(*) FROM mat_hang_do_an UNION ALL SELECT 'chi_tiet_do_an', COUNT(*) FROM chi_tiet_do_an;
