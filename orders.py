"""SV1 — module nghiệp vụ CRUD: DONDATVE, LANTHANHTOAN, LICHSUTRANGTHAIDON.
Không sửa dữ liệu đã thanh toán/lịch sử bằng UPDATE/DELETE trực tiếp.
Cần kiểm tra ràng buộc, dùng db.transaction() và tham số %s.
"""
from ..contracts import NotImplementedYet

def insert_dondatve(db, values, original):
    # TODO SV1: INSERT DONDATVE; values = dict dữ liệu form, original = bản ghi chọn (None khi thêm).
    # Khi sửa/xóa: khóa chính lấy từ original, không thay đổi khóa chính.
    # Kiểm tra FK, trạng thái, dữ liệu đã tham chiếu; dùng transaction.
    # CHỈ đơn nháp/chưa thanh toán hợp lệ; đồng bộ tổng tiền, vé và lịch sử trong cùng transaction.
    raise NotImplementedYet("DONDATVE: chưa triển khai INSERT.")

def update_dondatve(db, values, original):
    # TODO SV1: UPDATE DONDATVE; values = dict dữ liệu form, original = bản ghi chọn (None khi thêm).
    # Khi sửa/xóa: khóa chính lấy từ original, không thay đổi khóa chính.
    # Kiểm tra FK, trạng thái, dữ liệu đã tham chiếu; dùng transaction.
    # CHỈ đơn nháp/chưa thanh toán hợp lệ; đồng bộ tổng tiền, vé và lịch sử trong cùng transaction.
    raise NotImplementedYet("DONDATVE: chưa triển khai UPDATE.")

def delete_dondatve(db, values, original):
    # TODO SV1: DELETE DONDATVE; values = dict dữ liệu form, original = bản ghi chọn (None khi thêm).
    # Khi sửa/xóa: khóa chính lấy từ original, không thay đổi khóa chính.
    # Kiểm tra FK, trạng thái, dữ liệu đã tham chiếu; dùng transaction.
    # CHỈ đơn nháp/chưa thanh toán hợp lệ; đồng bộ tổng tiền, vé và lịch sử trong cùng transaction.
    raise NotImplementedYet("DONDATVE: chưa triển khai DELETE.")

HANDLERS = {
    'DONDATVE': {"insert": insert_dondatve, "update": update_dondatve, "delete": delete_dondatve},
}
