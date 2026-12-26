-- CINEZONE | Sinh viên 5 | MySQL 8.0.16+
-- Chạy cả file trong Workbench. NULL = tất cả. Năm lấy theo ngày bắt đầu suất.
-- Ví dụ thay NULL bằng 2025, 'P01', 'Tại quầy'. 5.3 dùng phòng quét thực tế.
-- Bộ lọc năm/phòng/kênh áp dụng khi đối tượng có thông tin tương ứng.
-- 5.6 và 5.10 không dùng kênh. 5.9 giữ nhóm khách chưa có đơn trên toàn bộ lịch sử.
-- 5.7 dùng năm của thời điểm nghiệp vụ; 5.10 dùng năm khởi chiếu với phim và năm suất với lỗi suất.
-- 5.10 bộ lọc phòng chỉ áp dụng lỗi suất, kiểm kê phim độc lập với phòng.
USE mis_rap_phim_cinezone;
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @nam = NULL, @phong = NULL, @kenh = NULL;

-- 5.1 | Mốc đầu là sự kiện khởi tạo, mốc cuối là lần đầu thanh toán đủ.
-- Đo theo giây để không làm tròn nhầm các khoảng sát 2 và 5 phút.
WITH moc AS (
    SELECT MaDon,
           MIN(CASE WHEN TrangThaiTruoc IS NULL THEN ThoiDiem END) AS Tao,
           MIN(CASE WHEN TrangThaiSau='Đã thanh toán' THEN ThoiDiem END) AS TraDu
    FROM LICHSUTRANGTHAIDON GROUP BY MaDon
), tg AS (
    SELECT d.KenhDatVe, TIMESTAMPDIFF(SECOND,m.Tao,m.TraDu) AS Giay
    FROM moc m JOIN DONDATVE d ON d.MaDon=m.MaDon
    JOIN SUATCHIEU s ON s.MaSuat=d.MaSuat
    WHERE m.TraDu>=m.Tao
      AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR s.MaPhong=@phong)
      AND (@kenh IS NULL OR d.KenhDatVe=@kenh)
)
SELECT KenhDatVe, COUNT(*) AS SoDon, ROUND(AVG(Giay)/60,2) AS PhutTB,
       SUM(Giay<120) AS Duoi2, SUM(Giay BETWEEN 120 AND 300) AS Tu2Den5,
       SUM(Giay>300) AS Tren5
FROM tg GROUP BY KenhDatVe ORDER BY KenhDatVe;

-- 5.2 | Gộp số lần thử và số tiền thành công theo đơn trước khi đếm đơn.
WITH thu AS (
    SELECT MaDon, COUNT(*) AS SoLanThu,
           SUM(CASE WHEN KetQua='Thành công' THEN SoTien ELSE 0 END) AS DaTra
    FROM LANTHANHTOAN GROUP BY MaDon HAVING COUNT(*)>=2
), nhom AS (
    SELECT t.SoLanThu, COUNT(*) AS SoDon,
           SUM(d.TrangThai IN ('Đã thanh toán','Hoàn tất')
               AND t.DaTra=d.TongTien AND t.DaTra>0) AS ThanhCong
    FROM thu t JOIN DONDATVE d ON d.MaDon=t.MaDon
    JOIN SUATCHIEU s ON s.MaSuat=d.MaSuat
    WHERE (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR s.MaPhong=@phong)
      AND (@kenh IS NULL OR d.KenhDatVe=@kenh)
    GROUP BY t.SoLanThu
)
SELECT SoLanThu, SoDon, ThanhCong, SoDon-ThanhCong AS ChuaThanhCong,
       ROUND(100*ThanhCong/SoDon,2) AS TyLePct,
       SUM(SoDon) OVER () AS TongDonThuLai, SUM(ThanhCong) OVER () AS TongThanhCong
FROM nhom ORDER BY SoLanThu;

