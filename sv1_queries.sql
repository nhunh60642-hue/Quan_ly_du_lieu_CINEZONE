
-- SV1: Hiệu quả kinh doanh và tài chính
USE mis_rap_phim_cinezone;

-- ==================================================
-- Câu 1.1: Doanh thu vé, doanh thu bắp nước và tổng
-- doanh thu theo từng tháng của năm 2025 và 2026
-- biến động thế nào? So sánh cùng tháng giữa hai năm.
-- Bảng: SUATCHIEU,DONDATVE,VEXEMPHIM,CHITIETDOAN
-- ==================================================

SELECT
    YEAR(s.ThoiGianBatDau) AS Nam,
    MONTH(s.ThoiGianBatDau) AS Thang,
    SUM(COALESCE(v.DoanhThuVe, 0)) AS DoanhThuVe,
    SUM(COALESCE(a.DoanhThuDoAn, 0)) AS DoanhThuDoAn,
    SUM(COALESCE(v.DoanhThuVe, 0)
        + COALESCE(a.DoanhThuDoAn, 0)) AS TongDoanhThu
FROM DONDATVE d
JOIN SUATCHIEU s ON d.MaSuat = s.MaSuat
LEFT JOIN (
    SELECT MaDon, SUM(DonGiaChot) AS DoanhThuVe
    FROM VEXEMPHIM
    WHERE TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
    GROUP BY MaDon
) v ON d.MaDon = v.MaDon
LEFT JOIN (
    SELECT MaDon,
           SUM(SoLuong * DonGiaChot) AS DoanhThuDoAn
    FROM CHITIETDOAN
    GROUP BY MaDon
) a ON d.MaDon = a.MaDon
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND YEAR(s.ThoiGianBatDau) IN (2025, 2026)
GROUP BY YEAR(s.ThoiGianBatDau),
         MONTH(s.ThoiGianBatDau)
ORDER BY Nam, Thang;


-- ==================================================
-- Câu 1.2: Thể loại phim nào đóng góp doanh thu vé
-- nhiều nhất trong từng năm? Nếu phim thuộc nhiều
-- thể loại, trình bày doanh thu theo nhãn thể loại
-- và cảnh báo số liệu không cộng gộp.
-- Bảng: PHIM,PHIM_THELOAI,THELOAI,SUATCHIEU,
-- VEXEMPHIM,DONDATVE
-- ==================================================

SELECT
    YEAR(s.ThoiGianBatDau) AS Nam,
    t.TenTheLoai,
    SUM(v.DonGiaChot) AS DoanhThuVe
FROM VEXEMPHIM v
JOIN DONDATVE d ON v.MaDon = d.MaDon
JOIN SUATCHIEU s ON v.MaSuat = s.MaSuat
JOIN PHIM p ON s.MaPhim = p.MaPhim
JOIN PHIM_THELOAI pt ON p.MaPhim = pt.MaPhim
JOIN THELOAI t ON pt.MaTheLoai = t.MaTheLoai
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND v.TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
    AND YEAR(s.ThoiGianBatDau) IN (2025, 2026)
GROUP BY YEAR(s.ThoiGianBatDau),
         t.MaTheLoai, t.TenTheLoai
ORDER BY Nam ASC, DoanhThuVe DESC;

-- Lưu ý: Không cộng doanh thu của các nhãn thể loại
-- thành tổng doanh thu vé vì một phim có thể thuộc
-- nhiều thể loại.


-- ==================================================
-- Câu 1.3: Mỗi phòng chiếu đóng góp bao nhiêu phần
-- trăm doanh thu vé của rạp trong năm 2026?
-- Bảng: PHONGCHIEU,SUATCHIEU,VEXEMPHIM,DONDATVE
-- ==================================================

SELECT
    p.MaPhong,
    p.TenPhong,
    SUM(v.DonGiaChot) AS DoanhThuVe,
    ROUND(
        SUM(v.DonGiaChot) * 100.0 / NULLIF((
            SELECT SUM(v2.DonGiaChot)
            FROM VEXEMPHIM v2
            JOIN DONDATVE d2 ON v2.MaDon = d2.MaDon
            JOIN SUATCHIEU s2 ON v2.MaSuat = s2.MaSuat
            WHERE d2.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
                AND v2.TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
                AND YEAR(s2.ThoiGianBatDau) = 2026
        ), 0), 2
    ) AS TyTrongDoanhThu
FROM PHONGCHIEU p
JOIN SUATCHIEU s ON p.MaPhong = s.MaPhong
JOIN VEXEMPHIM v ON s.MaSuat = v.MaSuat
JOIN DONDATVE d ON v.MaDon = d.MaDon
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND v.TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
    AND YEAR(s.ThoiGianBatDau) = 2026
GROUP BY p.MaPhong, p.TenPhong
ORDER BY DoanhThuVe DESC;


-- ==================================================
-- Câu 1.4: Giá vé chốt bình quân và mức giá niêm yết
-- bình quân của vé đã bán theo loại ghế trong từng
-- năm chênh lệch ra sao?
-- Chênh lệch này không mặc định là khuyến mãi.
-- Bảng: GHE,LOAIGHE,BANGGIAVE,VEXEMPHIM,
-- DONDATVE,SUATCHIEU
-- ==================================================

