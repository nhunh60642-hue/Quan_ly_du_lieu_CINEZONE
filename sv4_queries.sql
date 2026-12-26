-- SV4: Bán hàng và kinh doanh bắp nước
USE mis_rap_phim_cinezone;
-- TODO: giải 10 câu tại đây; sau đó đưa SQL đã kiểm tra vào module dashboard tương ứng.

-- Câu 4.1: Xếp hạng mặt hàng theo số phần bán và số đơn khác nhau chứa mặt hàng đó. Mặt hàng nào bán nhiều phần trong ít đơn?
-- Bảng: MATHANGDOAN,CHITIETDOAN,DONDATVE
SELECT
    m.MaMatHang,
    m.TenMatHang,
    m.LoaiMatHang,
    SUM(c.SoLuong) AS TongSoPhanBan,
    COUNT(DISTINCT c.MaDon) AS SoDon,
    ROUND(
        SUM(c.SoLuong) /
        NULLIF(COUNT(DISTINCT c.MaDon), 0),
        2
    ) AS SoPhanTrungBinhMoiDon
FROM MATHANGDOAN m
JOIN CHITIETDOAN c
    ON m.MaMatHang = c.MaMatHang
JOIN DONDATVE d
    ON c.MaDon = d.MaDon
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
GROUP BY
    m.MaMatHang,
    m.TenMatHang,
    m.LoaiMatHang
ORDER BY
    TongSoPhanBan DESC,
    SoDon DESC;

-- Câu 4.2: Những cặp mặt hàng khác nhau nào thường xuất hiện cùng một đơn đã thanh toán nhất? Chỉ tính mỗi cặp một lần trong một đơn.
-- Bảng: CHITIETDOAN,MATHANGDOAN,DONDATVE
SELECT
    m1.MaMatHang AS MaMatHang1,
    m1.TenMatHang AS TenMatHang1,
    m2.MaMatHang AS MaMatHang2,
    m2.TenMatHang AS TenMatHang2,
    CONCAT(
        m1.TenMatHang, ' + ', m2.TenMatHang
    ) AS CapMatHang,
    COUNT(DISTINCT c1.MaDon) AS SoDonMuaCung
FROM CHITIETDOAN c1
JOIN CHITIETDOAN c2
    ON c1.MaDon = c2.MaDon
    AND c1.MaMatHang < c2.MaMatHang
JOIN MATHANGDOAN m1
    ON c1.MaMatHang = m1.MaMatHang
JOIN MATHANGDOAN m2
    ON c2.MaMatHang = m2.MaMatHang
JOIN DONDATVE d
    ON c1.MaDon = d.MaDon
WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
GROUP BY
    m1.MaMatHang,
    m1.TenMatHang,
    m2.MaMatHang,
    m2.TenMatHang
ORDER BY
    SoDonMuaCung DESC,
    m1.MaMatHang,
    m2.MaMatHang;

-- Câu 4.3: Tỷ lệ đơn có mua bắp nước thay đổi ra sao theo nhóm số vé trong đơn (1, 2, từ 3 vé) và thể loại phim? Mỗi dòng phân tích theo một thể loại.
-- Bảng: DONDATVE,VEXEMPHIM,SUATCHIEU,PHIM,PHIM_THELOAI,THELOAI,CHITIETDOAN
WITH ThongKeDon AS (
    SELECT
        d.MaDon,
        s.MaPhim,
        COUNT(DISTINCT v.MaVe) AS SoVe,
        CASE
            WHEN EXISTS (
                SELECT 1
                FROM CHITIETDOAN c
                WHERE c.MaDon = d.MaDon
            ) THEN 1
            ELSE 0
        END AS CoMuaDoAn
    FROM DONDATVE d
    JOIN VEXEMPHIM v
        ON d.MaDon = v.MaDon
    JOIN SUATCHIEU s
        ON d.MaSuat = s.MaSuat
    WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
        AND v.TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
    GROUP BY
        d.MaDon,
        s.MaPhim
)