-- 5.3 | Một lượt là một dòng LUOTSOATVE. Hạng 1 giữ cả các lý do đồng hạng.
WITH dem AS (
    SELECT l.MaPhong, p.TenPhong, l.MaNhanVien, n.HoTen, l.LyDoTuChoi, COUNT(*) AS SoLuot
    FROM LUOTSOATVE l JOIN PHONGCHIEU p ON p.MaPhong=l.MaPhong
    JOIN NHANVIEN n ON n.MaNhanVien=l.MaNhanVien
    JOIN VEXEMPHIM v ON v.MaVe=l.MaVe JOIN DONDATVE d ON d.MaDon=v.MaDon
    JOIN SUATCHIEU s ON s.MaSuat=v.MaSuat
    WHERE l.KetQua='Từ chối'
      AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR l.MaPhong=@phong)
      AND (@kenh IS NULL OR d.KenhDatVe=@kenh)
    GROUP BY l.MaPhong,p.TenPhong,l.MaNhanVien,n.HoTen,l.LyDoTuChoi
)
SELECT dem.*, DENSE_RANK() OVER (PARTITION BY MaPhong,MaNhanVien ORDER BY SoLuot DESC) AS XepHang
FROM dem ORDER BY MaPhong,MaNhanVien,XepHang,LyDoTuChoi;

-- 5.4 | Một lỗi trùng = một cặp suất và ghế. Một lỗi sai phòng = một vé.
-- Kiểm tra sai phòng cho cả vé đã hủy hoặc hết hạn. Dòng 0 chỉ là tổng hợp.
WITH loai AS (
    SELECT 'Trùng ghế' AS LoaiLoi UNION ALL SELECT 'Sai phòng'
), loi AS (
    SELECT 'Trùng ghế' AS LoaiLoi, v.MaSuat,v.MaGhe,
           GROUP_CONCAT(v.MaVe ORDER BY v.MaVe SEPARATOR ', ') AS MaVe,
           s.MaPhong AS PhongSuat,g.MaPhong AS PhongGhe, COUNT(*) AS SoVe
    FROM VEXEMPHIM v JOIN GHE g ON g.MaGhe=v.MaGhe JOIN SUATCHIEU s ON s.MaSuat=v.MaSuat
    JOIN DONDATVE d ON d.MaDon=v.MaDon
    WHERE v.TrangThai IN ('Đang giữ','Chưa sử dụng','Đã sử dụng')
      AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR s.MaPhong=@phong)
    GROUP BY v.MaSuat,v.MaGhe,s.MaPhong,g.MaPhong
    HAVING COUNT(*)>1 AND (@kenh IS NULL OR SUM(d.KenhDatVe=@kenh)>0)
    UNION ALL
    SELECT 'Sai phòng',v.MaSuat,v.MaGhe,v.MaVe,s.MaPhong,g.MaPhong,1
    FROM VEXEMPHIM v JOIN GHE g ON g.MaGhe=v.MaGhe JOIN SUATCHIEU s ON s.MaSuat=v.MaSuat
    JOIN DONDATVE d ON d.MaDon=v.MaDon
    WHERE g.MaPhong<>s.MaPhong
      AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR s.MaPhong=@phong)
      AND (@kenh IS NULL OR d.KenhDatVe=@kenh)
)
SELECT l.LoaiLoi, COUNT(x.MaSuat) OVER (PARTITION BY l.LoaiLoi) AS SoLoi,
       x.MaSuat,x.MaGhe,x.MaVe,x.PhongSuat,x.PhongGhe,x.SoVe
FROM loai l LEFT JOIN loi x ON x.LoaiLoi=l.LoaiLoi ORDER BY l.LoaiLoi,x.MaSuat,x.MaGhe;

