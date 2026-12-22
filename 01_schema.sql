-- CINEZONE: tạo đúng 17 bảng, 104 thuộc tính. MySQL 8.0.16+.
-- Chạy lần đầu trong database mới; không DROP dữ liệu cũ.
CREATE DATABASE IF NOT EXISTS mis_rap_phim_cinezone CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE mis_rap_phim_cinezone;
SET NAMES utf8mb4;

CREATE TABLE PHIM (
  MaPhim VARCHAR(10) NOT NULL,
  TenPhim VARCHAR(255) NOT NULL,
  DaoDien VARCHAR(255) NULL,
  DienVien TEXT NULL,
  ThoiLuong SMALLINT NOT NULL,
  QuocGia VARCHAR(100) NOT NULL,
  NgonNgu VARCHAR(100) NOT NULL,
  PhanLoaiDoTuoi VARCHAR(5) NOT NULL,
  NgayKhoiChieu DATE NOT NULL,
  NgayKetThuc DATE NULL,
  MoTa TEXT NULL,
  TrangThai VARCHAR(20) NOT NULL DEFAULT 'Sắp chiếu',
  PRIMARY KEY (MaPhim),
  CHECK (ThoiLuong > 0),
  CHECK (PhanLoaiDoTuoi IN ('P', 'K', 'T13', 'T16', 'T18', 'C')),
  CHECK (NgayKetThuc >= NgayKhoiChieu),
  CHECK (TrangThai IN ('Sắp chiếu', 'Đang chiếu', 'Ngừng chiếu'))
) ENGINE=InnoDB;

CREATE TABLE THELOAI (
  MaTheLoai VARCHAR(10) NOT NULL,
  TenTheLoai VARCHAR(100) NOT NULL,
  MoTa TEXT NULL,
  PRIMARY KEY (MaTheLoai),
  UNIQUE (TenTheLoai)
) ENGINE=InnoDB;

CREATE TABLE PHIM_THELOAI (
  MaPhim VARCHAR(10) NOT NULL,
  MaTheLoai VARCHAR(10) NOT NULL,
  PRIMARY KEY (MaPhim, MaTheLoai),
  FOREIGN KEY (MaPhim) REFERENCES PHIM(MaPhim),
  FOREIGN KEY (MaTheLoai) REFERENCES THELOAI(MaTheLoai)
) ENGINE=InnoDB;

CREATE TABLE PHONGCHIEU (
  MaPhong VARCHAR(10) NOT NULL,
  TenPhong VARCHAR(50) NOT NULL,
  PRIMARY KEY (MaPhong),
  UNIQUE (TenPhong)
) ENGINE=InnoDB;

CREATE TABLE LOAIGHE (
  MaLoaiGhe VARCHAR(10) NOT NULL,
  TenLoaiGhe VARCHAR(50) NOT NULL,
  PRIMARY KEY (MaLoaiGhe),
  UNIQUE (TenLoaiGhe)
) ENGINE=InnoDB;

CREATE TABLE GHE (
  MaGhe VARCHAR(15) NOT NULL,
  MaPhong VARCHAR(10) NOT NULL,
  MaLoaiGhe VARCHAR(10) NOT NULL,
  HangGhe VARCHAR(3) NOT NULL,
  SoGhe SMALLINT NOT NULL,
  PRIMARY KEY (MaGhe),
  FOREIGN KEY (MaPhong) REFERENCES PHONGCHIEU(MaPhong),
  FOREIGN KEY (MaLoaiGhe) REFERENCES LOAIGHE(MaLoaiGhe),
  CHECK (SoGhe > 0),
  UNIQUE (MaPhong, HangGhe, SoGhe)
) ENGINE=InnoDB;

CREATE TABLE BANGGIAVE (
  MaBangGia VARCHAR(15) NOT NULL,
  MaLoaiGhe VARCHAR(10) NOT NULL,
  DonGia DECIMAL(12,0) NOT NULL,
  NgayBatDau DATE NOT NULL,
  NgayKetThuc DATE NULL,
  PRIMARY KEY (MaBangGia),
  FOREIGN KEY (MaLoaiGhe) REFERENCES LOAIGHE(MaLoaiGhe),
  CHECK (DonGia > 0),
  CHECK (NgayKetThuc >= NgayBatDau)
) ENGINE=InnoDB;

