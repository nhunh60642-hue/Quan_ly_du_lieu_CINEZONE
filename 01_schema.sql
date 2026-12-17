-- =====================================================================
-- CINEZONE - HỆ THỐNG CƠ SỞ DỮ LIỆU QUẢN LÝ RẠP CHIẾU PHIM
-- File : 01_schema.sql
-- DBMS : MySQL 8.x (>= 8.0.16 vì dùng CHECK), InnoDB, utf8mb4
-- Giờ  : Việt Nam (UTC+7). Tiền tệ: VND, kiểu DECIMAL.
-- Chạy : mysql --default-character-set=utf8mb4 -u root -p < 01_schema.sql
-- Cấu trúc:
--   PHẦN A. 17 bảng (khóa, NOT NULL, UNIQUE, CHECK, FK)
--   PHẦN B. Hàm tiện ích
--   PHẦN C. Trigger thực thi quy tắc liên bảng (RB01-RB12)
--   PHẦN D. Thủ tục nghiệp vụ có giao dịch + khóa dòng (RB12)
--   PHẦN E. View hỗ trợ báo cáo
-- Biến phiên dùng nội bộ:
--   @seed_mode  = 1 : chỉ dùng khi nạp dữ liệu mẫu (bỏ qua các kiểm tra luồng/thời gian)
--   @ctx_nguon, @ctx_nv, @ctx_ly_do : ngữ cảnh ghi lịch sử trạng thái đơn
-- =====================================================================
SET NAMES utf8mb4;
SET time_zone = '+07:00';

DROP DATABASE IF EXISTS cinezone;
CREATE DATABASE cinezone CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE cinezone;

-- =====================================================================
-- PHẦN A. BẢNG
-- =====================================================================

-- 1. PHIM
CREATE TABLE phim (
  ma_phim          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ten_phim         VARCHAR(200) NOT NULL,
  dao_dien         VARCHAR(100) NOT NULL,
  dien_vien        VARCHAR(500) NULL,
  thoi_luong       SMALLINT UNSIGNED NOT NULL COMMENT 'phút',
  quoc_gia         VARCHAR(60)  NOT NULL,
  ngon_ngu         VARCHAR(60)  NOT NULL,
  phan_loai_tuoi   ENUM('P','K','T13','T16','T18') NOT NULL,
  ngay_khoi_chieu  DATE NOT NULL,
  ngay_ket_thuc    DATE NOT NULL,
  mo_ta            TEXT NULL,
  trang_thai       ENUM('SAP_CHIEU','DANG_CHIEU','NGUNG_CHIEU') NOT NULL DEFAULT 'SAP_CHIEU',
  CONSTRAINT pk_phim PRIMARY KEY (ma_phim),
  CONSTRAINT uq_phim_ten_ngay UNIQUE (ten_phim, ngay_khoi_chieu),
  CONSTRAINT ck_phim_thoi_luong CHECK (thoi_luong BETWEEN 1 AND 600),
  CONSTRAINT ck_phim_ngay CHECK (ngay_ket_thuc >= ngay_khoi_chieu)
) ENGINE=InnoDB;

-- 2. THỂ LOẠI
CREATE TABLE the_loai (
  ma_the_loai   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ten_the_loai  VARCHAR(60) NOT NULL,
  mo_ta         VARCHAR(255) NULL,
  CONSTRAINT pk_the_loai PRIMARY KEY (ma_the_loai),
  CONSTRAINT uq_the_loai_ten UNIQUE (ten_the_loai)
) ENGINE=InnoDB;

-- 3. PHIM - THỂ LOẠI (N-N)
CREATE TABLE phim_the_loai (
  ma_phim      INT UNSIGNED NOT NULL,
  ma_the_loai  INT UNSIGNED NOT NULL,
  CONSTRAINT pk_phim_the_loai PRIMARY KEY (ma_phim, ma_the_loai),
  CONSTRAINT fk_ptl_phim    FOREIGN KEY (ma_phim)     REFERENCES phim(ma_phim),
  CONSTRAINT fk_ptl_theloai FOREIGN KEY (ma_the_loai) REFERENCES the_loai(ma_the_loai)
) ENGINE=InnoDB;

-- 4. PHÒNG CHIẾU
CREATE TABLE phong_chieu (
  ma_phong    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ten_phong   VARCHAR(50) NOT NULL,
  loai_phong  ENUM('THUONG','3D','IMAX') NOT NULL DEFAULT 'THUONG',
  vi_tri      VARCHAR(100) NOT NULL,
  trang_thai  ENUM('HOAT_DONG','BAO_TRI') NOT NULL DEFAULT 'HOAT_DONG',
  mo_ta       VARCHAR(255) NULL,
  CONSTRAINT pk_phong_chieu PRIMARY KEY (ma_phong),
  CONSTRAINT uq_phong_ten UNIQUE (ten_phong)
) ENGINE=InnoDB;

-- 5. LOẠI GHẾ
CREATE TABLE loai_ghe (
  ma_loai_ghe   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ten_loai_ghe  VARCHAR(30) NOT NULL,
  suc_chua      TINYINT UNSIGNED NOT NULL COMMENT 'số chỗ người ngồi của 1 đơn vị ghế',
  mo_ta         VARCHAR(255) NULL,
  CONSTRAINT pk_loai_ghe PRIMARY KEY (ma_loai_ghe),
  CONSTRAINT uq_loai_ghe_ten UNIQUE (ten_loai_ghe),
  CONSTRAINT ck_loai_ghe_suc_chua CHECK (suc_chua BETWEEN 1 AND 4)
) ENGINE=InnoDB;

-- 6. GHẾ
CREATE TABLE ghe (
  ma_ghe            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ma_phong          INT UNSIGNED NOT NULL,
  ma_loai_ghe       INT UNSIGNED NOT NULL,
  hang_ghe          CHAR(1) NOT NULL,
  so_ghe            TINYINT UNSIGNED NOT NULL,
  trang_thai_vat_ly ENUM('HOAT_DONG','BAO_TRI_HU_HONG') NOT NULL DEFAULT 'HOAT_DONG',
  CONSTRAINT pk_ghe PRIMARY KEY (ma_ghe),
  CONSTRAINT uq_ghe_vi_tri UNIQUE (ma_phong, hang_ghe, so_ghe),
  CONSTRAINT fk_ghe_phong FOREIGN KEY (ma_phong)    REFERENCES phong_chieu(ma_phong),
  CONSTRAINT fk_ghe_loai  FOREIGN KEY (ma_loai_ghe) REFERENCES loai_ghe(ma_loai_ghe),
  CONSTRAINT ck_ghe_hang CHECK (hang_ghe REGEXP '^[A-Z]$'),
  CONSTRAINT ck_ghe_so   CHECK (so_ghe >= 1)
) ENGINE=InnoDB;

-- 10. NHÂN VIÊN (tạo trước vì suất chiếu tham chiếu)
CREATE TABLE nhan_vien (
  ma_nhan_vien  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ho_ten        VARCHAR(100) NOT NULL,
  dien_thoai    VARCHAR(15) NOT NULL,
  email         VARCHAR(100) NOT NULL,
  vai_tro_chinh ENUM('QUAN_LY','LICH_CHIEU','THU_NGAN','SOAT_VE','PHUC_VU') NOT NULL,
  ngay_vao_lam  DATE NOT NULL,
  trang_thai    ENUM('DANG_LAM','NGHI_VIEC') NOT NULL DEFAULT 'DANG_LAM',
  CONSTRAINT pk_nhan_vien PRIMARY KEY (ma_nhan_vien),
  CONSTRAINT uq_nv_dien_thoai UNIQUE (dien_thoai),
  CONSTRAINT uq_nv_email UNIQUE (email),
  CONSTRAINT ck_nv_dien_thoai CHECK (dien_thoai REGEXP '^0[0-9]{9}$'),
  CONSTRAINT ck_nv_email CHECK (email LIKE '%_@_%._%')
) ENGINE=InnoDB;

