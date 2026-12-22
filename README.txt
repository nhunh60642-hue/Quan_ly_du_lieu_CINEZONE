CINEZONE — Bộ thực hành MySQL 8.x

1. Mở MySQL Workbench, kết nối MySQL Server.
2. File > Open SQL Script: mở sql/01_schema.sql, chạy toàn bộ bằng biểu tượng tia sét (Execute All or Selection), không bôi đen một phần.
   Tạo database mis_rap_phim_cinezone với 17 bảng, 104 thuộc tính theo từ điển đã chỉnh sửa.
3. Mở và chạy toàn bộ sql/02_seed.sql. Đợi chạy xong và COMMIT. Chỉ chạy MỘT LẦN trên database vừa tạo.
4. Mở và chạy toàn bộ sql/03_check.sql. Kiểm tra các kết quả SoLoi đều bằng 0; có 24 tháng và đủ 17 bảng.
5. Refresh SCHEMAS. Chọn mis_rap_phim_cinezone. Các thành viên dùng cùng bộ dữ liệu.
   Không dùng chạy lại seed để cập nhật dữ liệu cũ. Không tự ý DROP database đang làm.
   Nếu gặp lỗi, gửi mã lỗi, tên script và câu lệnh gặp lỗi cho người hướng dẫn.

Dữ liệu giả lập: 2025–2026, 4 ngày mẫu/tháng, 3 phòng, 90 ghế, 48 phim, 500 khách hàng, 864 suất chiếu, 6108 đơn và 12043 vé. Có mùa cao điểm Tết, hè, cuối năm. Không phải dữ liệu giao dịch thật hoặc dữ liệu đủ mọi ngày.
SQL được thiết kế cho MySQL 8.0.16 trở lên; dữ liệu và kiểm tra logic đã được thử bằng công cụ SQLite tương thích, chưa chạy trực tiếp trong MySQL Server. Cần xác nhận bằng Workbench.
Các quy tắc liên bảng không thể bảo đảm chỉ bằng CHECK: dùng 03_check.sql để đối chiếu, và thực hiện kiểm tra trong ứng dụng trước khi ghi.

Sau khi thực hiện:
- Từng người tự làm 10 câu SQL theo tài liệu câu hỏi, lưu một file riêng.
- Thực hiện đối chiếu thủ công đơn OD000001 và đối chiếu doanh thu 12 tháng bằng GROUP BY.
- Không tính lợi nhuận/giá vốn hoặc chiết khấu vì từ điển không có các thuộc tính này.
- Báo cáo tổng quan: doanh thu vé và bắp nước theo tháng; doanh thu và số vé theo phòng; cơ cấu doanh thu theo kênh đặt; doanh thu tháng theo kênh.
- Dashboard tổng quan: 3 KPI (tổng doanh thu, doanh thu vé, doanh thu bắp nước), lọc năm, phòng, kênh. Năm dashboard chủ đề dùng các truy vấn chọn lọc; kết quả tất cả 50 truy vấn trình bày trong báo cáo/phụ lục.
- CRUD: danh mục và đơn giao dịch; kiểm tra FK, thực hiện cập nhật nhiều bảng trong transaction. Không xóa cứng đơn đã thanh toán. Chỉ xóa những bản ghi được phép và không làm mất lịch sử hay phá vỡ liên kết. Dùng dữ liệu thử riêng khi kiểm thử CRUD.
- 03_check.sql là bộ kiểm định dữ liệu, không phải bộ đáp án 50 câu hỏi quản trị.