CREATE TABLE KHACHHANG (
  MaKhachHang VARCHAR(10) NOT NULL,
  HoTen VARCHAR(100) NOT NULL,
  DienThoai VARCHAR(15) NOT NULL,
  Email VARCHAR(255) NULL,
  NgayDangKy DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  TrangThai VARCHAR(20) NOT NULL DEFAULT 'Hoạt động',
  PRIMARY KEY (MaKhachHang),
  UNIQUE (DienThoai),
  UNIQUE (Email),
  CHECK (TrangThai IN ('Hoạt động', 'Ngừng hoạt động'))
) ENGINE=InnoDB;

CREATE TABLE NHANVIEN (
  MaNhanVien VARCHAR(10) NOT NULL,
  HoTen VARCHAR(100) NOT NULL,
  DienThoai VARCHAR(15) NOT NULL,
  Email VARCHAR(255) NULL,
  VaiTro VARCHAR(30) NOT NULL,
  NgayVaoLam DATE NOT NULL,
  TrangThai VARCHAR(20) NOT NULL DEFAULT 'Đang làm việc',
  PRIMARY KEY (MaNhanVien),
  CHECK (VaiTro IN ('Quản lý', 'Lập lịch', 'Bán vé', 'Thu ngân', 'Soát vé')),
  CHECK (TrangThai IN ('Đang làm việc', 'Tạm nghỉ', 'Nghỉ việc'))
) ENGINE=InnoDB;

CREATE TABLE SUATCHIEU (
  MaSuat VARCHAR(10) NOT NULL,
  MaPhim VARCHAR(10) NOT NULL,
  MaPhong VARCHAR(10) NOT NULL,
  MaNhanVien VARCHAR(10) NOT NULL,
  ThoiGianBatDau DATETIME NOT NULL,
  ThoiGianKetThuc DATETIME NOT NULL,
  DinhDangChieu VARCHAR(10) NOT NULL,
  PhienBan VARCHAR(20) NOT NULL,
  TrangThai VARCHAR(20) NOT NULL DEFAULT 'Đã lập lịch',
  PRIMARY KEY (MaSuat),
  FOREIGN KEY (MaPhim) REFERENCES PHIM(MaPhim),
  FOREIGN KEY (MaPhong) REFERENCES PHONGCHIEU(MaPhong),
  FOREIGN KEY (MaNhanVien) REFERENCES NHANVIEN(MaNhanVien),
  CHECK (ThoiGianKetThuc > ThoiGianBatDau),
  CHECK (DinhDangChieu IN ('2D', '3D')),
  CHECK (PhienBan IN ('Nguyên bản', 'Phụ đề', 'Lồng tiếng', 'Thuyết minh')),
  CHECK (TrangThai IN ('Đã lập lịch', 'Đang chiếu', 'Đã kết thúc', 'Đã hủy'))
) ENGINE=InnoDB;

CREATE TABLE DONDATVE (
  MaDon VARCHAR(15) NOT NULL,
  MaSuat VARCHAR(10) NOT NULL,
  MaKhachHang VARCHAR(10) NOT NULL,
  MaNhanVien VARCHAR(10) NULL,
  KenhDatVe VARCHAR(20) NOT NULL,
  ThoiDiemDat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  TongTien DECIMAL(12,0) NOT NULL,
  HanGiuGhe DATETIME NULL,
  TrangThai VARCHAR(20) NOT NULL DEFAULT 'Nháp',
  PRIMARY KEY (MaDon),
  FOREIGN KEY (MaSuat) REFERENCES SUATCHIEU(MaSuat),
  FOREIGN KEY (MaKhachHang) REFERENCES KHACHHANG(MaKhachHang),
  FOREIGN KEY (MaNhanVien) REFERENCES NHANVIEN(MaNhanVien),
  CHECK (KenhDatVe IN ('Trực tuyến', 'Tại quầy')),
  CHECK (TongTien >= 0),
  CHECK (HanGiuGhe > ThoiDiemDat),
  CHECK (TrangThai IN ('Nháp', 'Đang giữ ghế', 'Chờ thanh toán', 'Đã thanh toán', 'Hoàn tất', 'Hết hạn', 'Đã hủy')),
  UNIQUE (MaDon, MaSuat),
  CHECK ((KenhDatVe = 'Tại quầy' AND MaNhanVien IS NOT NULL) OR (KenhDatVe = 'Trực tuyến' AND MaNhanVien IS NULL)),
  CHECK ((TrangThai IN ('Đang giữ ghế','Chờ thanh toán') AND HanGiuGhe IS NOT NULL) OR (TrangThai NOT IN ('Đang giữ ghế','Chờ thanh toán') AND HanGiuGhe IS NULL))
) ENGINE=InnoDB;