-- 9. KHÁCH HÀNG
CREATE TABLE khach_hang (
  ma_khach      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ho_ten        VARCHAR(100) NOT NULL,
  dien_thoai    VARCHAR(15) NOT NULL,
  email         VARCHAR(100) NULL,
  ngay_sinh     DATE NULL,
  gioi_tinh     ENUM('NAM','NU','KHAC') NULL,
  ngay_dang_ky  DATE NOT NULL,
  trang_thai    ENUM('HOAT_DONG','NGUNG') NOT NULL DEFAULT 'HOAT_DONG',
  CONSTRAINT pk_khach_hang PRIMARY KEY (ma_khach),
  CONSTRAINT uq_kh_dien_thoai UNIQUE (dien_thoai),
  CONSTRAINT uq_kh_email UNIQUE (email),
  CONSTRAINT ck_kh_dien_thoai CHECK (dien_thoai REGEXP '^0[0-9]{9}$'),
  CONSTRAINT ck_kh_email CHECK (email IS NULL OR email LIKE '%_@_%._%'),
  CONSTRAINT ck_kh_ngay CHECK (ngay_sinh IS NULL OR ngay_sinh < ngay_dang_ky)
) ENGINE=InnoDB;

-- 7. SUẤT CHIẾU
CREATE TABLE suat_chieu (
  ma_suat           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ma_phim           INT UNSIGNED NOT NULL,
  ma_phong          INT UNSIGNED NOT NULL,
  ma_nguoi_lap      INT UNSIGNED NOT NULL COMMENT 'nhân viên lập lịch',
  thoi_gian_bat_dau DATETIME NOT NULL,
  thoi_gian_ket_thuc DATETIME NOT NULL,
  dinh_dang         ENUM('2D','3D','IMAX') NOT NULL DEFAULT '2D',
  phien_ban         ENUM('PHU_DE','LONG_TIENG','NGUYEN_BAN') NOT NULL DEFAULT 'PHU_DE',
  trang_thai        ENUM('SAP_CHIEU','DANG_CHIEU','DA_KET_THUC','HUY') NOT NULL DEFAULT 'SAP_CHIEU',
  CONSTRAINT pk_suat_chieu PRIMARY KEY (ma_suat),
  CONSTRAINT uq_suat_phong_gio UNIQUE (ma_phong, thoi_gian_bat_dau),
  CONSTRAINT fk_suat_phim  FOREIGN KEY (ma_phim)      REFERENCES phim(ma_phim),
  CONSTRAINT fk_suat_phong FOREIGN KEY (ma_phong)     REFERENCES phong_chieu(ma_phong),
  CONSTRAINT fk_suat_nv    FOREIGN KEY (ma_nguoi_lap) REFERENCES nhan_vien(ma_nhan_vien),
  CONSTRAINT ck_suat_gio CHECK (thoi_gian_ket_thuc > thoi_gian_bat_dau)
) ENGINE=InnoDB;
CREATE INDEX idx_suat_phim_gio ON suat_chieu (ma_phim, thoi_gian_bat_dau);

-- 8. BẢNG GIÁ VÉ (N-N suất chiếu - loại ghế)
CREATE TABLE bang_gia_ve (
  ma_suat            INT UNSIGNED NOT NULL,
  ma_loai_ghe        INT UNSIGNED NOT NULL,
  gia_ve             DECIMAL(12,0) NOT NULL,
  thoi_diem_cap_nhat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT pk_bang_gia_ve PRIMARY KEY (ma_suat, ma_loai_ghe),
  CONSTRAINT fk_bg_suat FOREIGN KEY (ma_suat)     REFERENCES suat_chieu(ma_suat),
  CONSTRAINT fk_bg_loai FOREIGN KEY (ma_loai_ghe) REFERENCES loai_ghe(ma_loai_ghe),
  CONSTRAINT ck_bg_gia CHECK (gia_ve > 0)
) ENGINE=InnoDB;

-- 11. ĐƠN ĐẶT VÉ
CREATE TABLE don_dat_ve (
  ma_don            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ma_suat           INT UNSIGNED NOT NULL,
  ma_khach          INT UNSIGNED NULL,
  ma_nhan_vien_lap  INT UNSIGNED NULL,
  thoi_diem_tao     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  kenh_dat          ENUM('TAI_QUAY','TRUC_TUYEN') NOT NULL,
  han_giu_ghe       DATETIME NULL,
  trang_thai        ENUM('NHAP','DANG_GIU_GHE','CHO_THANH_TOAN','DA_THANH_TOAN','HOAN_TAT','HET_HAN','DA_HUY')
                    NOT NULL DEFAULT 'NHAP',
  ghi_chu           VARCHAR(255) NULL,
  CONSTRAINT pk_don_dat_ve PRIMARY KEY (ma_don),
  CONSTRAINT fk_don_suat  FOREIGN KEY (ma_suat)          REFERENCES suat_chieu(ma_suat),
  CONSTRAINT fk_don_khach FOREIGN KEY (ma_khach)         REFERENCES khach_hang(ma_khach),
  CONSTRAINT fk_don_nv    FOREIGN KEY (ma_nhan_vien_lap) REFERENCES nhan_vien(ma_nhan_vien),
  CONSTRAINT ck_don_kenh_nv CHECK (kenh_dat = 'TRUC_TUYEN' OR ma_nhan_vien_lap IS NOT NULL),
  CONSTRAINT ck_don_han CHECK (han_giu_ghe IS NULL OR han_giu_ghe > thoi_diem_tao),
  CONSTRAINT ck_don_han_bat_buoc CHECK (trang_thai NOT IN ('DANG_GIU_GHE','CHO_THANH_TOAN') OR han_giu_ghe IS NOT NULL)
) ENGINE=InnoDB;
CREATE INDEX idx_don_trang_thai_han ON don_dat_ve (trang_thai, han_giu_ghe);
CREATE INDEX idx_don_khach ON don_dat_ve (ma_khach);

-- 12. VÉ XEM PHIM (không lưu ma_suat: suất xác định qua đơn)
CREATE TABLE ve_xem_phim (
  ma_ve               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ma_don              BIGINT UNSIGNED NOT NULL,
  ma_ghe              INT UNSIGNED NOT NULL,
  don_gia_luc_dat     DECIMAL(12,0) NOT NULL,
  ma_qr               VARCHAR(64) NULL,
  thoi_diem_phat_hanh DATETIME NULL,
  trang_thai_ve       ENUM('GIU_CHO','DA_PHAT_HANH','DA_SU_DUNG','DA_HUY') NOT NULL DEFAULT 'GIU_CHO',
  CONSTRAINT pk_ve PRIMARY KEY (ma_ve),
  CONSTRAINT uq_ve_don_ghe UNIQUE (ma_don, ma_ghe),
  CONSTRAINT uq_ve_qr UNIQUE (ma_qr),
  CONSTRAINT fk_ve_don FOREIGN KEY (ma_don) REFERENCES don_dat_ve(ma_don),
  CONSTRAINT fk_ve_ghe FOREIGN KEY (ma_ghe) REFERENCES ghe(ma_ghe),
  CONSTRAINT ck_ve_gia CHECK (don_gia_luc_dat > 0),
  CONSTRAINT ck_ve_qr_trang_thai CHECK (
       (trang_thai_ve IN ('DA_PHAT_HANH','DA_SU_DUNG') AND ma_qr IS NOT NULL AND thoi_diem_phat_hanh IS NOT NULL)
    OR (trang_thai_ve IN ('GIU_CHO','DA_HUY') AND ma_qr IS NULL AND thoi_diem_phat_hanh IS NULL))
) ENGINE=InnoDB;
CREATE INDEX idx_ve_ghe ON ve_xem_phim (ma_ghe, trang_thai_ve);

-- 13. LƯỢT SOÁT VÉ
CREATE TABLE luot_soat_ve (
  ma_luot        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ma_ve          BIGINT UNSIGNED NOT NULL,
  ma_nhan_vien   INT UNSIGNED NOT NULL,
  thoi_diem      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ket_qua        ENUM('THANH_CONG','TU_CHOI') NOT NULL,
  ly_do_tu_choi  VARCHAR(100) NULL,
  -- cột sinh: chỉ khác NULL khi soát thành công -> UNIQUE = tối đa 1 lượt thành công / vé (RB08)
  ve_thanh_cong  BIGINT UNSIGNED GENERATED ALWAYS AS (IF(ket_qua = 'THANH_CONG', ma_ve, NULL)) VIRTUAL,
  CONSTRAINT pk_luot_soat PRIMARY KEY (ma_luot),
  CONSTRAINT uq_soat_mot_thanh_cong UNIQUE (ve_thanh_cong),
  CONSTRAINT fk_soat_ve FOREIGN KEY (ma_ve)        REFERENCES ve_xem_phim(ma_ve),
  CONSTRAINT fk_soat_nv FOREIGN KEY (ma_nhan_vien) REFERENCES nhan_vien(ma_nhan_vien),
  CONSTRAINT ck_soat_ly_do CHECK (
       (ket_qua = 'THANH_CONG' AND ly_do_tu_choi IS NULL)
    OR (ket_qua = 'TU_CHOI'    AND ly_do_tu_choi IS NOT NULL))
) ENGINE=InnoDB;
CREATE INDEX idx_soat_ve ON luot_soat_ve (ma_ve);