SELECT
    t.TenTheLoai,

    ROUND(
        100.0 * SUM(
            CASE WHEN k.SoVe = 1
                THEN k.CoMuaDoAn ELSE 0 END
        ) / NULLIF(SUM(
            CASE WHEN k.SoVe = 1
                THEN 1 ELSE 0 END
        ), 0), 2
    ) AS TyLeNhom1Ve,

    ROUND(
        100.0 * SUM(
            CASE WHEN k.SoVe = 2
                THEN k.CoMuaDoAn ELSE 0 END
        ) / NULLIF(SUM(
            CASE WHEN k.SoVe = 2
                THEN 1 ELSE 0 END
        ), 0), 2
    ) AS TyLeNhom2Ve,

    ROUND(
        100.0 * SUM(
            CASE WHEN k.SoVe >= 3
                THEN k.CoMuaDoAn ELSE 0 END
        ) / NULLIF(SUM(
            CASE WHEN k.SoVe >= 3
                THEN 1 ELSE 0 END
        ), 0), 2
    ) AS TyLeNhomTu3Ve

FROM ThongKeDon k
JOIN PHIM p
    ON k.MaPhim = p.MaPhim
JOIN PHIM_THELOAI pt
    ON p.MaPhim = pt.MaPhim
JOIN THELOAI t
    ON pt.MaTheLoai = t.MaTheLoai

GROUP BY
    t.MaTheLoai,
    t.TenTheLoai

ORDER BY
    t.TenTheLoai;

-- Câu 4.4: Các đơn có ít nhất một vé thuộc loại ghế VIP so với đơn chỉ có ghế thường chọn combo với tỷ lệ bao nhiêu? Kèm mức giá niêm yết bình quân của vé.
-- Bảng: DONDATVE,VEXEMPHIM,GHE,LOAIGHE,BANGGIAVE,CHITIETDOAN,MATHANGDOAN
WITH ThongKeDon AS (
    SELECT
        d.MaDon,

        CASE
            WHEN MAX(
                CASE
                    WHEN lg.TenLoaiGhe = 'VIP'
                    THEN 1 ELSE 0
                END
            ) = 1
            THEN 'Có ghế VIP'
            ELSE 'Chỉ ghế thường'
        END AS NhomDon,

        COUNT(v.MaVe) AS SoVe,

        SUM(bg.DonGia) AS TongGiaNiemYet,

        CASE
            WHEN EXISTS (
                SELECT 1
                FROM CHITIETDOAN c
                JOIN MATHANGDOAN m
                    ON c.MaMatHang = m.MaMatHang
                WHERE c.MaDon = d.MaDon
                    AND m.LoaiMatHang = 'Combo'
            )
            THEN 1
            ELSE 0
        END AS CoMuaCombo

    FROM DONDATVE d

    JOIN VEXEMPHIM v
        ON d.MaDon = v.MaDon

    JOIN GHE g
        ON v.MaGhe = g.MaGhe

    JOIN LOAIGHE lg
        ON g.MaLoaiGhe = lg.MaLoaiGhe

    JOIN BANGGIAVE bg
        ON v.MaBangGia = bg.MaBangGia

    WHERE d.TrangThai IN (
        'Đã thanh toán', 'Hoàn tất'
    )
        AND v.TrangThai IN (
            'Chưa sử dụng', 'Đã sử dụng'
        )

    GROUP BY d.MaDon
    HAVING
        MAX(CASE
            WHEN lg.TenLoaiGhe = 'VIP' THEN 1
            ELSE 0
        END) = 1
        OR MAX(CASE
            WHEN lg.TenLoaiGhe <> 'Thường' THEN 1
            ELSE 0
        END) = 0
)

SELECT
    NhomDon,

    COUNT(*) AS TongSoDon,

    SUM(CoMuaCombo) AS SoDonMuaCombo,

    ROUND(
        100.0 * SUM(CoMuaCombo) /
        NULLIF(COUNT(*), 0),
        2
    ) AS TyLeChonCombo,

    ROUND(
        SUM(TongGiaNiemYet) /
        NULLIF(SUM(SoVe), 0),
        2
    ) AS GiaNiemYetBinhQuan

