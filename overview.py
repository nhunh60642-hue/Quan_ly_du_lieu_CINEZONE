
"""SV1 - Dashboard tổng quan: 3 KPI và 4 báo cáo."""

import pandas as pd
from ..contracts import Report


# Tổng hợp vé và đồ ăn riêng theo đơn
# để tránh nhân bản doanh thu khi JOIN.
BASE_SQL = """
FROM DONDATVE d
JOIN SUATCHIEU s ON d.MaSuat = s.MaSuat
JOIN PHONGCHIEU p ON s.MaPhong = p.MaPhong

LEFT JOIN (
    SELECT
        MaDon,
        COUNT(MaVe) AS SoVe,
        SUM(DonGiaChot) AS DoanhThuVe
    FROM VEXEMPHIM
    WHERE TrangThai IN ('Chưa sử dụng', 'Đã sử dụng')
    GROUP BY MaDon
) v ON d.MaDon = v.MaDon

LEFT JOIN (
    SELECT
        MaDon,
        SUM(SoLuong * DonGiaChot) AS DoanhThuDoAn
    FROM CHITIETDOAN
    GROUP BY MaDon
) a ON d.MaDon = a.MaDon

WHERE d.TrangThai IN ('Đã thanh toán', 'Hoàn tất')
"""


# Dùng bộ lọc chung của nhóm
def query_revenue(db, filters, select_sql, group_sql=""):
    where, params = filters.screening_where("s", "d")

    sql = f"""
    SELECT {select_sql}
    {BASE_SQL}
    AND {where}
    {group_sql}
    """

    return db.query(sql, params)


# ==================================================
# KPI: Tổng doanh thu, doanh thu vé, doanh thu đồ ăn
# ==================================================

def get_kpis(db, filters):
    frame = query_revenue(
        db,
        filters,
        """
        COALESCE(SUM(v.DoanhThuVe), 0) AS ticket,
        COALESCE(SUM(a.DoanhThuDoAn), 0) AS food
        """
    )

    ticket = int(frame.iloc[0]["ticket"])
    food = int(frame.iloc[0]["food"])

    return {
        "total": ticket + food,
        "ticket": ticket,
        "food": food
    }


# ==================================================
# OV.1 - Kết quả kinh doanh theo tháng
# ==================================================

def monthly(db, filters):
    frame = query_revenue(
        db,
        filters,
        """
        MONTH(s.ThoiGianBatDau) AS Thang,
        SUM(COALESCE(v.DoanhThuVe, 0)) AS DoanhThuVe,
        SUM(COALESCE(a.DoanhThuDoAn, 0)) AS DoanhThuDoAn,
        SUM(
            COALESCE(v.DoanhThuVe, 0)
            + COALESCE(a.DoanhThuDoAn, 0)
        ) AS TongDoanhThu
        """,
        """
        GROUP BY MONTH(s.ThoiGianBatDau)
        ORDER BY Thang
        """
    )

    # Bổ sung các tháng không phát sinh doanh thu
    frame = (
        frame.set_index("Thang")
        .reindex(range(1, 13), fill_value=0)
        .reset_index()
    )

    frame["Thang"] = frame["Thang"].map(
        lambda m: f"T{m:02d}/{filters.year}"
    )

    return frame.rename(columns={
        "Thang": "Tháng",
        "DoanhThuVe": "Doanh thu vé (VND)",
        "DoanhThuDoAn": "Doanh thu bắp nước (VND)",
        "TongDoanhThu": "Tổng doanh thu (VND)"
    })


# ==================================================
# OV.2 - Doanh thu và số vé theo phòng
# ==================================================