-- 14. LẦN THANH TOÁN
CREATE TABLE lan_thanh_toan (
  ma_lan              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ma_don              BIGINT UNSIGNED NOT NULL,
  phuong_thuc         ENUM('TIEN_MAT','CHUYEN_KHOAN','THE','VI_DIEN_TU') NOT NULL,
  so_tien             DECIMAL(12,0) NOT NULL,
  thoi_diem_bat_dau   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  thoi_diem_ket_thuc  DATETIME NULL,
  ket_qua             ENUM('DANG_XU_LY','THANH_CONG','THAT_BAI') NOT NULL DEFAULT 'DANG_XU_LY',
  ma_tham_chieu       VARCHAR(50) NULL,
  ma_nhan_vien        INT UNSIGNED NULL,
  -- cột sinh để ép "tối đa 1 lần thành công / đơn" (RB05) và "tối đa 1 lần đang xử lý / đơn"
  don_thanh_cong      BIGINT UNSIGNED GENERATED ALWAYS AS (IF(ket_qua = 'THANH_CONG', ma_don, NULL)) VIRTUAL,
  don_dang_xu_ly      BIGINT UNSIGNED GENERATED ALWAYS AS (IF(ket_qua = 'DANG_XU_LY', ma_don, NULL)) VIRTUAL,
  CONSTRAINT pk_lan_thanh_toan PRIMARY KEY (ma_lan),
  CONSTRAINT uq_tt_mot_thanh_cong UNIQUE (don_thanh_cong),
  CONSTRAINT uq_tt_mot_dang_xu_ly UNIQUE (don_dang_xu_ly),
  CONSTRAINT uq_tt_tham_chieu UNIQUE (ma_tham_chieu),
  CONSTRAINT fk_tt_don FOREIGN KEY (ma_don)       REFERENCES don_dat_ve(ma_don),
  CONSTRAINT fk_tt_nv  FOREIGN KEY (ma_nhan_vien) REFERENCES nhan_vien(ma_nhan_vien),
  CONSTRAINT ck_tt_so_tien CHECK (so_tien > 0),
  CONSTRAINT ck_tt_thoi_gian CHECK (
       (ket_qua = 'DANG_XU_LY' AND thoi_diem_ket_thuc IS NULL)
    OR (ket_qua <> 'DANG_XU_LY' AND thoi_diem_ket_thuc IS NOT NULL AND thoi_diem_ket_thuc >= thoi_diem_bat_dau)),
  CONSTRAINT ck_tt_tien_mat_nv CHECK (phuong_thuc <> 'TIEN_MAT' OR ma_nhan_vien IS NOT NULL)
) ENGINE=InnoDB;
CREATE INDEX idx_tt_don ON lan_thanh_toan (ma_don, ket_qua);

-- 15. LỊCH SỬ TRẠNG THÁI ĐƠN
CREATE TABLE lich_su_trang_thai_don (
  ma_su_kien        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ma_don            BIGINT UNSIGNED NOT NULL,
  trang_thai_truoc  ENUM('NHAP','DANG_GIU_GHE','CHO_THANH_TOAN','DA_THANH_TOAN','HOAN_TAT','HET_HAN','DA_HUY') NULL,
  trang_thai_sau    ENUM('NHAP','DANG_GIU_GHE','CHO_THANH_TOAN','DA_THANH_TOAN','HOAN_TAT','HET_HAN','DA_HUY') NOT NULL,
  thoi_diem         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  nguon             ENUM('TAI_QUAY','TRUC_TUYEN','HE_THONG') NOT NULL,
  ma_nhan_vien      INT UNSIGNED NULL,
  ly_do             VARCHAR(255) NULL,
  CONSTRAINT pk_lich_su PRIMARY KEY (ma_su_kien),
  CONSTRAINT fk_ls_don FOREIGN KEY (ma_don)       REFERENCES don_dat_ve(ma_don),
  CONSTRAINT fk_ls_nv  FOREIGN KEY (ma_nhan_vien) REFERENCES nhan_vien(ma_nhan_vien),
  CONSTRAINT ck_ls_khac CHECK (trang_thai_truoc IS NULL OR trang_thai_truoc <> trang_thai_sau),
  CONSTRAINT ck_ls_nguon_nv CHECK (
       (nguon = 'TAI_QUAY' AND ma_nhan_vien IS NOT NULL)
    OR (nguon <> 'TAI_QUAY' AND ma_nhan_vien IS NULL))
) ENGINE=InnoDB;
CREATE INDEX idx_ls_don_gio ON lich_su_trang_thai_don (ma_don, thoi_diem);

-- 16. MẶT HÀNG ĐỒ ĂN
CREATE TABLE mat_hang_do_an (
  ma_mat_hang  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ten_mat_hang VARCHAR(100) NOT NULL,
  loai         ENUM('BAP','NUOC','DO_AN_NHE','COMBO') NOT NULL,
  gia_hien_tai DECIMAL(12,0) NOT NULL,
  trang_thai   ENUM('DANG_BAN','NGUNG_BAN') NOT NULL DEFAULT 'DANG_BAN',
  CONSTRAINT pk_mat_hang PRIMARY KEY (ma_mat_hang),
  CONSTRAINT uq_mat_hang_ten UNIQUE (ten_mat_hang),
  CONSTRAINT ck_mat_hang_gia CHECK (gia_hien_tai >= 0)
) ENGINE=InnoDB;

-- 17. CHI TIẾT ĐỒ ĂN (N-N đơn - mặt hàng)
CREATE TABLE chi_tiet_do_an (
  ma_don          BIGINT UNSIGNED NOT NULL,
  ma_mat_hang     INT UNSIGNED NOT NULL,
  so_luong        INT NOT NULL,
  don_gia_luc_ban DECIMAL(12,0) NOT NULL,
  CONSTRAINT pk_chi_tiet_do_an PRIMARY KEY (ma_don, ma_mat_hang),
  CONSTRAINT fk_ct_don FOREIGN KEY (ma_don)      REFERENCES don_dat_ve(ma_don),
  CONSTRAINT fk_ct_mh  FOREIGN KEY (ma_mat_hang) REFERENCES mat_hang_do_an(ma_mat_hang),
  CONSTRAINT ck_ct_so_luong CHECK (so_luong > 0),
  CONSTRAINT ck_ct_gia CHECK (don_gia_luc_ban >= 0)
) ENGINE=InnoDB;

-- =====================================================================
-- PHẦN B-D. HÀM, TRIGGER, THỦ TỤC
-- =====================================================================
DELIMITER $$

-- ---- B. Hàm tiện ích -------------------------------------------------
CREATE FUNCTION fn_gia_tri_don(p_ma_don BIGINT UNSIGNED) RETURNS DECIMAL(14,0)
READS SQL DATA
BEGIN
  DECLARE v_ve DECIMAL(14,0) DEFAULT 0;
  DECLARE v_an DECIMAL(14,0) DEFAULT 0;
  SELECT IFNULL(SUM(don_gia_luc_dat),0) INTO v_ve
    FROM ve_xem_phim WHERE ma_don = p_ma_don AND trang_thai_ve <> 'DA_HUY';
  SELECT IFNULL(SUM(so_luong * don_gia_luc_ban),0) INTO v_an
    FROM chi_tiet_do_an WHERE ma_don = p_ma_don;
  RETURN v_ve + v_an;
END$$

CREATE FUNCTION fn_ghe(p_phong INT UNSIGNED, p_hang CHAR(1), p_so INT) RETURNS INT UNSIGNED
READS SQL DATA
BEGIN
  RETURN (SELECT ma_ghe FROM ghe WHERE ma_phong = p_phong AND hang_ghe = p_hang AND so_ghe = p_so);
END$$

