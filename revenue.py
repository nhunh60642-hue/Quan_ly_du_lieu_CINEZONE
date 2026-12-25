
"""SV1 - Hiệu quả kinh doanh và tài chính."""

from pathlib import Path
import re

from ..contracts import Report


# Đường dẫn đến file SQL của SV1
SQL_FILE = (
    Path(__file__).resolve().parents[2]
    / "queries"
    / "sv1_queries.sql"
)


# Đọc câu truy vấn theo số thứ tự
def get_sql(number):
    content = SQL_FILE.read_text(encoding="utf-8-sig")

    # Tách các câu hỏi từ 1.1 đến 1.10
    parts = re.split(
        r"(?m)^-- Câu 1\.(\d+):",
        content
    )

    for i in range(1, len(parts), 2):
        if int(parts[i]) == number:
            lines = parts[i + 1].splitlines()

            # Bỏ tiêu đề và các dòng chú thích
            sql = "\n".join(
                line for line in lines[1:]
                if not line.strip().startswith("--")
            ).strip()

            return sql.rstrip(";")

    raise ValueError(f"Không tìm thấy câu 1.{number}")


# Thực thi SQL và trả về DataFrame
def run_report(db, number):
    sql = get_sql(number)
    return db.query(sql, ())



# Câu 1.1: Doanh thu theo tháng
def report_01(db, filters):
    df = run_report(db, 1)

    df = df.sort_values(["Nam", "Thang"])

    df["Tháng/Năm"] = (
        "T" + df["Thang"].astype(str).str.zfill(2)
        + "/" + df["Nam"].astype(str)
    )

    df = df.rename(columns={
        "DoanhThuVe": "Doanh thu vé (VND)",
        "DoanhThuDoAn": "Doanh thu bắp nước (VND)",
        "TongDoanhThu": "Tổng doanh thu (VND)"
    })

    return df[[
        "Tháng/Năm",
        "Doanh thu vé (VND)",
        "Doanh thu bắp nước (VND)",
        "Tổng doanh thu (VND)"
    ]]



# Câu 1.2: Doanh thu theo thể loại phim
def report_02(db, filters):
    df = run_report(db, 2)

    df = df.sort_values(
        ["Nam", "DoanhThuVe"],
        ascending=[True, False]
    )

    df["Thể loại - Năm"] = (
        df["TenTheLoai"].astype(str)
        + " - " + df["Nam"].astype(str)
    )

    df = df.rename(columns={
        "DoanhThuVe": "Doanh thu vé (VND)"
    })

    return df[[
        "Thể loại - Năm",
        "Doanh thu vé (VND)"
    ]]




# Câu 1.3: Tỷ trọng doanh thu theo phòng
def report_03(db, filters):
    df = run_report(db, 3)

    df = df.sort_values(
        "DoanhThuVe",
        ascending=False
    )

    df = df.rename(columns={
        "TenPhong": "Phòng chiếu",
        "DoanhThuVe": "Doanh thu vé (VND)",
        "TyTrongDoanhThu": "Tỷ trọng (%)"
    })

    return df[[
        "Phòng chiếu",
        "Doanh thu vé (VND)",
        "Tỷ trọng (%)"
    ]]




# Câu 1.4: Chênh lệch giá vé
def report_04(db, filters):
    df = run_report(db, 4)

    df["Loại ghế - Năm"] = (
        df["TenLoaiGhe"].astype(str)
        + " - "
        + df["Nam"].astype(str)
    )

    df = df.rename(columns={
        "GiaChotBinhQuan": "Giá vé chốt (VND)",
        "GiaNiemYetBinhQuan": "Giá niêm yết (VND)"
    })

    return df[[
        "Loại ghế - Năm",
        "Giá vé chốt (VND)",
        "Giá niêm yết (VND)"
    ]]




# Câu 1.5: Cơ cấu doanh thu bắp nước
def report_05(db, filters):
    df = run_report(db, 5)

    df = df.sort_values(
        "DoanhThuDoAn",
        ascending=False
    )

    df = df.rename(columns={
        "LoaiMatHang": "Nhóm mặt hàng",
        "DoanhThuDoAn": "Doanh thu bắp nước (VND)",
        "TongSoLuong": "Số lượng bán",
        "TyTrongDoanhThu": "Tỷ trọng (%)"
    })

    return df[[
        "Nhóm mặt hàng",
        "Doanh thu bắp nước (VND)",
        "Số lượng bán",
        "Tỷ trọng (%)"
    ]]




# Câu 1.6: Top 10 khách hàng
def report_06(db, filters):
    df = run_report(db, 6)

    df = df.sort_values(
        "TongGiaTriDon",
        ascending=False
    )

    df = df.rename(columns={
        "HoTen": "Khách hàng",
        "TongGiaTriDon": "Tổng giá trị đơn (VND)",
        "MaKhachHang": "Mã khách hàng",
        "SoDonDaThanhToan": "Số đơn đã thanh toán",
        "TyTrongCaNhan": "Tỷ trọng cá nhân (%)",
        "TongDoanhThuTop10": "Doanh thu Top 10 (VND)",
        "TongDoanhThuRap": "Tổng doanh thu rạp (VND)",
        "TyTrongTop10": "Tỷ trọng Top 10 (%)"
    })

    return df[[
        "Khách hàng",
        "Tổng giá trị đơn (VND)",
        "Mã khách hàng",
        "Số đơn đã thanh toán",
        "Tỷ trọng cá nhân (%)",
        "Doanh thu Top 10 (VND)",
        "Tổng doanh thu rạp (VND)",
        "Tỷ trọng Top 10 (%)"
    ]]