def by_room(db, filters):
    frame = query_revenue(
        db,
        filters,
        """
        p.TenPhong AS Phong,
        SUM(COALESCE(v.DoanhThuVe, 0)) AS DoanhThuVe,
        SUM(COALESCE(a.DoanhThuDoAn, 0)) AS DoanhThuDoAn,
        SUM(
            COALESCE(v.DoanhThuVe, 0)
            + COALESCE(a.DoanhThuDoAn, 0)
        ) AS TongDoanhThu,
        SUM(COALESCE(v.SoVe, 0)) AS SoVe
        """,
        """
        GROUP BY p.MaPhong, p.TenPhong
        ORDER BY TongDoanhThu DESC
        """
    )

    return frame.rename(columns={
        "Phong": "Phòng chiếu",
        "DoanhThuVe": "Doanh thu vé (VND)",
        "DoanhThuDoAn": "Doanh thu bắp nước (VND)",
        "TongDoanhThu": "Tổng doanh thu (VND)",
        "SoVe": "Số vé đã bán"
    })


# ==================================================
# OV.3 - Cơ cấu doanh thu theo kênh đặt vé
# ==================================================

def by_channel(db, filters):
    frame = query_revenue(
        db,
        filters,
        """
        d.KenhDatVe AS Kenh,
        SUM(
            COALESCE(v.DoanhThuVe, 0)
            + COALESCE(a.DoanhThuDoAn, 0)
        ) AS TongDoanhThu
        """,
        """
        GROUP BY d.KenhDatVe
        ORDER BY TongDoanhThu DESC
        """
    )

    frame["TongDoanhThu"] = pd.to_numeric(
        frame["TongDoanhThu"]
    )

    total = frame["TongDoanhThu"].sum()

    if total > 0:
        frame["TyTrong"] = (
            frame["TongDoanhThu"] / total * 100
        ).round(2)
    else:
        frame["TyTrong"] = None

    return frame.rename(columns={
        "Kenh": "Kênh đặt vé",
        "TongDoanhThu": "Tổng doanh thu (VND)",
        "TyTrong": "Tỷ trọng (%)"
    })


# ==================================================
# OV.4 - Doanh thu tháng theo kênh
# ==================================================

def monthly_channel(db, filters):
    frame = query_revenue(
        db,
        filters,
        """
        MONTH(s.ThoiGianBatDau) AS Thang,
        d.KenhDatVe AS Kenh,
        SUM(
            COALESCE(v.DoanhThuVe, 0)
            + COALESCE(a.DoanhThuDoAn, 0)
        ) AS TongDoanhThu
        """,
        """
        GROUP BY MONTH(s.ThoiGianBatDau), d.KenhDatVe
        ORDER BY Thang, Kenh
        """
    )

    # Pivot: mỗi kênh đặt vé là một cột riêng
    frame = frame.pivot(
        index="Thang",
        columns="Kenh",
        values="TongDoanhThu"
    )

    channels = (
        [filters.channel]
        if filters.channel
        else ["Trực tuyến", "Tại quầy"]
    )

    frame = frame.reindex(
        index=range(1, 13),
        columns=channels
    ).fillna(0)

    frame.columns.name = None
    frame = frame.reset_index()

    frame["Thang"] = frame["Thang"].map(
        lambda m: f"T{m:02d}/{filters.year}"
    )

    return frame.rename(columns={"Thang": "Tháng"})


# ==================================================
# Danh sách báo cáo tổng quan
# ==================================================

REPORTS = [
    Report(
        "OV.1",
        "Kết quả kinh doanh theo tháng",
        monthly,
        "SUATCHIEU, DONDATVE, VEXEMPHIM, CHITIETDOAN",
        "Line / Grouped Bar"
    ),
    Report(
        "OV.2",
        "Doanh thu và số vé theo phòng",
        by_room,
        "PHONGCHIEU, SUATCHIEU, DONDATVE, VEXEMPHIM, CHITIETDOAN",
        "Bảng số liệu"
    ),
    Report(
        "OV.3",
        "Cơ cấu doanh thu theo kênh đặt vé",
        by_channel,
        "DONDATVE, SUATCHIEU, VEXEMPHIM, CHITIETDOAN",
        "Pie"
    ),
    Report(
        "OV.4",
        "Doanh thu tháng theo kênh",
        monthly_channel,
        "DONDATVE, SUATCHIEU, VEXEMPHIM, CHITIETDOAN",
        "Stacked Bar"
    ),
]
