##TẢI VỀ BỎ CHỮ S TRONG TÊN FILE LÀ CHẠY DC NHA, ĐỂ THÀNH FOOD.PY LÀ CHẠY ĐƯỢC DO BAN ĐẦU FILE GỐC TÊN NÓ GIỐNG NHAU TẢI LÊN BỊ TRUNG NÊN PHẢI ĐỔI TÊN HJHJ
"""SV4 — Bán hàng và kinh doanh bắp nước.
Mỗi hàm trả về pandas.DataFrame; tự viết SQL theo phiếu câu hỏi.
Không đổi tên hàm hoặc chữ ký hàm khi tích hợp.
"""
from ..contracts import Report, pending


def report_01(db, filters):
    # Cau 4.1: Xep hang mat hang theo so phan ban

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
        SELECT
            m.TenMatHang,
            SUM(c.SoLuong) AS TongSoPhanBan,
            COUNT(DISTINCT c.MaDon) AS SoDon,
            ROUND(
                SUM(c.SoLuong) /
                NULLIF(COUNT(DISTINCT c.MaDon), 0),
                2
            ) AS SoPhanTrungBinhMoiDon,
            m.MaMatHang,
            m.LoaiMatHang
        FROM MATHANGDOAN m
        JOIN CHITIETDOAN c
            ON m.MaMatHang = c.MaMatHang
        JOIN DONDATVE d
            ON c.MaDon = d.MaDon
        JOIN SUATCHIEU s
            ON d.MaSuat = s.MaSuat
        WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
            AND {where_sql}
        GROUP BY
            m.MaMatHang,
            m.TenMatHang,
            m.LoaiMatHang
        ORDER BY
            TongSoPhanBan DESC,
            SoDon DESC
    """

    return db.query(sql, params)

def report_02(db, filters):
    # Cau 4.2: Cac cap mat hang thuong duoc mua cung nhau

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
        SELECT
            CONCAT(
                m1.TenMatHang, ' + ', m2.TenMatHang
            ) AS CapMatHang,
            COUNT(DISTINCT c1.MaDon) AS SoDonMuaCung,
            m1.MaMatHang AS MaMatHang1,
            m1.TenMatHang AS TenMatHang1,
            m2.MaMatHang AS MaMatHang2,
            m2.TenMatHang AS TenMatHang2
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
        JOIN SUATCHIEU s
            ON d.MaSuat = s.MaSuat
        WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
            AND {where_sql}
        GROUP BY
            m1.MaMatHang,
            m1.TenMatHang,
            m2.MaMatHang,
            m2.TenMatHang
        ORDER BY
            SoDonMuaCung DESC,
            m1.MaMatHang,
            m2.MaMatHang
        LIMIT 15
    """

    return db.query(sql, params)



def report_03(db, filters):
    # Cau 4.3: Ty le mua bap nuoc
    # theo nhom so ve va the loai phim

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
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
                AND {where_sql}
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
            t.TenTheLoai
    """

    return db.query(sql, params)


def report_04(db, filters):
    # Cau 4.4: So sanh ty le chon combo
    # giua don co ghe VIP va don chi co ghe thuong

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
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

            JOIN SUATCHIEU s
                ON d.MaSuat = s.MaSuat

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
                AND {where_sql}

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

            ROUND(
                100.0 * SUM(CoMuaCombo) /
                NULLIF(COUNT(*), 0),
                2
            ) AS TyLeChonCombo,

            COUNT(*) AS TongSoDon,

            SUM(CoMuaCombo) AS SoDonMuaCombo,

            ROUND(
                SUM(TongGiaNiemYet) /
                NULLIF(SUM(SoVe), 0),
                2
            ) AS GiaNiemYetBinhQuan

        FROM ThongKeDon

        GROUP BY NhomDon

        ORDER BY NhomDon
    """

    return db.query(sql, params)