-- 5.5 | Một vé có thể vi phạm cả hai quy tắc. Tính cả hai ngày biên.
WITH loai AS (
    SELECT 'Sai loại ghế' AS LoaiLoi UNION ALL SELECT 'Ngoài hiệu lực'
), ve AS (
    SELECT v.MaVe,v.MaDon,v.MaGhe,v.MaBangGia,g.MaLoaiGhe AS LoaiThuc,
           b.MaLoaiGhe AS LoaiGia, DATE(d.ThoiDiemDat) AS NgayDat,b.NgayBatDau,b.NgayKetThuc
    FROM VEXEMPHIM v JOIN GHE g ON g.MaGhe=v.MaGhe
    JOIN BANGGIAVE b ON b.MaBangGia=v.MaBangGia JOIN DONDATVE d ON d.MaDon=v.MaDon
    JOIN SUATCHIEU s ON s.MaSuat=v.MaSuat
    WHERE 1=1
      AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR s.MaPhong=@phong)
      AND (@kenh IS NULL OR d.KenhDatVe=@kenh)
), loi AS (
    SELECT 'Sai loại ghế' AS LoaiLoi,ve.* FROM ve WHERE LoaiThuc<>LoaiGia
    UNION ALL
    SELECT 'Ngoài hiệu lực',ve.* FROM ve
    WHERE NgayDat<NgayBatDau OR (NgayKetThuc IS NOT NULL AND NgayDat>NgayKetThuc)
)
SELECT l.LoaiLoi,COUNT(x.MaVe) OVER (PARTITION BY l.LoaiLoi) AS SoLoi,
       x.MaVe,x.MaDon,x.MaGhe,x.MaBangGia,x.LoaiThuc,x.LoaiGia,x.NgayDat,x.NgayBatDau,x.NgayKetThuc
FROM loai l LEFT JOIN loi x ON x.LoaiLoi=l.LoaiLoi ORDER BY l.LoaiLoi,x.MaVe;

-- 5.6 | So sánh nửa khoảng [bắt đầu, kết thúc). Hai suất nối tiếp không trùng.
SELECT p.MaPhong,p.TenPhong,a.MaSuat AS SuatA,b.MaSuat AS SuatB,
       GREATEST(a.ThoiGianBatDau,b.ThoiGianBatDau) AS TrungTu,
       LEAST(a.ThoiGianKetThuc,b.ThoiGianKetThuc) AS TrungDen,
       TIMESTAMPDIFF(SECOND,GREATEST(a.ThoiGianBatDau,b.ThoiGianBatDau),
                     LEAST(a.ThoiGianKetThuc,b.ThoiGianKetThuc)) AS GiayTrung
FROM SUATCHIEU a JOIN SUATCHIEU b ON a.MaPhong=b.MaPhong AND a.MaSuat<b.MaSuat
JOIN PHONGCHIEU p ON p.MaPhong=a.MaPhong
WHERE a.TrangThai<>'Đã hủy' AND b.TrangThai<>'Đã hủy'
  AND a.ThoiGianBatDau<b.ThoiGianKetThuc AND b.ThoiGianBatDau<a.ThoiGianKetThuc
  AND (@nam IS NULL OR YEAR(GREATEST(a.ThoiGianBatDau,b.ThoiGianBatDau))=@nam)
  AND (@phong IS NULL OR p.MaPhong=@phong)
ORDER BY p.MaPhong,TrungTu;

