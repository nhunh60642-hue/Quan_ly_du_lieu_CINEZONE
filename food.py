"""SV4 — CRUD MATHANGDOAN, CHITIETDOAN (CINEZONE MIS).

Tab 2 dùng metadata và HANDLERS có sẵn để đọc/tìm kiếm và gọi hàm ghi.
Không thay đổi khóa chính, không sửa trực tiếp dữ liệu đã thanh toán/lịch sử.
Mọi thao tác ghi dùng Database.transaction() của nhóm và tham số %s.
"""
from decimal import Decimal, InvalidOperation


LOAI_MAT_HANG = ("Bắp", "Nước", "Combo", "Khác")
TRANG_THAI_MAT_HANG = ("Đang bán", "Ngừng bán")
TRANG_THAI_DON_CHO_PHEP = ("Nháp", "Đang giữ ghế", "Chờ thanh toán")
MAX_TIEN = 999_999_999_999  # DECIMAL(12,0)
MAX_SO_LUONG = 32767       # SMALLINT có dấu


def _text(values, field, max_len):
    value = values.get(field)
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"{field}: không được để trống.")
    value = value.strip()
    if len(value) > max_len:
        raise ValueError(f"{field}: tối đa {max_len} ký tự.")
    return value


def _integer(value, label, maximum):
    """Nhận số nguyên dương, không làm tròn hoặc cắt phần thập phân."""
    try:
        number = Decimal(str(value))
    except (InvalidOperation, TypeError, ValueError):
        raise ValueError(f"{label}: phải là số nguyên dương.") from None
    if (not number.is_finite() or number != number.to_integral_value()
            or not 1 <= number <= maximum):
        raise ValueError(f"{label}: phải là số nguyên từ 1 đến {maximum:,}.")
    return int(number)


def _original_keys(original, values=None):
    """CHITIETDOAN có khóa ghép; lấy khóa từ dòng gốc khi sửa/xóa."""
    if original is None:
        raise ValueError("Hãy chọn một dòng chi tiết đồ ăn trước.")
    keys = (_text(original, "MaDon", 15),
            _text(original, "MaMatHang", 10))
    if values is not None:
        supplied = (_text(values, "MaDon", 15),
                    _text(values, "MaMatHang", 10))
        if supplied != keys:
            raise ValueError("Không được thay đổi MaDon hoặc MaMatHang.")
    return keys


def _original_product_key(original, values=None):
    if original is None:
        raise ValueError("Hãy chọn một mặt hàng trước.")
    ma = _text(original, "MaMatHang", 10)
    if values is not None and _text(values, "MaMatHang", 10) != ma:
        raise ValueError("Không được thay đổi MaMatHang.")
    return ma


def _product_fields(values):
    ten = _text(values, "TenMatHang", 100)
    loai = _text(values, "LoaiMatHang", 20)
    gia = _integer(values.get("DonGia"), "Đơn giá (VND)", MAX_TIEN)
    trang_thai = _text(values, "TrangThai", 20)
    if loai not in LOAI_MAT_HANG:
        raise ValueError("Loại mặt hàng phải là Bắp, Nước, Combo hoặc Khác.")
    if trang_thai not in TRANG_THAI_MAT_HANG:
        raise ValueError("Trạng thái phải là Đang bán hoặc Ngừng bán.")
    return ten, loai, gia, trang_thai


def _lock_product(cursor, ma):
    cursor.execute(
        """SELECT TenMatHang, LoaiMatHang, DonGia, TrangThai
           FROM MATHANGDOAN WHERE MaMatHang = %s FOR UPDATE""",
        (ma,),
    )
    return cursor.fetchone()


def _product_referenced(cursor, ma):
    cursor.execute(
        """SELECT MaDon FROM CHITIETDOAN
           WHERE MaMatHang = %s LIMIT 1 FOR UPDATE""",
        (ma,),
    )
    return cursor.fetchone() is not None


# ===== MATHANGDOAN — danh mục mặt hàng =====

def insert_mathangdoan(db, values, original):
    ma = _text(values, "MaMatHang", 10)
    fields = _product_fields(values)
    with db.transaction() as cursor:
        if _lock_product(cursor, ma) is not None:
            raise ValueError("Mã mặt hàng đã tồn tại.")
        cursor.execute(
            """INSERT INTO MATHANGDOAN
               (MaMatHang, TenMatHang, LoaiMatHang, DonGia, TrangThai)
               VALUES (%s, %s, %s, %s, %s)""",
            (ma, *fields),
        )