CREATE TABLE VEXEMPHIM (
  MaVe VARCHAR(15) NOT NULL,
  MaDon VARCHAR(15) NOT NULL,
  MaSuat VARCHAR(10) NOT NULL,
  MaGhe VARCHAR(15) NOT NULL,
  MaBangGia VARCHAR(15) NOT NULL,
  DonGiaChot DECIMAL(12,0) NOT NULL,
  MaQR VARCHAR(100) NULL,
  TrangThai VARCHAR(20) NOT NULL DEFAULT 'Đang giữ',
  PRIMARY KEY (MaVe),
  FOREIGN KEY (MaDon) REFERENCES DONDATVE(MaDon),
  FOREIGN KEY (MaSuat) REFERENCES SUATCHIEU(MaSuat),
  FOREIGN KEY (MaGhe) REFERENCES GHE(MaGhe),
  FOREIGN KEY (MaBangGia) REFERENCES BANGGIAVE(MaBangGia),
  CHECK (DonGiaChot > 0),
  UNIQUE (MaQR),
  CHECK (TrangThai IN ('Đang giữ', 'Chưa sử dụng', 'Đã sử dụng', 'Đã hủy', 'Hết hạn')),
  FOREIGN KEY (MaDon, MaSuat) REFERENCES DONDATVE(MaDon, MaSuat),
  CHECK (TrangThai NOT IN ('Chưa sử dụng','Đã sử dụng') OR MaQR IS NOT NULL)
) ENGINE=InnoDB;

CREATE TABLE LUOTSOATVE (
  MaLuotSoat VARCHAR(15) NOT NULL,
  MaVe VARCHAR(15) NOT NULL,
  MaNhanVien VARCHAR(10) NOT NULL,
  MaPhong VARCHAR(10) NOT NULL,
  ThoiDiemSoat DATETIME NOT NULL,
  KetQua VARCHAR(20) NOT NULL,
  LyDoTuChoi VARCHAR(255) NULL,
  PRIMARY KEY (MaLuotSoat),
  FOREIGN KEY (MaVe) REFERENCES VEXEMPHIM(MaVe),
  FOREIGN KEY (MaNhanVien) REFERENCES NHANVIEN(MaNhanVien),
  FOREIGN KEY (MaPhong) REFERENCES PHONGCHIEU(MaPhong),
  CHECK (KetQua IN ('Thành công', 'Từ chối')),
  CHECK ((KetQua = 'Thành công' AND LyDoTuChoi IS NULL) OR (KetQua = 'Từ chối' AND LyDoTuChoi IS NOT NULL AND LENGTH(TRIM(LyDoTuChoi)) > 0))
) ENGINE=InnoDB;

CREATE TABLE LANTHANHTOAN (
  MaLanThanhToan VARCHAR(15) NOT NULL,
  MaDon VARCHAR(15) NOT NULL,
  PhuongThuc VARCHAR(30) NOT NULL,
  SoTien DECIMAL(12,0) NOT NULL,
  ThoiDiemBatDau DATETIME NOT NULL,
  ThoiDiemKetThuc DATETIME NULL,
  KetQua VARCHAR(20) NOT NULL DEFAULT 'Đang xử lý',
  MaThamChieu VARCHAR(100) NULL,
  MaNhanVien VARCHAR(10) NULL,
  PRIMARY KEY (MaLanThanhToan),
  FOREIGN KEY (MaDon) REFERENCES DONDATVE(MaDon),
  CHECK (PhuongThuc IN ('Tiền mặt', 'Chuyển khoản', 'Thẻ ngân hàng', 'Ví điện tử')),
  CHECK (SoTien > 0),
  CHECK (ThoiDiemKetThuc >= ThoiDiemBatDau),
  CHECK (KetQua IN ('Đang xử lý', 'Thành công', 'Thất bại')),
  UNIQUE (MaThamChieu),
  FOREIGN KEY (MaNhanVien) REFERENCES NHANVIEN(MaNhanVien),
  CHECK ((KetQua = 'Đang xử lý' AND ThoiDiemKetThuc IS NULL) OR (KetQua IN ('Thành công','Thất bại') AND ThoiDiemKetThuc IS NOT NULL)),
  CHECK (PhuongThuc <> 'Tiền mặt' OR MaNhanVien IS NOT NULL)
) ENGINE=InnoDB;