FROM ThongKeDon

GROUP BY NhomDon

ORDER BY NhomDon;


-- Câu 4.5: Đồ ăn đã giao đủ được giao trước hay sau giờ chiếu bao nhiêu phút, theo phòng và nhóm mặt hàng?
-- Bảng: CHITIETDOAN,MATHANGDOAN,DONDATVE,SUATCHIEU,PHONGCHIEU
SELECT
    p.TenPhong,

    m.LoaiMatHang,

    COUNT(*) AS SoLuotGiao,

    ROUND(
        AVG(
            TIMESTAMPDIFF(
                SECOND,
                s.ThoiGianBatDau,
                c.ThoiDiemGiao
            ) / 60.0
        ),
        2
    ) AS SoPhutChenhLechBinhQuan

FROM CHITIETDOAN c

JOIN MATHANGDOAN m
    ON c.MaMatHang = m.MaMatHang

JOIN DONDATVE d
    ON c.MaDon = d.MaDon

JOIN SUATCHIEU s
    ON d.MaSuat = s.MaSuat

JOIN PHONGCHIEU p
    ON s.MaPhong = p.MaPhong

WHERE c.ThoiDiemGiao IS NOT NULL
    AND d.TrangThai IN (
        'Đã thanh toán', 'Hoàn tất'
    )

GROUP BY
    p.MaPhong,
    p.TenPhong,
    m.LoaiMatHang

ORDER BY
    p.TenPhong,
    m.LoaiMatHang;


-- Câu 4.6: Bao nhiêu khách hàng đã mua lại cùng một mặt hàng đồ ăn ở hai đơn thanh toán khác nhau? Mặt hàng nào có nhiều khách mua lại nhất?
-- Bảng: KHACHHANG,DONDATVE,CHITIETDOAN,MATHANGDOAN
WITH KhachMuaLai AS (
    SELECT
        k.MaKhachHang,
        c.MaMatHang,
        COUNT(DISTINCT d.MaDon) AS SoDonDaMua

    FROM KHACHHANG k

    JOIN DONDATVE d
        ON k.MaKhachHang = d.MaKhachHang

    JOIN CHITIETDOAN c
        ON d.MaDon = c.MaDon

    WHERE d.TrangThai IN (
        'Đã thanh toán', 'Hoàn tất'
    )

    GROUP BY
        k.MaKhachHang,
        c.MaMatHang

    HAVING COUNT(DISTINCT d.MaDon) >= 2
)

SELECT
    m.MaMatHang,
    m.TenMatHang,
    m.LoaiMatHang,
    COUNT(DISTINCT k.MaKhachHang) AS SoKhachMuaLai

FROM MATHANGDOAN m

LEFT JOIN KhachMuaLai k
    ON m.MaMatHang = k.MaMatHang

GROUP BY
    m.MaMatHang,
    m.TenMatHang,
    m.LoaiMatHang

ORDER BY
    SoKhachMuaLai DESC,
    m.MaMatHang;

WITH KhachMuaLai AS (
    SELECT
        d.MaKhachHang,
        c.MaMatHang
    FROM DONDATVE d
    JOIN CHITIETDOAN c
        ON d.MaDon = c.MaDon
    WHERE d.TrangThai IN (
        'Đã thanh toán', 'Hoàn tất'
    )
    GROUP BY
        d.MaKhachHang,
        c.MaMatHang
    HAVING COUNT(DISTINCT d.MaDon) >= 2
)
SELECT
    COUNT(DISTINCT MaKhachHang) AS TongSoKhachMuaLai
FROM KhachMuaLai;


-- Câu 4.7: Trung bình mỗi đơn có mua đồ ăn chứa bao nhiêu phần combo qua từng kênh đặt vé? Đơn không có combo nhưng có đồ ăn tính 0.
-- Bảng: DONDATVE,CHITIETDOAN,MATHANGDOAN