def report_05(db, filters):
    # Cau 4.5: Thoi gian giao do an
    # so voi gio bat dau suat chieu

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
        SELECT
            CONCAT(
                p.TenPhong, ' - ', m.LoaiMatHang
            ) AS NhomGiao,

            ROUND(
                AVG(
                    TIMESTAMPDIFF(
                        SECOND,
                        s.ThoiGianBatDau,
                        c.ThoiDiemGiao
                    ) / 60.0
                ),
                2
            ) AS SoPhutChenhLechBinhQuan,

            COUNT(*) AS SoLuotGiao,

            p.TenPhong,
            m.LoaiMatHang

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
            AND {where_sql}

        GROUP BY
            p.MaPhong,
            p.TenPhong,
            m.LoaiMatHang

        ORDER BY
            p.TenPhong,
            m.LoaiMatHang
    """

    return db.query(sql, params)


def report_06(db, filters):
    # Cau 4.6: Khach hang mua lai cung mat hang

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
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

            JOIN SUATCHIEU s
                ON d.MaSuat = s.MaSuat

            WHERE d.TrangThai IN (
                'Đã thanh toán', 'Hoàn tất'
            )
                AND {where_sql}

            GROUP BY
                k.MaKhachHang,
                c.MaMatHang

            HAVING COUNT(DISTINCT d.MaDon) >= 2
        )

        SELECT
            m.TenMatHang,
            COUNT(DISTINCT k.MaKhachHang) AS SoKhachMuaLai,
            m.MaMatHang,
            m.LoaiMatHang

        FROM MATHANGDOAN m

        LEFT JOIN KhachMuaLai k
            ON m.MaMatHang = k.MaMatHang

        GROUP BY
            m.MaMatHang,
            m.TenMatHang,
            m.LoaiMatHang

        ORDER BY
            SoKhachMuaLai DESC,
            m.MaMatHang
    """

    return db.query(sql, params)




def report_07(db, filters):
    # Cau 4.7: So phan combo trung binh theo kenh dat ve

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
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

            JOIN SUATCHIEU s
                ON d.MaSuat = s.MaSuat

            JOIN CHITIETDOAN c
                ON d.MaDon = c.MaDon

            JOIN MATHANGDOAN m
                ON c.MaMatHang = m.MaMatHang

            WHERE d.TrangThai IN (
                'Đã thanh toán', 'Hoàn tất'
            )
                AND {where_sql}

            GROUP BY
                d.MaDon,
                d.KenhDatVe
        )

        SELECT
            KenhDatVe,

            ROUND(
                AVG(SoPhanCombo), 2
            ) AS SoPhanComboTrungBinh,

            COUNT(*) AS SoDonCoDoAn,

            SUM(SoPhanCombo) AS TongSoPhanCombo

        FROM ThongKeCombo

        GROUP BY KenhDatVe

        ORDER BY SoPhanComboTrungBinh DESC
    """

    return db.query(sql, params)


def report_08(db, filters):
    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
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

            JOIN SUATCHIEU s
                ON d.MaSuat = s.MaSuat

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

                AND {where_sql}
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

        ORDER BY PhuongThuc
    """

    return db.query(sql, params)

def report_09(db, filters):
    # Cau 4.9: Nhu cau bap nuoc chua chuyen doi

    where_sql, params = filters.screening_where("s", "d")

    sql = f"""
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

            JOIN SUATCHIEU s
                ON d.MaSuat = s.MaSuat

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

                AND ({where_sql})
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
            ) AS SoPhanDonHetHan

        FROM DonChuaThanhToan d

        JOIN CHITIETDOAN c
            ON d.MaDon = c.MaDon

        JOIN MATHANGDOAN m
            ON c.MaMatHang = m.MaMatHang

        GROUP BY
            m.MaMatHang,
            m.TenMatHang

        ORDER BY
            SUM(c.SoLuong) DESC,
            m.MaMatHang
    """

    return db.query(sql, params)


def report_10(db, filters):
    where, params = filters.screening_where("s", "d")

    sql = f"""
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
                        < sv.ThoiDiemSoatDau
                    THEN 1
                    ELSE 0
                END AS GiaoTruocSoatVe

            FROM DONDATVE d

            JOIN SUATCHIEU s
                ON d.MaSuat = s.MaSuat

            JOIN GiaoDuDoAn g
                ON d.MaDon = g.MaDon

            JOIN SoatVeDauTien sv
                ON d.MaDon = sv.MaDon

            WHERE ({where})

                AND d.KenhDatVe = 'Tại quầy'

                AND d.TrangThai IN (
                    'Đã thanh toán',
                    'Hoàn tất'
                )
        )

        SELECT
            n.MaNhanVien,

            ROUND(
                100.0 * SUM(d.GiaoTruocSoatVe)
                / NULLIF(COUNT(*), 0),
                2
             ) AS TyLeGiaoTruocSoatVe,

            n.HoTen,

            COUNT(*) AS TongSoDonDuDieuKien,

            SUM(d.GiaoTruocSoatVe)
                AS SoDonGiaoTruocSoatVe

        FROM DonDuDieuKien d

        JOIN NHANVIEN n
            ON d.MaNhanVien = n.MaNhanVien

        GROUP BY
            n.MaNhanVien,
            n.HoTen

        ORDER BY
            TyLeGiaoTruocSoatVe DESC,
            n.MaNhanVien
    """

    return db.query(sql, params)