CREATE TABLE LICHSUTRANGTHAIDON (
  MaSuKien VARCHAR(15) NOT NULL,
  MaDon VARCHAR(15) NOT NULL,
  TrangThaiTruoc VARCHAR(20) NULL,
  TrangThaiSau VARCHAR(20) NOT NULL,
  ThoiDiem DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  NguonThucHien VARCHAR(20) NOT NULL,
  MaNhanVien VARCHAR(10) NULL,
  LyDo VARCHAR(255) NULL,
  PRIMARY KEY (MaSuKien),
  FOREIGN KEY (MaDon) REFERENCES DONDATVE(MaDon),
  CHECK (TrangThaiTruoc IN ('Nháp', 'Đang giữ ghế', 'Chờ thanh toán', 'Đã thanh toán', 'Hoàn tất', 'Hết hạn', 'Đã hủy')),
  CHECK (TrangThaiSau IN ('Nháp', 'Đang giữ ghế', 'Chờ thanh toán', 'Đã thanh toán', 'Hoàn tất', 'Hết hạn', 'Đã hủy')),
  CHECK (NguonThucHien IN ('Nhân viên', 'Khách hàng', 'Hệ thống')),
  FOREIGN KEY (MaNhanVien) REFERENCES NHANVIEN(MaNhanVien),
  CHECK (NguonThucHien <> 'Nhân viên' OR MaNhanVien IS NOT NULL),
  CHECK (TrangThaiTruoc IS NULL OR TrangThaiTruoc <> TrangThaiSau)
) ENGINE=InnoDB;

CREATE TABLE MATHANGDOAN (
  MaMatHang VARCHAR(10) NOT NULL,
  TenMatHang VARCHAR(100) NOT NULL,
  LoaiMatHang VARCHAR(20) NOT NULL,
  DonGia DECIMAL(12,0) NOT NULL,
  TrangThai VARCHAR(20) NOT NULL DEFAULT 'Đang bán',
  PRIMARY KEY (MaMatHang),
  CHECK (LoaiMatHang IN ('Bắp', 'Nước', 'Combo', 'Khác')),
  CHECK (DonGia > 0),
  CHECK (TrangThai IN ('Đang bán', 'Ngừng bán'))
) ENGINE=InnoDB;

CREATE TABLE CHITIETDOAN (
  MaDon VARCHAR(15) NOT NULL,
  MaMatHang VARCHAR(10) NOT NULL,
  SoLuong SMALLINT NOT NULL,
  DonGiaChot DECIMAL(12,0) NOT NULL,
  ThoiDiemGiao DATETIME NULL,
  PRIMARY KEY (MaDon, MaMatHang),
  FOREIGN KEY (MaDon) REFERENCES DONDATVE(MaDon),
  FOREIGN KEY (MaMatHang) REFERENCES MATHANGDOAN(MaMatHang),
  CHECK (SoLuong > 0),
  CHECK (DonGiaChot > 0)
) ENGINE=InnoDB;

CREATE INDEX ix_suat_ngay ON SUATCHIEU(ThoiGianBatDau);
CREATE INDEX ix_don_ngay ON DONDATVE(ThoiDiemDat);
CREATE INDEX ix_ve_suat_ghe ON VEXEMPHIM(MaSuat,MaGhe);
-- Ràng buộc liên bảng (phòng/giá/chiếm ghế/lịch sử/thanh toán): kiểm tra 03_check.sql;
-- ứng dụng CRUD cần transaction và khóa phù hợp để ngăn xung đột đồng thời.