SELECT
    YEAR(s.ThoiGianBatDau) AS Nam,
    l.TenLoaiGhe,
    COUNT(v.MaVe) AS SoVeDaBan,
    ROUND(AVG(v.DonGiaChot), 2) AS GiaChotBinhQuan,
    ROUND(AVG(b.DonGia), 2) AS GiaNiemYetBinhQuan,
    ROUND(AVG(v.DonGiaChot) - AVG(b.DonGia), 2) AS ChenhLech
FROM VEXEMPHIM v
JOIN GHE g ON v.MaGhe = g.MaGhe
JOIN LOAIGHE l ON g.MaLoaiGhe = l.MaLoaiGhe
JOIN BANGGIAVE b ON v.MaBangGia = b.MaBangGia
JOIN DONDATVE d ON v.MaDon = d.MaDon
JOIN SUATCHIEU s ON v.MaSuat = s.MaSuat
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND v.TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
    AND YEAR(s.ThoiGianBatDau) IN (2025, 2026)
GROUP BY YEAR(s.ThoiGianBatDau),
         l.MaLoaiGhe, l.TenLoaiGhe
ORDER BY Nam, l.MaLoaiGhe;


-- ==================================================
-- Câu 1.5: Nhóm mặt hàng đồ ăn nào tạo tỷ trọng
-- doanh thu bắp nước lớn nhất trong năm 2026?
-- Bảng: MATHANGDOAN,CHITIETDOAN,DONDATVE,SUATCHIEU
-- ==================================================

SELECT
    m.LoaiMatHang,
    SUM(c.SoLuong) AS TongSoLuong,
    SUM(c.SoLuong * c.DonGiaChot) AS DoanhThuDoAn,
    ROUND(
        SUM(c.SoLuong * c.DonGiaChot) * 100.0 / NULLIF((
            SELECT SUM(c2.SoLuong * c2.DonGiaChot)
            FROM CHITIETDOAN c2
            JOIN DONDATVE d2 ON c2.MaDon = d2.MaDon
            JOIN SUATCHIEU s2 ON d2.MaSuat = s2.MaSuat
            WHERE d2.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
                AND YEAR(s2.ThoiGianBatDau) = 2026
        ), 0), 2
    ) AS TyTrongDoanhThu
FROM MATHANGDOAN m
JOIN CHITIETDOAN c ON m.MaMatHang = c.MaMatHang
JOIN DONDATVE d ON c.MaDon = d.MaDon
JOIN SUATCHIEU s ON d.MaSuat = s.MaSuat
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND YEAR(s.ThoiGianBatDau) = 2026
GROUP BY m.LoaiMatHang
ORDER BY DoanhThuDoAn DESC;


-- ==================================================
-- Câu 1.6: Top 10 khách hàng có tổng giá trị đơn
-- đã thanh toán cao nhất năm 2026 chiếm bao nhiêu
-- trong tổng doanh thu?
-- Bảng: KHACHHANG,DONDATVE,SUATCHIEU
-- ==================================================

WITH DoanhThuKhachHang AS (
    SELECT
        k.MaKhachHang,
        k.HoTen,
        COUNT(d.MaDon) AS SoDonDaThanhToan,
        SUM(d.TongTien) AS TongGiaTriDon
    FROM KHACHHANG k
    JOIN DONDATVE d ON k.MaKhachHang = d.MaKhachHang
    JOIN SUATCHIEU s ON d.MaSuat = s.MaSuat
    WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
        AND YEAR(s.ThoiGianBatDau) = 2026
    GROUP BY k.MaKhachHang, k.HoTen
),
Top10 AS (
    SELECT *
    FROM DoanhThuKhachHang
    ORDER BY TongGiaTriDon DESC, MaKhachHang
    LIMIT 10
)
SELECT
    MaKhachHang,
    HoTen,
    SoDonDaThanhToan,
    TongGiaTriDon,
    ROUND(
        TongGiaTriDon * 100.0 / NULLIF((
            SELECT SUM(TongGiaTriDon)
            FROM DoanhThuKhachHang
        ), 0), 2
    ) AS TyTrongCaNhan,
    (
        SELECT SUM(TongGiaTriDon)
        FROM Top10
    ) AS TongDoanhThuTop10,
    (
        SELECT SUM(TongGiaTriDon)
        FROM DoanhThuKhachHang
    ) AS TongDoanhThuRap,
    ROUND(
        (SELECT SUM(TongGiaTriDon) FROM Top10) * 100.0
        / NULLIF((
            SELECT SUM(TongGiaTriDon)
            FROM DoanhThuKhachHang
        ), 0), 2
    ) AS TyTrongTop10
FROM Top10
ORDER BY TongGiaTriDon DESC, MaKhachHang;


-- ==================================================
-- Câu 1.7: Số tiền thu thành công theo từng phương
-- thức thanh toán và quý trong năm 2026 là bao nhiêu?
-- Sử dụng thời điểm kết thúc thanh toán.
-- Bảng: LANTHANHTOAN,DONDATVE
-- ==================================================

