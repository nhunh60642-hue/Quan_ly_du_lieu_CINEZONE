-- Kiểm tra dữ liệu: các SoLoi phải bằng 0. Đây là kiểm tra kỹ thuật, không phải 50 câu trả lời quản trị.

USE mis_rap_phim_cinezone;

SET NAMES utf8mb4;

-- Số bản ghi thực tế tại 17 bảng:

SELECT 'PHIM' AS Bang, COUNT(*) AS SoDong FROM PHIM
UNION ALL
SELECT 'THELOAI' AS Bang, COUNT(*) AS SoDong FROM THELOAI
UNION ALL
SELECT 'PHIM_THELOAI' AS Bang, COUNT(*) AS SoDong FROM PHIM_THELOAI
UNION ALL
SELECT 'PHONGCHIEU' AS Bang, COUNT(*) AS SoDong FROM PHONGCHIEU
UNION ALL
SELECT 'LOAIGHE' AS Bang, COUNT(*) AS SoDong FROM LOAIGHE
UNION ALL
SELECT 'GHE' AS Bang, COUNT(*) AS SoDong FROM GHE
UNION ALL
SELECT 'BANGGIAVE' AS Bang, COUNT(*) AS SoDong FROM BANGGIAVE
UNION ALL
SELECT 'KHACHHANG' AS Bang, COUNT(*) AS SoDong FROM KHACHHANG
UNION ALL
SELECT 'NHANVIEN' AS Bang, COUNT(*) AS SoDong FROM NHANVIEN
UNION ALL
SELECT 'SUATCHIEU' AS Bang, COUNT(*) AS SoDong FROM SUATCHIEU
UNION ALL
SELECT 'DONDATVE' AS Bang, COUNT(*) AS SoDong FROM DONDATVE
UNION ALL
SELECT 'VEXEMPHIM' AS Bang, COUNT(*) AS SoDong FROM VEXEMPHIM
UNION ALL
SELECT 'LUOTSOATVE' AS Bang, COUNT(*) AS SoDong FROM LUOTSOATVE
UNION ALL
SELECT 'LANTHANHTOAN' AS Bang, COUNT(*) AS SoDong FROM LANTHANHTOAN
UNION ALL
SELECT 'LICHSUTRANGTHAIDON' AS Bang, COUNT(*) AS SoDong FROM LICHSUTRANGTHAIDON
UNION ALL
SELECT 'MATHANGDOAN' AS Bang, COUNT(*) AS SoDong FROM MATHANGDOAN
UNION ALL
SELECT 'CHITIETDOAN' AS Bang, COUNT(*) AS SoDong FROM CHITIETDOAN;

-- Các tháng dữ liệu (phải có đủ 24 tháng)

SELECT YEAR(ThoiGianBatDau) AS Nam, MONTH(ThoiGianBatDau) AS Thang, COUNT(*) AS SoSuat FROM SUATCHIEU GROUP BY YEAR(ThoiGianBatDau),MONTH(ThoiGianBatDau) ORDER BY Nam,Thang;

SELECT '01_ve_sai_suat_hoac_phong' AS KiemTra, (SELECT COUNT(*) FROM VEXEMPHIM v JOIN DONDATVE d ON d.MaDon=v.MaDon JOIN SUATCHIEU s ON s.MaSuat=v.MaSuat JOIN GHE g ON g.MaGhe=v.MaGhe WHERE v.MaSuat<>d.MaSuat OR g.MaPhong<>s.MaPhong) AS SoLoi;

SELECT '02_ghe_trung_dang_hieu_luc' AS KiemTra, (SELECT COUNT(*) FROM (SELECT MaSuat,MaGhe FROM VEXEMPHIM WHERE TrangThai IN ('Đang giữ','Chưa sử dụng','Đã sử dụng') GROUP BY MaSuat,MaGhe HAVING COUNT(*)>1) x) AS SoLoi;

SELECT '03_suat_chong_lan' AS KiemTra, (SELECT COUNT(*) FROM SUATCHIEU a JOIN SUATCHIEU b ON a.MaPhong=b.MaPhong AND a.MaSuat<b.MaSuat WHERE a.TrangThai<>'Đã hủy' AND b.TrangThai<>'Đã hủy' AND a.ThoiGianBatDau<b.ThoiGianKetThuc AND b.ThoiGianBatDau<a.ThoiGianKetThuc) AS SoLoi;

SELECT '04_gia_chong_lan' AS KiemTra, (SELECT COUNT(*) FROM BANGGIAVE a JOIN BANGGIAVE b ON a.MaLoaiGhe=b.MaLoaiGhe AND a.MaBangGia<b.MaBangGia WHERE a.NgayBatDau<=COALESCE(b.NgayKetThuc,'9999-12-31') AND b.NgayBatDau<=COALESCE(a.NgayKetThuc,'9999-12-31')) AS SoLoi;

SELECT '05_ve_sai_gia' AS KiemTra, (SELECT COUNT(*) FROM VEXEMPHIM v JOIN GHE g ON g.MaGhe=v.MaGhe JOIN BANGGIAVE b ON b.MaBangGia=v.MaBangGia JOIN DONDATVE d ON d.MaDon=v.MaDon WHERE g.MaLoaiGhe<>b.MaLoaiGhe OR DATE(d.ThoiDiemDat)<b.NgayBatDau OR (b.NgayKetThuc IS NOT NULL AND DATE(d.ThoiDiemDat)>b.NgayKetThuc)) AS SoLoi;