# Câu 1.7: Thanh toán theo phương thức và quý
def report_07(db, filters):
    df = run_report(db, 7)

    df["Quý"] = "Quý " + df["Quy"].astype(str)

    result = df.pivot_table(
        index="Quý",
        columns="PhuongThuc",
        values="TongSoTienThu",
        aggfunc="sum",
        fill_value=0
    ).reset_index()

    result.columns.name = None

    return result




# Câu 1.8: Giá trị đơn hàng chưa thu
def report_08(db, filters):
    df = run_report(db, 8)

    result = df[
        ["LyDoKetThuc", "GiaTriDonChuaThu"]
    ].copy()

    result.columns = [
        "Lý do kết thúc đơn",
        "Giá trị đơn chưa thu (VND)"
    ]

    return result



# Câu 1.9: Giá trị vé chưa soát thành công
def report_09(db, filters):
    df = run_report(db, 9)

    df = df.sort_values(["Nam", "Thang"])

    df["Tháng/Năm"] = (
        "T" + df["Thang"].astype(str).str.zfill(2)
        + "/" + df["Nam"].astype(str)
    )

    result = df[
        ["Tháng/Năm", "GiaTriVeChuaSoat"]
    ].copy()

    result.columns = [
        "Tháng/Năm",
        "Giá trị vé chưa soát thành công (VND)"
    ]

    return result




# Câu 1.10: Doanh thu nhân viên tại quầy
def report_10(db, filters):
    df = run_report(db, 10)

    df = df.sort_values("TongDoanhThu", ascending=False)

    result = df[
        ["HoTen", "TongDoanhThu"]
    ].copy()

    result.columns = [
        "Nhân viên bán vé",
        "Tổng doanh thu (VND)"
    ]

    return result



REPORTS = [
    Report('1.1', 'Doanh thu vé, doanh thu bắp nước và tổng doanh thu theo từng tháng của năm 2025 và 2026 biến động thế nào? So sánh cùng tháng giữa hai năm.', report_01, 'SUATCHIEU,DONDATVE,VEXEMPHIM,CHITIETDOAN', 'Line hoặc Grouped Bar'),
    Report('1.2', 'Thể loại phim nào đóng góp doanh thu vé nhiều nhất trong từng năm? Nếu phim thuộc nhiều thể loại, trình bày doanh thu theo nhãn thể loại và cảnh báo số liệu không cộng gộp.', report_02, 'PHIM,PHIM_THELOAI,THELOAI,SUATCHIEU,VEXEMPHIM,DONDATVE', 'Horizontal Bar'),
    Report('1.3', 'Mỗi phòng chiếu đóng góp bao nhiêu phần trăm doanh thu vé của rạp trong năm 2026?', report_03, 'PHONGCHIEU,SUATCHIEU,VEXEMPHIM,DONDATVE', 'Pie'),
    Report('1.4', 'Giá vé chốt bình quân và mức giá niêm yết bình quân của vé đã bán theo loại ghế trong từng năm chênh lệch ra sao? Chênh lệch này không mặc định là khuyến mãi.', report_04, 'GHE,LOAIGHE,BANGGIAVE,VEXEMPHIM,DONDATVE,SUATCHIEU', 'Grouped Bar'),
    Report('1.5', 'Nhóm mặt hàng đồ ăn nào tạo tỷ trọng doanh thu bắp nước lớn nhất trong năm 2026?', report_05, 'MATHANGDOAN,CHITIETDOAN,DONDATVE,SUATCHIEU', 'Pie'),
    Report('1.6', 'Top 10 khách hàng có tổng giá trị đơn đã thanh toán cao nhất năm 2026 chiếm bao nhiêu trong tổng doanh thu?', report_06, 'KHACHHANG,DONDATVE,SUATCHIEU', 'Horizontal Bar'),
    Report('1.7', 'Số tiền thu thành công theo từng phương thức thanh toán và quý trong năm 2026 là bao nhiêu? Sử dụng thời điểm kết thúc thanh toán.', report_07, 'LANTHANHTOAN,DONDATVE', 'Stacked Bar'),
    Report('1.8', 'Giá trị đơn chưa thu do hết hạn hoặc hủy trước thanh toán theo lý do kết thúc đơn là bao nhiêu? Không coi đây là doanh thu thực tế.', report_08, 'DONDATVE,LICHSUTRANGTHAIDON,SUATCHIEU', 'Bar'),
    Report('1.9', 'Giá trị vé đã thanh toán nhưng không có lượt soát thành công ở các suất đã kết thúc là bao nhiêu theo tháng?', report_09, 'VEXEMPHIM,LUOTSOATVE,DONDATVE,SUATCHIEU', 'Line'),
    Report('1.10', 'Nhân viên bán vé tại quầy nào phụ trách nhiều doanh thu đơn đã thanh toán nhất năm 2026 (không tính đơn online)?', report_10, 'NHANVIEN,DONDATVE,SUATCHIEU', 'Horizontal Bar'),
]