WITH ThongKeCombo AS (
    SELECT
        d.MaDon,
        d.KenhDatVe,

        SUM(
            CASE
                WHEN m.LoaiMatHang = 'Combo'
                THEN c.SoLuong
                ELSE 0
            END
        ) AS SoPhanCombo

    FROM DONDATVE d

    JOIN CHITIETDOAN c
        ON d.MaDon = c.MaDon

    JOIN MATHANGDOAN m
        ON c.MaMatHang = m.MaMatHang

    WHERE d.TrangThai IN (
        'Đã thanh toán', 'Hoàn tất'
    )

    GROUP BY
        d.MaDon,
        d.KenhDatVe
)

SELECT
    KenhDatVe,

    COUNT(*) AS SoDonCoDoAn,

    SUM(SoPhanCombo) AS TongSoPhanCombo,

    ROUND(
        AVG(SoPhanCombo), 2
    ) AS SoPhanComboTrungBinh

FROM ThongKeCombo

GROUP BY KenhDatVe

ORDER BY SoPhanComboTrungBinh DESC;


-- Câu 4.8: Thời gian xử lý lần thanh toán thành công bình quân của đơn có combo so với đơn chỉ mua mặt hàng lẻ theo phương thức thanh toán là bao lâu?
-- Bảng: DONDATVE,CHITIETDOAN,MATHANGDOAN,LANTHANHTOAN
WITH ThongKeThanhToan AS (
    SELECT
        d.MaDon,
        t.PhuongThuc,

        CASE
            WHEN EXISTS (
                SELECT 1
                FROM CHITIETDOAN c
                JOIN MATHANGDOAN m
                    ON c.MaMatHang = m.MaMatHang
                WHERE c.MaDon = d.MaDon
                    AND m.LoaiMatHang = 'Combo'
            )
            THEN 'Có combo'
            ELSE 'Chỉ mua mặt hàng lẻ'
        END AS NhomDon,

        TIMESTAMPDIFF(
            SECOND,
            t.ThoiDiemBatDau,
            t.ThoiDiemKetThuc
        ) AS SoGiayXuLy

    FROM DONDATVE d

    JOIN LANTHANHTOAN t
        ON d.MaDon = t.MaDon

    WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
        AND t.KetQua = 'Thành công'
        AND t.ThoiDiemKetThuc IS NOT NULL

        AND EXISTS (
            SELECT 1
            FROM CHITIETDOAN c
            WHERE c.MaDon = d.MaDon
        )
)

SELECT
    PhuongThuc,

    ROUND(
        AVG(
            CASE
                WHEN NhomDon = 'Có combo'
                THEN SoGiayXuLy
            END
        ), 2
    ) AS ThoiGianTBCoCombo,

    ROUND(
        AVG(
            CASE
                WHEN NhomDon = 'Chỉ mua mặt hàng lẻ'
                THEN SoGiayXuLy
            END
        ), 2
    ) AS ThoiGianTBMatHangLe

FROM ThongKeThanhToan

GROUP BY PhuongThuc

ORDER BY PhuongThuc;

-- Câu 4.9: Số phần bắp nước nằm trong đơn kết thúc do hủy hoặc hết hạn trước thanh toán là bao nhiêu, theo mặt hàng và lý do kết thúc đơn? Đây là nhu cầu chưa chuyển đổi, không phải thất thoát hàng.
-- Bảng: DONDATVE,CHITIETDOAN,MATHANGDOAN,LICHSUTRANGTHAIDON
WITH LichSuCuoi AS (
    SELECT
        MaDon,
        TrangThaiTruoc,
        TrangThaiSau,
        LyDo,

        ROW_NUMBER() OVER (
            PARTITION BY MaDon
            ORDER BY ThoiDiem DESC, MaSuKien DESC
        ) AS STT

    FROM LICHSUTRANGTHAIDON
),