SELECT '06_suat_ngoai_ngay_chieu' AS KiemTra, (SELECT COUNT(*) FROM SUATCHIEU s JOIN PHIM p ON p.MaPhim=s.MaPhim WHERE DATE(s.ThoiGianBatDau)<p.NgayKhoiChieu OR (p.NgayKetThuc IS NOT NULL AND DATE(s.ThoiGianBatDau)>p.NgayKetThuc)) AS SoLoi;

SELECT '07_tong_tien_don_da_thanh_toan' AS KiemTra, (SELECT COUNT(*) FROM DONDATVE d LEFT JOIN (SELECT MaDon,SUM(DonGiaChot) AS tien FROM VEXEMPHIM WHERE TrangThai IN ('Chưa sử dụng','Đã sử dụng') GROUP BY MaDon) v ON d.MaDon=v.MaDon LEFT JOIN (SELECT MaDon,SUM(SoLuong*DonGiaChot) AS tien FROM CHITIETDOAN GROUP BY MaDon) a ON a.MaDon=d.MaDon WHERE d.TrangThai IN ('Đã thanh toán','Hoàn tất') AND d.TongTien<>COALESCE(v.tien,0)+COALESCE(a.tien,0)) AS SoLoi;

SELECT '08_tien_thanh_toan_khong_khop' AS KiemTra, (SELECT COUNT(*) FROM DONDATVE d LEFT JOIN (SELECT MaDon,SUM(SoTien) AS tien FROM LANTHANHTOAN WHERE KetQua='Thành công' GROUP BY MaDon) tt ON tt.MaDon=d.MaDon WHERE (d.TrangThai IN ('Đã thanh toán','Hoàn tất') AND COALESCE(tt.tien,0)<>d.TongTien) OR COALESCE(tt.tien,0)>d.TongTien OR (d.TrangThai IN ('Đã hủy','Hết hạn') AND COALESCE(tt.tien,0)>0)) AS SoLoi;

SELECT '09_soat_thanh_cong_nhieu_lan' AS KiemTra, (SELECT COUNT(*) FROM (SELECT MaVe FROM LUOTSOATVE WHERE KetQua='Thành công' GROUP BY MaVe HAVING COUNT(*)>1) x) AS SoLoi;

SELECT '10_soat_sai_phong_hoac_ve' AS KiemTra, (SELECT COUNT(*) FROM LUOTSOATVE l JOIN VEXEMPHIM v ON v.MaVe=l.MaVe JOIN SUATCHIEU s ON s.MaSuat=v.MaSuat JOIN DONDATVE d ON d.MaDon=v.MaDon WHERE l.KetQua='Thành công' AND (l.MaPhong<>s.MaPhong OR v.TrangThai<>'Đã sử dụng' OR d.TrangThai NOT IN ('Đã thanh toán','Hoàn tất'))) AS SoLoi;

SELECT '11_lich_su_cuoi_khong_khop' AS KiemTra, (SELECT COUNT(*) FROM DONDATVE d LEFT JOIN LICHSUTRANGTHAIDON h ON h.MaDon=d.MaDon AND h.MaSuKien=(SELECT MAX(h2.MaSuKien) FROM LICHSUTRANGTHAIDON h2 WHERE h2.MaDon=d.MaDon) WHERE h.MaSuKien IS NULL OR h.TrangThaiSau<>d.TrangThai) AS SoLoi;

SELECT '12_giao_do_an_chua_thanh_toan' AS KiemTra, (SELECT COUNT(*) FROM CHITIETDOAN c JOIN DONDATVE d ON d.MaDon=c.MaDon WHERE c.ThoiDiemGiao IS NOT NULL AND d.TrangThai NOT IN ('Đã thanh toán','Hoàn tất')) AS SoLoi;

SELECT '13_don_truoc_ngay_dang_ky' AS KiemTra, (SELECT COUNT(*) FROM DONDATVE d JOIN KHACHHANG k ON k.MaKhachHang=d.MaKhachHang WHERE d.ThoiDiemDat<k.NgayDangKy) AS SoLoi;

SELECT '14_suat_da_huy_co_don' AS KiemTra, (SELECT COUNT(*) FROM DONDATVE d JOIN SUATCHIEU s ON d.MaSuat=s.MaSuat WHERE s.TrangThai='Đã hủy') AS SoLoi;

SELECT '15_soat_ngoai_khung_gio' AS KiemTra, (SELECT COUNT(*) FROM LUOTSOATVE l JOIN VEXEMPHIM v ON l.MaVe=v.MaVe JOIN SUATCHIEU s ON v.MaSuat=s.MaSuat WHERE l.KetQua='Thành công' AND (l.ThoiDiemSoat < DATE_SUB(s.ThoiGianBatDau, INTERVAL 15 MINUTE) OR l.ThoiDiemSoat >= s.ThoiGianKetThuc)) AS SoLoi;

SELECT '16_trang_thai_ve_don_khong_khop' AS KiemTra, (SELECT COUNT(*) FROM VEXEMPHIM v JOIN DONDATVE d ON d.MaDon=v.MaDon WHERE (d.TrangThai IN ('Đã thanh toán','Hoàn tất') AND v.TrangThai NOT IN ('Chưa sử dụng','Đã sử dụng')) OR (d.TrangThai='Đã hủy' AND v.TrangThai<>'Đã hủy') OR (d.TrangThai='Hết hạn' AND v.TrangThai<>'Hết hạn')) AS SoLoi;