-- 5.7 | Không có ngày lập lịch: dùng giờ bắt đầu suất làm mốc thay thế.
-- Đối chiếu vai trò chính hiện lưu, không suy diễn quyền kiêm nhiệm.
WITH viec AS (
    SELECT 'Lập lịch' AS NghiepVu, s.MaSuat AS MaDoiTuong, s.MaNhanVien,
           s.ThoiGianBatDau AS ThoiDiem, 'Lập lịch' AS VaiTroCan,
           s.MaPhong, NULL AS KenhDatVe FROM SUATCHIEU s
    UNION ALL SELECT 'Lập đơn',d.MaDon,d.MaNhanVien,d.ThoiDiemDat,'Bán vé',s.MaPhong,d.KenhDatVe
    FROM DONDATVE d JOIN SUATCHIEU s ON s.MaSuat=d.MaSuat
    UNION ALL SELECT 'Thu ngân',t.MaLanThanhToan,t.MaNhanVien,t.ThoiDiemBatDau,'Thu ngân',s.MaPhong,d.KenhDatVe
    FROM LANTHANHTOAN t JOIN DONDATVE d ON d.MaDon=t.MaDon JOIN SUATCHIEU s ON s.MaSuat=d.MaSuat
    UNION ALL SELECT 'Soát vé',l.MaLuotSoat,l.MaNhanVien,l.ThoiDiemSoat,'Soát vé',l.MaPhong,d.KenhDatVe
    FROM LUOTSOATVE l JOIN VEXEMPHIM ve ON ve.MaVe=l.MaVe JOIN DONDATVE d ON d.MaDon=ve.MaDon
)
SELECT n.MaNhanVien,n.HoTen,v.NghiepVu,v.MaDoiTuong,v.ThoiDiem,n.NgayVaoLam,
       n.VaiTro,v.VaiTroCan,(n.VaiTro<>v.VaiTroCan) AS SaiVaiTro,
       (DATE(v.ThoiDiem)<n.NgayVaoLam) AS TruocNgayLam
FROM viec v JOIN NHANVIEN n ON n.MaNhanVien=v.MaNhanVien
WHERE (n.VaiTro<>v.VaiTroCan OR DATE(v.ThoiDiem)<n.NgayVaoLam)
  AND (@nam IS NULL OR YEAR(v.ThoiDiem)=@nam)
  AND (@phong IS NULL OR v.MaPhong=@phong)
  AND (@kenh IS NULL OR v.KenhDatVe=@kenh)
ORDER BY n.MaNhanVien,v.ThoiDiem,v.MaDoiTuong;

-- 5.8 | Ảnh chụp tại cuối suất. NULL là chưa giao đủ, giao muộn cũng trễ hạn.
-- Tách riêng tỷ lệ còn thiếu tại thời điểm xem dữ liệu. Đếm dòng, không SUM(SoLuong).
SELECT m.LoaiMatHang, COUNT(*) AS TongDong,
       SUM(c.ThoiDiemGiao IS NULL) AS ConThieu,
       SUM(IF(c.ThoiDiemGiao>s.ThoiGianKetThuc,1,0)) AS GiaoMuon,
       SUM(c.ThoiDiemGiao IS NULL OR c.ThoiDiemGiao>s.ThoiGianKetThuc) AS ThieuCuoiSuat,
       ROUND(100*SUM(c.ThoiDiemGiao IS NULL OR c.ThoiDiemGiao>s.ThoiGianKetThuc)/COUNT(*),2) AS TyLePct,
       ROUND(100*SUM(c.ThoiDiemGiao IS NULL)/COUNT(*),2) AS ConThieuPct
FROM CHITIETDOAN c JOIN MATHANGDOAN m ON m.MaMatHang=c.MaMatHang
JOIN DONDATVE d ON d.MaDon=c.MaDon JOIN SUATCHIEU s ON s.MaSuat=d.MaSuat
WHERE d.TrangThai IN ('Đã thanh toán','Hoàn tất') AND s.TrangThai='Đã kết thúc'
  AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
  AND (@phong IS NULL OR s.MaPhong=@phong)
  AND (@kenh IS NULL OR d.KenhDatVe=@kenh)
GROUP BY m.LoaiMatHang ORDER BY TyLePct DESC,m.LoaiMatHang;