DonChuaThanhToan AS (
    SELECT
        d.MaDon,
        l.TrangThaiSau AS LyDoKetThuc

    FROM DONDATVE d

    JOIN LichSuCuoi l
        ON d.MaDon = l.MaDon
        AND l.STT = 1

    WHERE d.TrangThai IN ('Đã hủy', 'Hết hạn')

        AND l.TrangThaiSau = d.TrangThai

        AND l.TrangThaiTruoc IN (
            'Nháp',
            'Đang giữ ghế',
            'Chờ thanh toán'
        )

        AND NOT EXISTS (
            SELECT 1
            FROM LANTHANHTOAN t
            WHERE t.MaDon = d.MaDon
                AND t.KetQua = 'Thành công'
        )
)

SELECT
    m.TenMatHang,

    SUM(
        CASE
            WHEN d.LyDoKetThuc = 'Đã hủy'
            THEN c.SoLuong
            ELSE 0
        END
    ) AS SoPhanDonHuy,

    SUM(
        CASE
            WHEN d.LyDoKetThuc = 'Hết hạn'
            THEN c.SoLuong
            ELSE 0
        END
    ) AS SoPhanDonHetHan,

    SUM(c.SoLuong) AS TongSoPhanChuaChuyenDoi

FROM DonChuaThanhToan d

JOIN CHITIETDOAN c
    ON d.MaDon = c.MaDon

JOIN MATHANGDOAN m
    ON c.MaMatHang = m.MaMatHang

GROUP BY
    m.MaMatHang,
    m.TenMatHang

ORDER BY
    TongSoPhanChuaChuyenDoi DESC,
    m.MaMatHang;

-- Câu 4.10: Trong các đơn tại quầy có đồ ăn đã giao đủ và có lượt vào rạp thành công, tỷ lệ đơn giao đủ tất cả món trước lần soát thành công đầu tiên là bao nhiêu theo nhân viên lập đơn? Không quy kết nhân viên là người giao hàng.
-- Bảng: NHANVIEN,DONDATVE,CHITIETDOAN,VEXEMPHIM,LUOTSOATVE
WITH GiaoDuDoAn AS (
    SELECT
        MaDon,
        MAX(ThoiDiemGiao) AS ThoiDiemGiaoCuoi
    FROM CHITIETDOAN
    GROUP BY MaDon
    HAVING COUNT(*) = COUNT(ThoiDiemGiao)
),

SoatVeDauTien AS (
    SELECT
        v.MaDon,
        MIN(l.ThoiDiemSoat) AS ThoiDiemSoatDau

    FROM VEXEMPHIM v

    JOIN LUOTSOATVE l
        ON v.MaVe = l.MaVe

    WHERE l.KetQua = 'Thành công'

    GROUP BY v.MaDon
),

DonDuDieuKien AS (
    SELECT
        d.MaDon,
        d.MaNhanVien,

        CASE
            WHEN g.ThoiDiemGiaoCuoi
                < s.ThoiDiemSoatDau
            THEN 1
            ELSE 0
        END AS GiaoTruocSoatVe

    FROM DONDATVE d

    JOIN GiaoDuDoAn g
        ON d.MaDon = g.MaDon

    JOIN SoatVeDauTien s
        ON d.MaDon = s.MaDon

    WHERE d.KenhDatVe = 'Tại quầy'

        AND d.TrangThai IN (
            'Đã thanh toán',
            'Hoàn tất'
        )
)

SELECT
    n.MaNhanVien,
    n.HoTen,

    COUNT(*) AS TongSoDonDuDieuKien,

    SUM(d.GiaoTruocSoatVe)
        AS SoDonGiaoTruocSoatVe,

    ROUND(
        100.0 * SUM(d.GiaoTruocSoatVe)
        / NULLIF(COUNT(*), 0),
        2
    ) AS TyLeGiaoTruocSoatVe

FROM DonDuDieuKien d

JOIN NHANVIEN n
    ON d.MaNhanVien = n.MaNhanVien

GROUP BY
    n.MaNhanVien,
    n.HoTen

ORDER BY
    TyLeGiaoTruocSoatVe DESC,
    n.MaNhanVien;