def update_mathangdoan(db, values, original):
    ma = _original_product_key(original, values)
    ten, loai, gia, trang_thai = _product_fields(values)
    with db.transaction() as cursor:
        old = _lock_product(cursor, ma)
        if old is None:
            raise ValueError("Mặt hàng không còn tồn tại. Hãy tải lại bảng.")
        # Giữ nhãn và nhóm của mặt hàng từng phát sinh giao dịch để
        # báo cáo lịch sử không bị phân loại lại. Giá mới chỉ áp dụng
        # cho lần thêm món sau; không cập nhật DonGiaChot của đơn cũ.
        if ((ten, loai) != (old[0], old[1])
                and _product_referenced(cursor, ma)):
            raise ValueError(
                "Mặt hàng đã phát sinh chi tiết đơn: không đổi tên/loại. "
                "Có thể đổi giá, trạng thái hoặc tạo mã mặt hàng mới."
            )
        cursor.execute(
            """UPDATE MATHANGDOAN
               SET TenMatHang = %s, LoaiMatHang = %s, DonGia = %s,
                   TrangThai = %s
               WHERE MaMatHang = %s""",
            (ten, loai, gia, trang_thai, ma),
        )


def delete_mathangdoan(db, values, original):
    ma = _original_product_key(original)
    with db.transaction() as cursor:
        if _lock_product(cursor, ma) is None:
            raise ValueError("Mặt hàng không còn tồn tại. Hãy tải lại bảng.")
        if _product_referenced(cursor, ma):
            raise ValueError(
                "Mặt hàng đã được tham chiếu trong CHITIETDOAN. "
                "Không thể xóa; hãy chuyển trạng thái thành Ngừng bán."
            )
        cursor.execute("DELETE FROM MATHANGDOAN WHERE MaMatHang = %s", (ma,))


# ===== CHITIETDOAN — đồ ăn trong đơn chưa thanh toán =====

def _detail_fields(values):
    so_luong = _integer(values.get("SoLuong"), "Số lượng", MAX_SO_LUONG)
    gia = _integer(values.get("DonGiaChot"), "Đơn giá chốt (VND)", MAX_TIEN)
    # CRUD giỏ hàng không phải chức năng xác nhận giao hàng.
    if values.get("ThoiDiemGiao") not in (None, ""):
        raise ValueError("Đơn chưa thanh toán: phải để trống ThoiDiemGiao.")
    return so_luong, gia


def _lock_order(cursor, ma_don):
    """Khóa đơn trước khi đọc/ghi giỏ hàng; kiểm tra trạng thái liên bảng.

    Trả về tiền vé đang giữ. Không tạo vé hay sự kiện lịch sử mới vì
    thêm/sửa/xóa đồ ăn không làm thay đổi trạng thái đơn.
    """
    cursor.execute(
        """SELECT d.TrangThai, d.HanGiuGhe, d.ThoiDiemDat,
                  s.TrangThai, s.ThoiGianBatDau, CURRENT_TIMESTAMP
           FROM DONDATVE d
           JOIN SUATCHIEU s ON s.MaSuat = d.MaSuat
           WHERE d.MaDon = %s FOR UPDATE""",
        (ma_don,),
    )
    row = cursor.fetchone()
    if row is None:
        raise ValueError("Mã đơn không tồn tại.")
    status, han, dat, status_suat, bat_dau, now = row
    if status not in TRANG_THAI_DON_CHO_PHEP:
        raise ValueError(
            "Chỉ sửa đồ ăn của đơn nháp hoặc đơn chưa thanh toán hợp lệ. "
            "Không sửa đơn đã thanh toán, hoàn tất, hủy hay hết hạn."
        )
    if status in ("Đang giữ ghế", "Chờ thanh toán"):
        if han is None or han <= now:
            raise ValueError("Đơn đã quá hạn giữ ghế.")
    if status == "Nháp" and han is not None:
        raise ValueError("Đơn nháp có hạn giữ ghế không hợp lệ.")
    if dat > now or status_suat != "Đã lập lịch" or bat_dau <= now:
        raise ValueError("Đơn hoặc suất chiếu không còn hợp lệ để sửa giỏ hàng.")

    # Không thay đổi số tiền trong lúc đang xử lý thanh toán hoặc khi
    # đã phát sinh bất kỳ khoản thanh toán thành công nào.
    cursor.execute(
        """SELECT KetQua FROM LANTHANHTOAN
           WHERE MaDon = %s AND KetQua IN ('Thành công', 'Đang xử lý')
           LIMIT 1 FOR UPDATE""",
        (ma_don,),
    )
    if cursor.fetchone() is not None:
        raise ValueError("Đơn đã có thanh toán thành công hoặc đang xử lý.")

    # Quy tắc giống 03_check.sql: sự kiện có MaSuKien lớn nhất là
    # trạng thái cuối. Không tự thêm sự kiện trùng trạng thái.
    cursor.execute(
        """SELECT TrangThaiSau FROM LICHSUTRANGTHAIDON
           WHERE MaDon = %s ORDER BY MaSuKien DESC LIMIT 1 FOR UPDATE""",
        (ma_don,),
    )
    history = cursor.fetchone()
    if history is None or history[0] != status:
        raise ValueError("Lịch sử trạng thái đơn không khớp. Hãy kiểm tra đơn.")

    cursor.execute(
        """SELECT TrangThai, DonGiaChot FROM VEXEMPHIM
           WHERE MaDon = %s FOR UPDATE""",
        (ma_don,),
    )
    tickets = cursor.fetchall()
    if any(t[0] != "Đang giữ" for t in tickets):
        raise ValueError("Trạng thái vé không phù hợp với đơn chưa thanh toán.")
    if status != "Nháp" and not tickets:
        raise ValueError("Đơn đang giữ ghế/chờ thanh toán chưa có vé đang giữ.")

    cursor.execute(
        """SELECT MaMatHang FROM CHITIETDOAN
           WHERE MaDon = %s AND ThoiDiemGiao IS NOT NULL
           LIMIT 1 FOR UPDATE""",
        (ma_don,),
    )
    if cursor.fetchone() is not None:
        raise ValueError("Đơn có món đã giao; không được sửa giỏ hàng.")
    return sum(int(t[1]) for t in tickets)