-- ---- Kiểm tra suất chiếu (dùng chung cho INSERT/UPDATE) -----------------
-- Chống trùng lịch trong cùng phòng (khoảng thời gian chồng lấn bị từ chối, liền kề được chấp nhận)
CREATE PROCEDURE sp_kiem_tra_suat(IN p_ma_suat INT UNSIGNED, IN p_phim INT UNSIGNED, IN p_phong INT UNSIGNED,
                                  IN p_bd DATETIME, IN p_kt DATETIME, IN p_tt VARCHAR(20))
BEGIN
  DECLARE v_tl SMALLINT UNSIGNED;
  DECLARE v_nkc DATE;
  DECLARE v_nkt DATE;
  DECLARE v_tt_phong VARCHAR(20);
  DECLARE v_dem INT DEFAULT 0;
  IF p_tt <> 'HUY' THEN
    -- khóa dòng phòng để các phiên lập lịch cùng phòng chạy tuần tự (RB12)
    SELECT trang_thai INTO v_tt_phong FROM phong_chieu WHERE ma_phong = p_phong FOR UPDATE;
    SELECT thoi_luong, ngay_khoi_chieu, ngay_ket_thuc INTO v_tl, v_nkc, v_nkt FROM phim WHERE ma_phim = p_phim;
    IF v_tt_phong <> 'HOAT_DONG' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phòng chiếu đang bảo trì, không thể lập suất chiếu';
    END IF;
    IF TIMESTAMPDIFF(MINUTE, p_bd, p_kt) < v_tl THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Thời gian suất chiếu ngắn hơn thời lượng phim';
    END IF;
    IF DATE(p_bd) < v_nkc OR DATE(p_bd) > v_nkt THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suất chiếu nằm ngoài thời gian khai thác của phim';
    END IF;
    SELECT COUNT(*) INTO v_dem FROM suat_chieu
     WHERE ma_phong = p_phong AND trang_thai <> 'HUY' AND ma_suat <> IFNULL(p_ma_suat, 0)
       AND thoi_gian_bat_dau < p_kt AND thoi_gian_ket_thuc > p_bd
       FOR UPDATE;
    IF v_dem > 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Trùng lịch chiếu trong cùng phòng';
    END IF;
  END IF;
END$$

-- ---- C. TRIGGER -------------------------------------------------------

-- C1. SUẤT CHIẾU
CREATE TRIGGER trg_suat_bi BEFORE INSERT ON suat_chieu FOR EACH ROW
BEGIN
  CALL sp_kiem_tra_suat(NULL, NEW.ma_phim, NEW.ma_phong, NEW.thoi_gian_bat_dau, NEW.thoi_gian_ket_thuc, NEW.trang_thai);
END$$