SELECT
    YEAR(t.ThoiDiemKetThuc) AS Nam,
    QUARTER(t.ThoiDiemKetThuc) AS Quy,
    t.PhuongThuc,
    COUNT(t.MaLanThanhToan) AS SoLanThanhToan,
    SUM(t.SoTien) AS TongSoTienThu
FROM LANTHANHTOAN t
JOIN DONDATVE d ON t.MaDon = d.MaDon
WHERE t.KetQua = 'Thành công'
    AND d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND YEAR(t.ThoiDiemKetThuc) = 2026
GROUP BY YEAR(t.ThoiDiemKetThuc),
         QUARTER(t.ThoiDiemKetThuc),
         t.PhuongThuc
ORDER BY Quy, TongSoTienThu DESC;


-- ==================================================
-- Câu 1.8: Giá trị đơn chưa thu do hết hạn hoặc hủy
-- trước thanh toán theo lý do kết thúc đơn là bao nhiêu?
-- Không coi đây là doanh thu thực tế.
-- Bảng: DONDATVE,LICHSUTRANGTHAIDON,SUATCHIEU,
-- LANTHANHTOAN
-- ==================================================

SELECT
    d.TrangThai AS TrangThaiDon,
    COALESCE(
        NULLIF(TRIM(h.LyDo), ''),
        'Không ghi nhận lý do'
    ) AS LyDoKetThuc,
    COUNT(d.MaDon) AS SoDon,
    SUM(d.TongTien) AS GiaTriDonChuaThu
FROM DONDATVE d
JOIN SUATCHIEU s ON d.MaSuat = s.MaSuat
JOIN LICHSUTRANGTHAIDON h
    ON d.MaDon = h.MaDon
    AND h.TrangThaiSau = d.TrangThai
WHERE d.TrangThai IN ('Hết hạn', 'Đã hủy')
    AND YEAR(s.ThoiGianBatDau) IN (2025, 2026)
    AND h.MaSuKien = (
        SELECT h2.MaSuKien
        FROM LICHSUTRANGTHAIDON h2
        WHERE h2.MaDon = d.MaDon
            AND h2.TrangThaiSau = d.TrangThai
        ORDER BY h2.ThoiDiem DESC, h2.MaSuKien DESC
        LIMIT 1
    )
    AND NOT EXISTS (
        SELECT 1
        FROM LANTHANHTOAN t
        WHERE t.MaDon = d.MaDon
            AND t.KetQua = 'Thành công'
    )
GROUP BY d.TrangThai, LyDoKetThuc
ORDER BY GiaTriDonChuaThu DESC;


-- ==================================================
-- Câu 1.9: Giá trị vé đã thanh toán nhưng không có
-- lượt soát thành công ở các suất đã kết thúc
-- là bao nhiêu theo tháng?
-- Bảng: VEXEMPHIM,LUOTSOATVE,DONDATVE,SUATCHIEU
-- ==================================================

SELECT
    YEAR(s.ThoiGianBatDau) AS Nam,
    MONTH(s.ThoiGianBatDau) AS Thang,
    COUNT(v.MaVe) AS SoVeChuaSoatThanhCong,
    SUM(v.DonGiaChot) AS GiaTriVeChuaSoat
FROM VEXEMPHIM v
JOIN DONDATVE d ON v.MaDon = d.MaDon
JOIN SUATCHIEU s ON v.MaSuat = s.MaSuat
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND v.TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
    AND s.TrangThai = 'Đã kết thúc'
    AND YEAR(s.ThoiGianBatDau) IN (2025, 2026)
    AND NOT EXISTS (
        SELECT 1
        FROM LUOTSOATVE l
        WHERE l.MaVe = v.MaVe
            AND l.KetQua = 'Thành công'
    )
GROUP BY YEAR(s.ThoiGianBatDau),
         MONTH(s.ThoiGianBatDau)
ORDER BY Nam, Thang;


-- ==================================================
-- Câu 1.10: Nhân viên bán vé tại quầy nào phụ trách
-- nhiều doanh thu đơn đã thanh toán nhất năm 2026
-- (không tính đơn online)?
-- Bảng: NHANVIEN,DONDATVE,SUATCHIEU
-- ==================================================

SELECT
    n.MaNhanVien,
    n.HoTen,
    COUNT(d.MaDon) AS SoDonDaThanhToan,
    SUM(d.TongTien) AS TongDoanhThu,
    ROUND(AVG(d.TongTien), 2) AS GiaTriDonBinhQuan
FROM NHANVIEN n
JOIN DONDATVE d ON n.MaNhanVien = d.MaNhanVien
JOIN SUATCHIEU s ON d.MaSuat = s.MaSuat
WHERE n.VaiTro = 'Bán vé'
    AND d.KenhDatVe = 'Tại quầy'
    AND d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
    AND YEAR(s.ThoiGianBatDau) = 2026
GROUP BY n.MaNhanVien, n.HoTen
ORDER BY TongDoanhThu DESC, n.MaNhanVien;