def _lock_detail(cursor, keys):
    cursor.execute(
        """SELECT SoLuong, DonGiaChot, ThoiDiemGiao FROM CHITIETDOAN
           WHERE MaDon = %s AND MaMatHang = %s FOR UPDATE""",
        keys,
    )
    return cursor.fetchone()


def _sync_total(cursor, ma_don, tien_ve):
    """Tính lại tổng tiền trên cùng kết nối, tránh nhân dòng vé × đồ ăn."""
    cursor.execute(
        """SELECT SoLuong, DonGiaChot FROM CHITIETDOAN
           WHERE MaDon = %s FOR UPDATE""",
        (ma_don,),
    )
    tien_do_an = sum(int(sl) * int(gia) for sl, gia in cursor.fetchall())
    tong = tien_ve + tien_do_an
    if not 0 <= tong <= MAX_TIEN:
        raise ValueError("Tổng tiền đơn vượt giới hạn DECIMAL(12,0).")
    cursor.execute(
        "UPDATE DONDATVE SET TongTien = %s WHERE MaDon = %s",
        (tong, ma_don),
    )


def insert_chitietdoan(db, values, original):
    keys = (_text(values, "MaDon", 15),
            _text(values, "MaMatHang", 10))
    so_luong, gia = _detail_fields(values)
    with db.transaction() as cursor:
        tien_ve = _lock_order(cursor, keys[0])
        product = _lock_product(cursor, keys[1])
        if product is None:
            raise ValueError("Mã mặt hàng không tồn tại.")
        if product[3] != "Đang bán":
            raise ValueError("Mặt hàng đã ngừng bán, không thể thêm vào đơn.")
        if _lock_detail(cursor, keys) is not None:
            raise ValueError("Mặt hàng đã có trong đơn. Hãy cập nhật số lượng.")
        if gia != product[2]:
            raise ValueError(
                f"Đơn giá chốt khi thêm phải bằng giá bán hiện tại: {product[2]} VND."
            )
        cursor.execute(
            """INSERT INTO CHITIETDOAN
               (MaDon, MaMatHang, SoLuong, DonGiaChot, ThoiDiemGiao)
               VALUES (%s, %s, %s, %s, NULL)""",
            (*keys, so_luong, gia),
        )
        _sync_total(cursor, keys[0], tien_ve)


def update_chitietdoan(db, values, original):
    keys = _original_keys(original, values)
    so_luong, gia = _detail_fields(values)
    with db.transaction() as cursor:
        tien_ve = _lock_order(cursor, keys[0])
        product = _lock_product(cursor, keys[1])
        if product is None:
            raise ValueError("Mã mặt hàng không tồn tại.")
        old = _lock_detail(cursor, keys)
        if old is None:
            raise ValueError("Chi tiết không còn tồn tại. Hãy tải lại bảng.")
        if old[2] is not None:
            raise ValueError("Không được sửa món đã giao.")
        if gia != old[1]:
            raise ValueError("Không được thay đổi đơn giá đã chốt của dòng.")
        if product[3] != "Đang bán" and so_luong > old[0]:
            raise ValueError("Mặt hàng ngừng bán: chỉ được giảm số lượng hoặc xóa.")
        cursor.execute(
            """UPDATE CHITIETDOAN SET SoLuong = %s
               WHERE MaDon = %s AND MaMatHang = %s""",
            (so_luong, *keys),
        )
        _sync_total(cursor, keys[0], tien_ve)


def delete_chitietdoan(db, values, original):
    keys = _original_keys(original)
    with db.transaction() as cursor:
        tien_ve = _lock_order(cursor, keys[0])
        old = _lock_detail(cursor, keys)
        if old is None:
            raise ValueError("Chi tiết không còn tồn tại. Hãy tải lại bảng.")
        if old[2] is not None:
            raise ValueError("Không được xóa món đã giao.")
        cursor.execute(
            "DELETE FROM CHITIETDOAN WHERE MaDon = %s AND MaMatHang = %s",
            keys,
        )
        _sync_total(cursor, keys[0], tien_ve)


# Đăng ký đúng giao diện chung, không sửa app/crud/__init__.py.
HANDLERS = {
    'MATHANGDOAN': {"insert": insert_mathangdoan, "update": update_mathangdoan,
                  "delete": delete_mathangdoan},
    'CHITIETDOAN': {"insert": insert_chitietdoan, "update": update_chitietdoan,
                  "delete": delete_chitietdoan},
}