REPORTS = [
    Report('4.1', 'Xếp hạng mặt hàng theo số phần bán và số đơn khác nhau chứa mặt hàng đó. Mặt hàng nào bán nhiều phần trong ít đơn?', report_01, 'MATHANGDOAN,CHITIETDOAN,DONDATVE', 'Horizontal Bar'),
    Report('4.2', 'Những cặp mặt hàng khác nhau nào thường xuất hiện cùng một đơn đã thanh toán nhất? Chỉ tính mỗi cặp một lần trong một đơn.', report_02, 'CHITIETDOAN,MATHANGDOAN,DONDATVE', 'Horizontal Bar'),
    Report('4.3', 'Tỷ lệ đơn có mua bắp nước thay đổi ra sao theo nhóm số vé trong đơn (1, 2, từ 3 vé) và thể loại phim? Mỗi dòng phân tích theo một thể loại.', report_03, 'DONDATVE,VEXEMPHIM,SUATCHIEU,PHIM,PHIM_THELOAI,THELOAI,CHITIETDOAN', 'Grouped Bar'),
    Report('4.4', 'Các đơn có ít nhất một vé thuộc loại ghế VIP so với đơn chỉ có ghế thường chọn combo với tỷ lệ bao nhiêu? Kèm mức giá niêm yết bình quân của vé.', report_04, 'DONDATVE,VEXEMPHIM,GHE,LOAIGHE,BANGGIAVE,CHITIETDOAN,MATHANGDOAN', 'Horizontal Bar'),
    Report('4.5', 'Đồ ăn đã giao đủ được giao trước hay sau giờ chiếu bao nhiêu phút, theo phòng và nhóm mặt hàng?', report_05, 'CHITIETDOAN,MATHANGDOAN,DONDATVE,SUATCHIEU,PHONGCHIEU', 'Bar'),
    Report('4.6', 'Bao nhiêu khách hàng đã mua lại cùng một mặt hàng đồ ăn ở hai đơn thanh toán khác nhau? Mặt hàng nào có nhiều khách mua lại nhất?', report_06, 'KHACHHANG,DONDATVE,CHITIETDOAN,MATHANGDOAN', 'Horizontal Bar'),
    Report('4.7', 'Trung bình mỗi đơn có mua đồ ăn chứa bao nhiêu phần combo qua từng kênh đặt vé? Đơn không có combo nhưng có đồ ăn tính 0.', report_07, 'DONDATVE,CHITIETDOAN,MATHANGDOAN', 'Bar'),
    Report('4.8', 'Thời gian xử lý lần thanh toán thành công bình quân của đơn có combo so với đơn chỉ mua mặt hàng lẻ theo phương thức thanh toán là bao lâu?', report_08, 'DONDATVE,CHITIETDOAN,MATHANGDOAN,LANTHANHTOAN', 'Grouped Bar'),
    Report('4.9', 'Số phần bắp nước nằm trong đơn kết thúc do hủy hoặc hết hạn trước thanh toán là bao nhiêu, theo mặt hàng và lý do kết thúc đơn? Đây là nhu cầu chưa chuyển đổi, không phải thất thoát hàng.', report_09, 'DONDATVE,CHITIETDOAN,MATHANGDOAN,LICHSUTRANGTHAIDON', 'Stacked Bar'),
    Report('4.10', 'Trong các đơn tại quầy có đồ ăn đã giao đủ và có lượt vào rạp thành công, tỷ lệ đơn giao đủ tất cả món trước lần soát thành công đầu tiên là bao nhiêu theo nhân viên lập đơn? Không quy kết nhân viên là người giao hàng.', report_10, 'NHANVIEN,DONDATVE,CHITIETDOAN,VEXEMPHIM,LUOTSOATVE', 'Bar'),
]