CREATE TRIGGER trg_suat_bu BEFORE UPDATE ON suat_chieu FOR EACH ROW
BEGIN
  IF NEW.trang_thai <> OLD.trang_thai THEN
    IF NOT ( (OLD.trang_thai = 'SAP_CHIEU' AND NEW.trang_thai IN ('DANG_CHIEU','DA_KET_THUC','HUY'))
          OR (OLD.trang_thai = 'DANG_CHIEU' AND NEW.trang_thai = 'DA_KET_THUC') ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chuyển trạng thái suất chiếu không hợp lệ';
    END IF;
  END IF;
  IF NEW.ma_phim <> OLD.ma_phim OR NEW.ma_phong <> OLD.ma_phong
     OR NEW.thoi_gian_bat_dau <> OLD.thoi_gian_bat_dau OR NEW.thoi_gian_ket_thuc <> OLD.thoi_gian_ket_thuc THEN
    CALL sp_kiem_tra_suat(OLD.ma_suat, NEW.ma_phim, NEW.ma_phong, NEW.thoi_gian_bat_dau, NEW.thoi_gian_ket_thuc, NEW.trang_thai);
  END IF;
END$$

-- C2. ĐƠN ĐẶT VÉ
CREATE TRIGGER trg_don_bi BEFORE INSERT ON don_dat_ve FOR EACH ROW
BEGIN
  DECLARE v_tt VARCHAR(20);
  IF IFNULL(@seed_mode,0) = 0 THEN
    SELECT trang_thai INTO v_tt FROM suat_chieu WHERE ma_suat = NEW.ma_suat;
    IF v_tt IS NULL OR v_tt NOT IN ('SAP_CHIEU','DANG_CHIEU') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suất chiếu không tồn tại hoặc không còn nhận đặt vé';
    END IF;
    IF NEW.trang_thai <> 'NHAP' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn mới phải ở trạng thái Nháp';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_don_bu BEFORE UPDATE ON don_dat_ve FOR EACH ROW
BEGIN
  DECLARE v_dem INT DEFAULT 0;
  DECLARE v_tt_suat VARCHAR(20);
  DECLARE v_tien DECIMAL(12,0);
  IF NEW.ma_suat <> OLD.ma_suat THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn chỉ thuộc đúng một suất chiếu, không được đổi suất';
  END IF;
  IF NEW.trang_thai <> OLD.trang_thai THEN
    IF OLD.trang_thai IN ('DA_THANH_TOAN','HOAN_TAT') AND NEW.trang_thai = 'DA_HUY' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB10: Không cho phép hủy đơn đã thanh toán thành công';
    END IF;
    IF NOT ( (OLD.trang_thai = 'NHAP'           AND NEW.trang_thai IN ('DANG_GIU_GHE','DA_HUY'))
          OR (OLD.trang_thai = 'DANG_GIU_GHE'   AND NEW.trang_thai IN ('CHO_THANH_TOAN','HET_HAN','DA_HUY'))
          OR (OLD.trang_thai = 'CHO_THANH_TOAN' AND NEW.trang_thai IN ('DA_THANH_TOAN','HET_HAN','DA_HUY'))
          OR (OLD.trang_thai = 'DA_THANH_TOAN'  AND NEW.trang_thai = 'HOAN_TAT') ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chuyển trạng thái đơn không hợp lệ';
    END IF;
    IF NEW.trang_thai IN ('DANG_GIU_GHE','CHO_THANH_TOAN') THEN
      SELECT COUNT(*) INTO v_dem FROM ve_xem_phim WHERE ma_don = OLD.ma_don AND trang_thai_ve <> 'DA_HUY';
      IF v_dem = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn phải có ít nhất một vé hợp lệ';
      END IF;
    END IF;
    IF NEW.trang_thai IN ('HET_HAN','DA_HUY') THEN
      SELECT COUNT(*) INTO v_dem FROM lan_thanh_toan
       WHERE ma_don = OLD.ma_don AND ket_qua IN ('DANG_XU_LY','THANH_CONG') FOR SHARE;
      IF v_dem > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn đang có giao dịch xử lý hoặc đã thanh toán, không thể hủy/hết hạn';
      END IF;
    END IF;
    IF NEW.trang_thai = 'HET_HAN' THEN
      SELECT trang_thai INTO v_tt_suat FROM suat_chieu WHERE ma_suat = OLD.ma_suat;
      IF NOT ((OLD.han_giu_ghe IS NOT NULL AND OLD.han_giu_ghe < NOW()) OR v_tt_suat = 'DA_KET_THUC') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn chưa quá hạn giữ ghế';
      END IF;
    END IF;
    IF NEW.trang_thai = 'DA_THANH_TOAN' THEN
      SELECT COUNT(*), IFNULL(MAX(so_tien),0) INTO v_dem, v_tien FROM lan_thanh_toan
       WHERE ma_don = OLD.ma_don AND ket_qua = 'THANH_CONG';
      IF v_dem <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn chưa có lần thanh toán thành công';
      END IF;
      IF v_tien <> fn_gia_tri_don(OLD.ma_don) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số tiền thanh toán khác giá trị đơn';
      END IF;
    END IF;
    IF NEW.trang_thai = 'HOAN_TAT' THEN
      SELECT trang_thai INTO v_tt_suat FROM suat_chieu WHERE ma_suat = OLD.ma_suat;
      SELECT COUNT(*) INTO v_dem FROM ve_xem_phim WHERE ma_don = OLD.ma_don AND trang_thai_ve = 'GIU_CHO';
      IF v_tt_suat <> 'DA_KET_THUC' OR v_dem > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ hoàn tất đơn khi suất đã kết thúc và vé đã phát hành đủ';
      END IF;
    END IF;
  END IF;
END$$

-- Ghi lịch sử trạng thái + giải phóng ghế khi đơn hủy / hết hạn (RB04)
CREATE TRIGGER trg_don_ai AFTER INSERT ON don_dat_ve FOR EACH ROW
BEGIN
  IF IFNULL(@seed_mode,0) = 0 THEN
    INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
    VALUES (NEW.ma_don, NULL, NEW.trang_thai, NEW.thoi_diem_tao, NEW.kenh_dat,
            IF(NEW.kenh_dat = 'TAI_QUAY', NEW.ma_nhan_vien_lap, NULL), 'Tạo đơn');
  END IF;
END$$

CREATE TRIGGER trg_don_au AFTER UPDATE ON don_dat_ve FOR EACH ROW
BEGIN
  DECLARE v_nguon VARCHAR(20);
  IF NEW.trang_thai <> OLD.trang_thai THEN
    IF IFNULL(@seed_mode,0) = 0 THEN
      SET v_nguon = IFNULL(@ctx_nguon, NEW.kenh_dat);
      INSERT INTO lich_su_trang_thai_don (ma_don, trang_thai_truoc, trang_thai_sau, thoi_diem, nguon, ma_nhan_vien, ly_do)
      VALUES (NEW.ma_don, OLD.trang_thai, NEW.trang_thai, NOW(), v_nguon,
              IF(v_nguon = 'TAI_QUAY', IFNULL(@ctx_nv, NEW.ma_nhan_vien_lap), NULL), @ctx_ly_do);
    END IF;
    IF NEW.trang_thai IN ('HET_HAN','DA_HUY') THEN
      UPDATE ve_xem_phim SET trang_thai_ve = 'DA_HUY'
       WHERE ma_don = NEW.ma_don AND trang_thai_ve = 'GIU_CHO';
    END IF;
  END IF;
END$$

-- C3. VÉ XEM PHIM
CREATE TRIGGER trg_ve_bi BEFORE INSERT ON ve_xem_phim FOR EACH ROW
BEGIN
  DECLARE v_suat INT UNSIGNED;
  DECLARE v_tt_don VARCHAR(20);
  DECLARE v_phong_suat INT UNSIGNED;
  DECLARE v_tt_suat VARCHAR(20);
  DECLARE v_phong_ghe INT UNSIGNED;
  DECLARE v_loai INT UNSIGNED;
  DECLARE v_tt_ghe VARCHAR(20);
  DECLARE v_tt_phong VARCHAR(20);
  DECLARE v_gia DECIMAL(12,0);
  DECLARE v_trung INT DEFAULT 0;

  SELECT ma_suat, trang_thai INTO v_suat, v_tt_don FROM don_dat_ve WHERE ma_don = NEW.ma_don;
  -- Khóa dòng suất chiếu: mọi thao tác giữ ghế trong cùng suất đi qua đây tuần tự (RB02, RB12)
  SELECT ma_phong, trang_thai INTO v_phong_suat, v_tt_suat FROM suat_chieu WHERE ma_suat = v_suat FOR UPDATE;
  SELECT ma_phong, ma_loai_ghe, trang_thai_vat_ly INTO v_phong_ghe, v_loai, v_tt_ghe FROM ghe WHERE ma_ghe = NEW.ma_ghe;

  IF v_phong_ghe IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ghế không tồn tại';
  END IF;
  IF v_phong_ghe <> v_phong_suat THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB01: Ghế không thuộc phòng chiếu của suất chiếu trong đơn';
  END IF;
  IF v_tt_ghe <> 'HOAT_DONG' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ghế đang bảo trì/hư hỏng, không được đặt';
  END IF;
  SELECT trang_thai INTO v_tt_phong FROM phong_chieu WHERE ma_phong = v_phong_ghe;
  IF v_tt_phong <> 'HOAT_DONG' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phòng chiếu đang bảo trì, không được đặt';
  END IF;
  SELECT gia_ve INTO v_gia FROM bang_gia_ve WHERE ma_suat = v_suat AND ma_loai_ghe = v_loai;
  IF v_gia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suất chiếu chưa có giá vé cho loại ghế này';
  END IF;

  IF IFNULL(@seed_mode,0) = 0 THEN
    IF v_tt_don NOT IN ('NHAP','DANG_GIU_GHE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ thêm vé vào đơn Nháp hoặc Đang giữ ghế';
    END IF;
    IF v_tt_suat NOT IN ('SAP_CHIEU','DANG_CHIEU') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suất chiếu không còn nhận đặt vé';
    END IF;
    IF NEW.trang_thai_ve <> 'GIU_CHO' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB06: Vé mới tạo phải ở trạng thái Giữ chỗ';
    END IF;
    IF NEW.don_gia_luc_dat <> v_gia THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB09: Đơn giá vé phải bằng giá hiện hành tại thời điểm đặt';
    END IF;
  END IF;

  IF NEW.trang_thai_ve <> 'DA_HUY' THEN
    SELECT COUNT(*) INTO v_trung
      FROM ve_xem_phim v JOIN don_dat_ve d ON d.ma_don = v.ma_don
     WHERE d.ma_suat = v_suat AND v.ma_ghe = NEW.ma_ghe AND v.trang_thai_ve <> 'DA_HUY'
       FOR UPDATE;
    IF v_trung > 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB02: Ghế đã được giữ hoặc bán trong suất chiếu này';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_ve_bu BEFORE UPDATE ON ve_xem_phim FOR EACH ROW
BEGIN
  DECLARE v_dem INT DEFAULT 0;
  IF NEW.ma_don <> OLD.ma_don OR NEW.ma_ghe <> OLD.ma_ghe OR NEW.don_gia_luc_dat <> OLD.don_gia_luc_dat THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB09: Không được sửa đơn, ghế hoặc đơn giá của vé đã tạo';
  END IF;
  IF OLD.ma_qr IS NOT NULL AND NOT (NEW.ma_qr <=> OLD.ma_qr) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không được đổi mã QR đã phát hành';
  END IF;
  IF NEW.trang_thai_ve <> OLD.trang_thai_ve THEN
    IF NOT ( (OLD.trang_thai_ve = 'GIU_CHO' AND NEW.trang_thai_ve IN ('DA_PHAT_HANH','DA_HUY'))
          OR (OLD.trang_thai_ve = 'DA_PHAT_HANH' AND NEW.trang_thai_ve = 'DA_SU_DUNG') ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chuyển trạng thái vé không hợp lệ';
    END IF;
    IF NEW.trang_thai_ve = 'DA_PHAT_HANH' THEN
      SELECT COUNT(*) INTO v_dem FROM lan_thanh_toan WHERE ma_don = OLD.ma_don AND ket_qua = 'THANH_CONG';
      IF v_dem = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB06: Chỉ phát hành vé sau khi đơn thanh toán thành công';
      END IF;
    END IF;
  END IF;
END$$

-- C4. LẦN THANH TOÁN
CREATE TRIGGER trg_tt_bi BEFORE INSERT ON lan_thanh_toan FOR EACH ROW
BEGIN
  DECLARE v_tt VARCHAR(20);
  IF IFNULL(@seed_mode,0) = 0 THEN
    SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = NEW.ma_don;
    IF v_tt IS NULL OR v_tt <> 'CHO_THANH_TOAN' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ thanh toán cho đơn ở trạng thái Chờ thanh toán';
    END IF;
    IF NEW.ket_qua <> 'DANG_XU_LY' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lần thanh toán mới phải bắt đầu ở trạng thái Đang xử lý';
    END IF;
    IF NEW.so_tien <> fn_gia_tri_don(NEW.ma_don) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số tiền thanh toán phải bằng giá trị đơn';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_tt_bu BEFORE UPDATE ON lan_thanh_toan FOR EACH ROW
BEGIN
  IF OLD.ket_qua <> 'DANG_XU_LY' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lần thanh toán đã có kết quả, không được sửa';
  END IF;
  IF NEW.ma_don <> OLD.ma_don OR NEW.so_tien <> OLD.so_tien OR NEW.phuong_thuc <> OLD.phuong_thuc THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không được sửa đơn, số tiền hoặc phương thức của lần thanh toán';
  END IF;
  IF NEW.ket_qua = 'THANH_CONG' AND NEW.so_tien <> fn_gia_tri_don(NEW.ma_don) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số tiền thanh toán khác giá trị đơn';
  END IF;
END$$

-- C5. LƯỢT SOÁT VÉ
CREATE TRIGGER trg_soat_bi BEFORE INSERT ON luot_soat_ve FOR EACH ROW
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE v_suat INT UNSIGNED;
  DECLARE v_bd DATETIME;
  DECLARE v_kt DATETIME;
  IF NEW.ket_qua = 'THANH_CONG' THEN
    SELECT v.trang_thai_ve, d.ma_suat INTO v_tt, v_suat
      FROM ve_xem_phim v JOIN don_dat_ve d ON d.ma_don = v.ma_don WHERE v.ma_ve = NEW.ma_ve;
    IF v_tt IS NULL OR v_tt <> 'DA_PHAT_HANH' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ soát thành công vé ở trạng thái Đã phát hành';
    END IF;
    SELECT thoi_gian_bat_dau, thoi_gian_ket_thuc INTO v_bd, v_kt FROM suat_chieu WHERE ma_suat = v_suat;
    IF NEW.thoi_diem < v_bd - INTERVAL 30 MINUTE OR NEW.thoi_diem > v_kt THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ngoài khung giờ cho phép vào phòng chiếu';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_soat_ai AFTER INSERT ON luot_soat_ve FOR EACH ROW
BEGIN
  IF NEW.ket_qua = 'THANH_CONG' THEN
    UPDATE ve_xem_phim SET trang_thai_ve = 'DA_SU_DUNG' WHERE ma_ve = NEW.ma_ve AND trang_thai_ve = 'DA_PHAT_HANH';
  END IF;
END$$

CREATE TRIGGER trg_soat_bu BEFORE UPDATE ON luot_soat_ve FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB11: Không được sửa lượt soát vé đã ghi nhận';
END$$

-- C6. CHI TIẾT ĐỒ ĂN
CREATE TRIGGER trg_ct_bi BEFORE INSERT ON chi_tiet_do_an FOR EACH ROW
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE v_gia DECIMAL(12,0);
  DECLARE v_tt_mh VARCHAR(20);
  IF IFNULL(@seed_mode,0) = 0 THEN
    SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = NEW.ma_don;
    IF v_tt IS NULL OR v_tt NOT IN ('NHAP','DANG_GIU_GHE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ thêm đồ ăn vào đơn Nháp hoặc Đang giữ ghế';
    END IF;
    SELECT gia_hien_tai, trang_thai INTO v_gia, v_tt_mh FROM mat_hang_do_an WHERE ma_mat_hang = NEW.ma_mat_hang;
    IF v_tt_mh IS NULL OR v_tt_mh <> 'DANG_BAN' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mặt hàng không tồn tại hoặc ngừng bán';
    END IF;
    IF NEW.don_gia_luc_ban <> v_gia THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB09: Đơn giá đồ ăn phải bằng giá bán hiện hành lúc chốt';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_ct_bu BEFORE UPDATE ON chi_tiet_do_an FOR EACH ROW
BEGIN
  DECLARE v_tt VARCHAR(20);
  IF NEW.ma_don <> OLD.ma_don OR NEW.ma_mat_hang <> OLD.ma_mat_hang OR NEW.don_gia_luc_ban <> OLD.don_gia_luc_ban THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB09: Không được sửa khóa hoặc đơn giá lúc bán của dòng đồ ăn';
  END IF;
  IF IFNULL(@seed_mode,0) = 0 THEN
    SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = OLD.ma_don;
    IF v_tt NOT IN ('NHAP','DANG_GIU_GHE') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn đã chốt, không được sửa đồ ăn';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_ct_bd BEFORE DELETE ON chi_tiet_do_an FOR EACH ROW
BEGIN
  DECLARE v_tt VARCHAR(20);
  SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = OLD.ma_don;
  IF v_tt NOT IN ('NHAP','DANG_GIU_GHE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn đã chốt, không được xóa đồ ăn';
  END IF;
END$$

-- C7. RB11 - KHÔNG XÓA dữ liệu giao dịch đã phát sinh
CREATE TRIGGER trg_don_bd BEFORE DELETE ON don_dat_ve FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB11: Không được xóa đơn đặt vé';
END$$
CREATE TRIGGER trg_ve_bd BEFORE DELETE ON ve_xem_phim FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB11: Không được xóa vé xem phim';
END$$
CREATE TRIGGER trg_tt_bd BEFORE DELETE ON lan_thanh_toan FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB11: Không được xóa lần thanh toán';
END$$
CREATE TRIGGER trg_soat_bd BEFORE DELETE ON luot_soat_ve FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB11: Không được xóa lượt soát vé';
END$$
CREATE TRIGGER trg_ls_bd BEFORE DELETE ON lich_su_trang_thai_don FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB11: Không được xóa lịch sử trạng thái đơn';
END$$
CREATE TRIGGER trg_ls_bu BEFORE UPDATE ON lich_su_trang_thai_don FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RB11: Không được sửa lịch sử trạng thái đơn';
END$$

-- ---- D. THỦ TỤC NGHIỆP VỤ ---------------------------------------------

-- D1. Tạo đơn (Nháp)
CREATE PROCEDURE sp_tao_don(IN p_suat INT UNSIGNED, IN p_khach INT UNSIGNED, IN p_nv INT UNSIGNED,
                            IN p_kenh VARCHAR(20), OUT p_ma_don BIGINT UNSIGNED)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO don_dat_ve (ma_suat, ma_khach, ma_nhan_vien_lap, kenh_dat)
  VALUES (p_suat, p_khach, p_nv, p_kenh);
  SET p_ma_don = LAST_INSERT_ID();
  COMMIT;
END$$

-- D2. Giữ ghế (RB02, RB03, RB12): khóa đơn -> trigger khóa suất -> kiểm tra trùng -> chèn vé
CREATE PROCEDURE sp_giu_ghe(IN p_don BIGINT UNSIGNED, IN p_ghe INT UNSIGNED)
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE v_gia DECIMAL(12,0);
  DECLARE c_phut_giu INT DEFAULT 10;                 -- RB03: 10 phút
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = p_don FOR UPDATE;
  IF v_tt IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn không tồn tại';
  END IF;
  IF v_tt NOT IN ('NHAP','DANG_GIU_GHE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ giữ ghế cho đơn Nháp hoặc Đang giữ ghế';
  END IF;
  SELECT b.gia_ve INTO v_gia
    FROM don_dat_ve d JOIN ghe g ON g.ma_ghe = p_ghe
    JOIN bang_gia_ve b ON b.ma_suat = d.ma_suat AND b.ma_loai_ghe = g.ma_loai_ghe
   WHERE d.ma_don = p_don;
  IF v_gia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suất chiếu chưa có giá vé cho loại ghế này hoặc ghế không tồn tại';
  END IF;
  INSERT INTO ve_xem_phim (ma_don, ma_ghe, don_gia_luc_dat) VALUES (p_don, p_ghe, v_gia);
  IF v_tt = 'NHAP' THEN
    UPDATE don_dat_ve SET trang_thai = 'DANG_GIU_GHE', han_giu_ghe = NOW() + INTERVAL c_phut_giu MINUTE
     WHERE ma_don = p_don;
  END IF;
  COMMIT;
END$$

-- D3. Thêm đồ ăn (chốt đơn giá tại thời điểm thêm)
CREATE PROCEDURE sp_them_do_an(IN p_don BIGINT UNSIGNED, IN p_mat_hang INT UNSIGNED, IN p_so_luong INT)
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE v_gia DECIMAL(12,0);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  IF p_so_luong IS NULL OR p_so_luong <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số lượng đồ ăn phải lớn hơn 0';
  END IF;
  START TRANSACTION;
  SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = p_don FOR UPDATE;
  SELECT gia_hien_tai INTO v_gia FROM mat_hang_do_an WHERE ma_mat_hang = p_mat_hang AND trang_thai = 'DANG_BAN';
  IF v_gia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mặt hàng không tồn tại hoặc ngừng bán';
  END IF;
  INSERT INTO chi_tiet_do_an (ma_don, ma_mat_hang, so_luong, don_gia_luc_ban)
  VALUES (p_don, p_mat_hang, p_so_luong, v_gia)
  ON DUPLICATE KEY UPDATE so_luong = so_luong + VALUES(so_luong);
  COMMIT;
END$$

-- D4. Chốt đơn (kèm tùy chọn một dòng đồ ăn) - lỗi bất kỳ => ROLLBACK toàn bộ (KT13)
CREATE PROCEDURE sp_chot_don_kem_do_an(IN p_don BIGINT UNSIGNED, IN p_mat_hang INT UNSIGNED, IN p_so_luong INT)
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE v_han DATETIME;
  DECLARE v_gia DECIMAL(12,0);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT trang_thai, han_giu_ghe INTO v_tt, v_han FROM don_dat_ve WHERE ma_don = p_don FOR UPDATE;
  IF v_tt IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn không tồn tại';
  END IF;
  IF v_tt <> 'DANG_GIU_GHE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ chốt đơn đang ở trạng thái Đang giữ ghế';
  END IF;
  IF v_han < NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn đã quá hạn giữ ghế';
  END IF;
  IF p_mat_hang IS NOT NULL THEN
    SELECT gia_hien_tai INTO v_gia FROM mat_hang_do_an WHERE ma_mat_hang = p_mat_hang AND trang_thai = 'DANG_BAN';
    IF v_gia IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mặt hàng không tồn tại hoặc ngừng bán';
    END IF;
    INSERT INTO chi_tiet_do_an (ma_don, ma_mat_hang, so_luong, don_gia_luc_ban)
    VALUES (p_don, p_mat_hang, p_so_luong, v_gia)
    ON DUPLICATE KEY UPDATE so_luong = so_luong + VALUES(so_luong);
  END IF;
  UPDATE don_dat_ve SET trang_thai = 'CHO_THANH_TOAN' WHERE ma_don = p_don;
  COMMIT;
END$$

CREATE PROCEDURE sp_chot_don(IN p_don BIGINT UNSIGNED)
BEGIN
  CALL sp_chot_don_kem_do_an(p_don, NULL, NULL);
END$$

-- D5. Bắt đầu một lần thanh toán (RB05, RB12)
CREATE PROCEDURE sp_bat_dau_thanh_toan(IN p_don BIGINT UNSIGNED, IN p_phuong_thuc VARCHAR(20),
                                       IN p_so_tien DECIMAL(12,0), IN p_ma_tham_chieu VARCHAR(50),
                                       IN p_nv INT UNSIGNED, OUT p_ma_lan BIGINT UNSIGNED)
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE v_han DATETIME;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT trang_thai, han_giu_ghe INTO v_tt, v_han FROM don_dat_ve WHERE ma_don = p_don FOR UPDATE;
  IF v_tt IS NULL OR v_tt <> 'CHO_THANH_TOAN' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chỉ thanh toán cho đơn ở trạng thái Chờ thanh toán';
  END IF;
  IF v_han < NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn đã quá hạn giữ ghế, không nhận lần thanh toán mới';
  END IF;
  INSERT INTO lan_thanh_toan (ma_don, phuong_thuc, so_tien, thoi_diem_bat_dau, ket_qua, ma_tham_chieu, ma_nhan_vien)
  VALUES (p_don, p_phuong_thuc, p_so_tien, NOW(), 'DANG_XU_LY', p_ma_tham_chieu, p_nv);
  SET p_ma_lan = LAST_INSERT_ID();
  COMMIT;
END$$

-- D6. Ghi kết quả thanh toán. Idempotent: gửi lại cùng kết quả không thu / phát hành QR lần hai (KT08)
CREATE PROCEDURE sp_ket_thuc_thanh_toan(IN p_ma_lan BIGINT UNSIGNED, IN p_ket_qua VARCHAR(20))
BEGIN
  DECLARE v_don BIGINT UNSIGNED;
  DECLARE v_kq VARCHAR(20);
  DECLARE v_tt VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  IF p_ket_qua NOT IN ('THANH_CONG','THAT_BAI') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kết quả thanh toán phải là THANH_CONG hoặc THAT_BAI';
  END IF;
  SELECT ma_don INTO v_don FROM lan_thanh_toan WHERE ma_lan = p_ma_lan;
  IF v_don IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lần thanh toán không tồn tại';
  END IF;
  START TRANSACTION;
  SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = v_don FOR UPDATE;          -- khóa đơn trước
  SELECT ket_qua INTO v_kq FROM lan_thanh_toan WHERE ma_lan = p_ma_lan FOR UPDATE;      -- rồi khóa lần thanh toán
  IF v_kq <> 'DANG_XU_LY' THEN
    IF v_kq <> p_ket_qua THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lần thanh toán đã có kết quả khác, không được ghi đè';
    END IF;
    -- gửi lại cùng kết quả: không làm gì thêm
  ELSE
    UPDATE lan_thanh_toan SET ket_qua = p_ket_qua, thoi_diem_ket_thuc = NOW() WHERE ma_lan = p_ma_lan;
    IF p_ket_qua = 'THANH_CONG' THEN
      UPDATE don_dat_ve SET trang_thai = 'DA_THANH_TOAN' WHERE ma_don = v_don;
      UPDATE ve_xem_phim
         SET trang_thai_ve = 'DA_PHAT_HANH',
             ma_qr = CONCAT('CZ', LPAD(ma_ve, 8, '0'), '-', UPPER(SUBSTRING(REPLACE(UUID(), '-', ''), 1, 10))),
             thoi_diem_phat_hanh = NOW()
       WHERE ma_don = v_don AND trang_thai_ve = 'GIU_CHO';
    END IF;
  END IF;
  COMMIT;
END$$

-- D7. Hủy đơn (RB10 do trigger bảo vệ)
CREATE PROCEDURE sp_huy_don(IN p_don BIGINT UNSIGNED, IN p_nv INT UNSIGNED, IN p_ly_do VARCHAR(255))
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET @ctx_nguon = NULL; SET @ctx_nv = NULL; SET @ctx_ly_do = NULL;
    RESIGNAL;
  END;
  START TRANSACTION;
  SELECT trang_thai INTO v_tt FROM don_dat_ve WHERE ma_don = p_don FOR UPDATE;
  IF v_tt IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Đơn không tồn tại';
  END IF;
  SET @ctx_nguon = IF(p_nv IS NULL, 'TRUC_TUYEN', 'TAI_QUAY');
  SET @ctx_nv = p_nv;
  SET @ctx_ly_do = p_ly_do;
  UPDATE don_dat_ve SET trang_thai = 'DA_HUY' WHERE ma_don = p_don;
  COMMIT;
  SET @ctx_nguon = NULL; SET @ctx_nv = NULL; SET @ctx_ly_do = NULL;
END$$

-- D8. Xử lý hết hạn giữ ghế (RB04). Bỏ qua đơn còn lần thanh toán đang xử lý (KT05, KT06)
CREATE PROCEDURE sp_het_han_don(OUT p_so_don INT)
BEGIN
  DECLARE v_don BIGINT UNSIGNED;
  DECLARE v_xong INT DEFAULT 0;
  DECLARE v_loi INT DEFAULT 0;
  DECLARE cur CURSOR FOR
    SELECT ma_don FROM don_dat_ve
     WHERE trang_thai IN ('DANG_GIU_GHE','CHO_THANH_TOAN') AND han_giu_ghe < NOW();
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_xong = 1;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_loi = 1;
  SET p_so_don = 0;
  OPEN cur;
  lap: LOOP
    FETCH cur INTO v_don;
    IF v_xong = 1 THEN LEAVE lap; END IF;
    SET v_loi = 0;
    START TRANSACTION;
    SET @ctx_nguon = 'HE_THONG'; SET @ctx_nv = NULL; SET @ctx_ly_do = 'Quá hạn giữ ghế';
    UPDATE don_dat_ve SET trang_thai = 'HET_HAN'
     WHERE ma_don = v_don AND trang_thai IN ('DANG_GIU_GHE','CHO_THANH_TOAN') AND han_giu_ghe < NOW();
    IF v_loi = 0 THEN
      COMMIT;
      SET p_so_don = p_so_don + 1;
    ELSE
      ROLLBACK;                                      -- đơn đang xử lý thanh toán: giữ nguyên
    END IF;
  END LOOP;
  CLOSE cur;
  SET @ctx_nguon = NULL; SET @ctx_ly_do = NULL;
END$$

-- D9. Kết thúc suất chiếu (quy trình 7)
CREATE PROCEDURE sp_hoan_tat_suat(IN p_suat INT UNSIGNED)
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET @ctx_nguon = NULL; SET @ctx_nv = NULL; SET @ctx_ly_do = NULL;
    RESIGNAL;
  END;
  START TRANSACTION;
  SELECT trang_thai INTO v_tt FROM suat_chieu WHERE ma_suat = p_suat FOR UPDATE;
  IF v_tt IS NULL OR v_tt NOT IN ('SAP_CHIEU','DANG_CHIEU') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suất chiếu không tồn tại hoặc không thể kết thúc';
  END IF;
  UPDATE suat_chieu SET trang_thai = 'DA_KET_THUC' WHERE ma_suat = p_suat;
  SET @ctx_nguon = 'HE_THONG'; SET @ctx_nv = NULL; SET @ctx_ly_do = 'Suất chiếu kết thúc';
  UPDATE don_dat_ve SET trang_thai = 'HOAN_TAT' WHERE ma_suat = p_suat AND trang_thai = 'DA_THANH_TOAN';
  UPDATE don_dat_ve SET trang_thai = 'DA_HUY'   WHERE ma_suat = p_suat AND trang_thai = 'NHAP';
  UPDATE don_dat_ve d SET d.trang_thai = 'HET_HAN'
   WHERE d.ma_suat = p_suat AND d.trang_thai IN ('DANG_GIU_GHE','CHO_THANH_TOAN')
     AND NOT EXISTS (SELECT 1 FROM lan_thanh_toan t WHERE t.ma_don = d.ma_don AND t.ket_qua = 'DANG_XU_LY');
  COMMIT;
  SET @ctx_nguon = NULL; SET @ctx_nv = NULL; SET @ctx_ly_do = NULL;
END$$

-- D10. Soát vé theo mã vé (nhân viên nhập tay hoặc sau khi quét QR)
CREATE PROCEDURE sp_soat_ve_theo_ma_ve(IN p_ma_ve BIGINT UNSIGNED, IN p_nv INT UNSIGNED, IN p_suat_cong INT UNSIGNED,
                                       IN p_thoi_diem DATETIME, OUT p_ket_qua VARCHAR(20), OUT p_ly_do VARCHAR(100))
BEGIN
  DECLARE v_tt VARCHAR(20);
  DECLARE v_suat INT UNSIGNED;
  DECLARE v_bd DATETIME;
  DECLARE v_kt DATETIME;
  DECLARE v_gio DATETIME;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  SET v_gio = IFNULL(p_thoi_diem, NOW());
  SET p_ket_qua = 'TU_CHOI';
  SET p_ly_do = NULL;
  START TRANSACTION;
  SELECT v.trang_thai_ve, d.ma_suat INTO v_tt, v_suat
    FROM ve_xem_phim v JOIN don_dat_ve d ON d.ma_don = v.ma_don
   WHERE v.ma_ve = p_ma_ve FOR UPDATE OF v;                 -- khóa vé: hai phiên soát cùng vé chạy tuần tự (RB08, RB12)
  IF v_tt IS NULL THEN
    SET p_ly_do = 'Vé không tồn tại';
    ROLLBACK;
  ELSE
    SELECT thoi_gian_bat_dau, thoi_gian_ket_thuc INTO v_bd, v_kt FROM suat_chieu WHERE ma_suat = v_suat;
    IF v_tt = 'DA_SU_DUNG' THEN SET p_ly_do = 'Vé đã được sử dụng';
    ELSEIF v_tt = 'GIU_CHO' THEN SET p_ly_do = 'Vé chưa phát hành';
    ELSEIF v_tt = 'DA_HUY' THEN SET p_ly_do = 'Vé đã bị hủy';
    ELSEIF v_suat <> p_suat_cong THEN SET p_ly_do = 'Vé không thuộc suất chiếu này';
    ELSEIF v_gio < v_bd - INTERVAL 30 MINUTE THEN SET p_ly_do = 'Chưa đến giờ vào phòng chiếu';
    ELSEIF v_gio > v_kt THEN SET p_ly_do = 'Suất chiếu đã kết thúc';
    END IF;
    IF p_ly_do IS NULL THEN
      SET p_ket_qua = 'THANH_CONG';
      INSERT INTO luot_soat_ve (ma_ve, ma_nhan_vien, thoi_diem, ket_qua, ly_do_tu_choi)
      VALUES (p_ma_ve, p_nv, v_gio, 'THANH_CONG', NULL);
    ELSE
      INSERT INTO luot_soat_ve (ma_ve, ma_nhan_vien, thoi_diem, ket_qua, ly_do_tu_choi)
      VALUES (p_ma_ve, p_nv, v_gio, 'TU_CHOI', p_ly_do);
    END IF;
    COMMIT;
  END IF;
END$$

-- D11. Soát vé bằng mã QR
CREATE PROCEDURE sp_soat_ve(IN p_qr VARCHAR(64), IN p_nv INT UNSIGNED, IN p_suat_cong INT UNSIGNED,
                            IN p_thoi_diem DATETIME, OUT p_ket_qua VARCHAR(20), OUT p_ly_do VARCHAR(100))
BEGIN
  DECLARE v_ve BIGINT UNSIGNED;
  SELECT ma_ve INTO v_ve FROM ve_xem_phim WHERE ma_qr = p_qr;
  IF v_ve IS NULL THEN
    SET p_ket_qua = 'TU_CHOI';
    SET p_ly_do = 'Mã QR không hợp lệ';         -- không có vé để gắn khóa ngoại nên không ghi được lượt soát
  ELSE
    CALL sp_soat_ve_theo_ma_ve(v_ve, p_nv, p_suat_cong, p_thoi_diem, p_ket_qua, p_ly_do);
  END IF;
END$$

DELIMITER ;

-- =====================================================================
-- PHẦN E. VIEW
-- =====================================================================

-- Giá trị đơn: tổng hợp riêng vé và đồ ăn trước khi nối để tránh cộng lặp
CREATE VIEW v_gia_tri_don AS
SELECT d.ma_don, d.ma_suat, d.ma_khach, d.kenh_dat, d.trang_thai,
       IFNULL(v.tien_ve, 0)  AS tien_ve,
       IFNULL(v.so_ve, 0)    AS so_ve,
       IFNULL(v.so_cho, 0)   AS so_cho,
       IFNULL(f.tien_do_an, 0) AS tien_do_an,
       IFNULL(v.tien_ve, 0) + IFNULL(f.tien_do_an, 0) AS tong_gia_tri
FROM don_dat_ve d
LEFT JOIN (SELECT t.ma_don, SUM(t.don_gia_luc_dat) AS tien_ve, COUNT(*) AS so_ve, SUM(lg.suc_chua) AS so_cho
             FROM ve_xem_phim t
             JOIN ghe g ON g.ma_ghe = t.ma_ghe
             JOIN loai_ghe lg ON lg.ma_loai_ghe = g.ma_loai_ghe
            WHERE t.trang_thai_ve <> 'DA_HUY'
            GROUP BY t.ma_don) v ON v.ma_don = d.ma_don
LEFT JOIN (SELECT ma_don, SUM(so_luong * don_gia_luc_ban) AS tien_do_an
             FROM chi_tiet_do_an GROUP BY ma_don) f ON f.ma_don = d.ma_don;

-- Trạng thái từng ghế theo từng suất (Còn trống / Đang giữ / Đã bán / Không khả dụng) - suy ra, không lưu
CREATE VIEW v_trang_thai_ghe_suat AS
SELECT s.ma_suat, g.ma_ghe, g.ma_phong, g.hang_ghe, g.so_ghe, g.ma_loai_ghe,
       CASE WHEN p.trang_thai <> 'HOAT_DONG' OR g.trang_thai_vat_ly <> 'HOAT_DONG' THEN 'KHONG_KHA_DUNG'
            WHEN a.ma_ve IS NULL THEN 'CON_TRONG'
            WHEN a.trang_thai_ve = 'GIU_CHO' THEN 'DANG_GIU'
            ELSE 'DA_BAN' END AS trang_thai_ghe
FROM suat_chieu s
JOIN ghe g ON g.ma_phong = s.ma_phong
JOIN phong_chieu p ON p.ma_phong = g.ma_phong
LEFT JOIN (SELECT d.ma_suat, t.ma_ghe, t.ma_ve, t.trang_thai_ve
             FROM ve_xem_phim t JOIN don_dat_ve d ON d.ma_don = t.ma_don
            WHERE t.trang_thai_ve <> 'DA_HUY') a ON a.ma_suat = s.ma_suat AND a.ma_ghe = g.ma_ghe;