-- 5.9 | Tất cả đơn, kể cả đã hủy. Khách không có đơn là phân khúc riêng.
WITH loai AS (
    SELECT 'Đơn trước đăng ký' AS Nhom UNION ALL SELECT 'Khách chưa có đơn'
), ds AS (
    SELECT 'Đơn trước đăng ký' AS Nhom,k.MaKhachHang,k.NgayDangKy,d.MaDon,d.ThoiDiemDat
    FROM KHACHHANG k JOIN DONDATVE d ON d.MaKhachHang=k.MaKhachHang
    JOIN SUATCHIEU s ON s.MaSuat=d.MaSuat
    WHERE d.ThoiDiemDat<k.NgayDangKy
      AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR s.MaPhong=@phong)
      AND (@kenh IS NULL OR d.KenhDatVe=@kenh)
    UNION ALL
    SELECT 'Khách chưa có đơn',k.MaKhachHang,k.NgayDangKy,NULL,NULL FROM KHACHHANG k
    WHERE NOT EXISTS (SELECT 1 FROM DONDATVE d WHERE d.MaKhachHang=k.MaKhachHang)
)
SELECT l.Nhom, COUNT(x.MaKhachHang) OVER (PARTITION BY l.Nhom) AS SoLuong,
       x.MaKhachHang,x.NgayDangKy,x.MaDon,x.ThoiDiemDat
FROM loai l LEFT JOIN ds x ON x.Nhom=l.Nhom ORDER BY l.Nhom,x.MaKhachHang,x.MaDon;

-- 5.10 | Một phim nhiều thể loại xuất hiện ở từng nhóm. Đếm tổng trước khi nối.
-- Không có suất = chưa có bản ghi nào, gồm cả khi kiểm kê suất hủy.
WITH loai AS (
    SELECT 'Phim thiếu thể loại' AS Nhom UNION ALL SELECT 'Phim không có suất'
    UNION ALL SELECT 'Suất ngoài kỳ chiếu'
), ds AS (
    SELECT 'Phim thiếu thể loại' AS Nhom,p.MaPhim,NULL AS MaSuat,NULL AS BatDau FROM PHIM p
    WHERE NOT EXISTS (SELECT 1 FROM PHIM_THELOAI t WHERE t.MaPhim=p.MaPhim)
      AND (@nam IS NULL OR YEAR(p.NgayKhoiChieu)=@nam)
    UNION ALL
    SELECT 'Phim không có suất',p.MaPhim,NULL,NULL FROM PHIM p
    WHERE NOT EXISTS (SELECT 1 FROM SUATCHIEU s WHERE s.MaPhim=p.MaPhim)
      AND (@nam IS NULL OR YEAR(p.NgayKhoiChieu)=@nam)
    UNION ALL
    SELECT 'Suất ngoài kỳ chiếu',p.MaPhim,s.MaSuat,s.ThoiGianBatDau
    FROM PHIM p JOIN SUATCHIEU s ON s.MaPhim=p.MaPhim
    WHERE (DATE(s.ThoiGianBatDau)<p.NgayKhoiChieu
       OR (p.NgayKetThuc IS NOT NULL AND DATE(s.ThoiGianBatDau)>p.NgayKetThuc))
      AND (@nam IS NULL OR YEAR(s.ThoiGianBatDau)=@nam)
      AND (@phong IS NULL OR s.MaPhong=@phong)
), dem AS (
    SELECT ds.*, COUNT(*) OVER (PARTITION BY Nhom) AS TongNhom FROM ds
)
SELECT l.Nhom,COALESCE(x.TongNhom,0) AS TongNhom,
       CASE WHEN x.MaPhim IS NOT NULL THEN COALESCE(t.TenTheLoai,'Chưa gán') END AS TheLoai,
       COUNT(x.MaPhim) OVER (PARTITION BY l.Nhom,t.MaTheLoai) AS SoTheoLoai,
       x.MaPhim,p.TenPhim,x.MaSuat,x.BatDau,p.NgayKhoiChieu,p.NgayKetThuc
FROM loai l LEFT JOIN dem x ON x.Nhom=l.Nhom LEFT JOIN PHIM p ON p.MaPhim=x.MaPhim
LEFT JOIN PHIM_THELOAI pt ON pt.MaPhim=x.MaPhim LEFT JOIN THELOAI t ON t.MaTheLoai=pt.MaTheLoai
ORDER BY l.Nhom,TheLoai,x.MaPhim,x.MaSuat;
