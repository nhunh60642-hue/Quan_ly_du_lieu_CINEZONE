"""Các hàm ghi dùng chung transaction của session(). Lỗi bất kỳ sẽ rollback."""
from uuid import uuid4
from datetime import timedelta
import re
import db
from db import rows


def require(condition, message):
    if not condition:
        raise ValueError(message)


def one(c, sql, params=()):
    data = rows(c, sql, params)
    require(len(data) == 1, 'Không tìm thấy đúng một bản ghi hợp lệ. Kiểm tra mã, thời gian và bảng giá.')
    return data[0]


def catalog(c, data):
    require(db.WRITABLE, 'Kết nối hiện tại chỉ đọc.')
    action, code = data['action'], data['code'].strip().upper()
    require(re.fullmatch(r'[A-Z0-9_-]{1,10}', code), 'Mã phải có 1–10 ký tự A–Z, số, _ hoặc -.')
    if action != 'create':
        one(c, 'SELECT MaMatHang FROM MATHANGDOAN WHERE MaMatHang=%s FOR UPDATE', (code,))
    if action == 'delete':
        require(not rows(c, 'SELECT 1 FROM CHITIETDOAN WHERE MaMatHang=%s LIMIT 1', (code,)),
                'Mặt hàng đã có giao dịch. Hãy chuyển sang Ngừng bán.')
        c.execute('DELETE FROM MATHANGDOAN WHERE MaMatHang=%s', (code,))
        return 'Đã xóa ' + code
    name = data['name'].strip()
    price = int(data['price'] or 0)
    require(0 < len(name) <= 100 and 0 < price < 10**12, 'Kiểm tra tên và đơn giá.')
    values = (name, data['kind'], price, data['status'], code)
    if action == 'create':
        c.execute('''INSERT INTO MATHANGDOAN (TenMatHang,LoaiMatHang,DonGia,TrangThai,MaMatHang)
                     VALUES (%s,%s,%s,%s,%s)''', values)
    else:
        require(action == 'update', 'Thao tác không hợp lệ.')
        c.execute('''UPDATE MATHANGDOAN SET TenMatHang=%s,LoaiMatHang=%s,DonGia=%s,TrangThai=%s
                     WHERE MaMatHang=%s''', values)
    return 'Đã lưu ' + code


def event(c, code, old, new, now, reason=None):
    step = {'Nháp':'1','Đang giữ ghế':'2','Chờ thanh toán':'3','Đã thanh toán':'4','Đã hủy':'5','Hết hạn':'6'}
    c.execute('''INSERT INTO LICHSUTRANGTHAIDON
                 (MaSuKien,MaDon,TrangThaiTruoc,TrangThaiSau,ThoiDiem,NguonThucHien,LyDo)
                 VALUES (%s,%s,%s,%s,%s,'Hệ thống',%s)''',
              ('H'+code[1:]+step[new], code, old, new, now, reason))


def customer(c, key, moment):
    one(c, """SELECT MaKhachHang FROM KHACHHANG WHERE MaKhachHang=%s
              AND TrangThai='Hoạt động' AND NgayDangKy<=%s FOR UPDATE""", (key, moment))


def order(c, data):
    """Đơn trực tuyến 1 ghế. Chỉ cho thay đổi đơn do ứng dụng tạo."""
    require(db.WRITABLE, 'Kết nối hiện tại chỉ đọc.')
    action = data['action']
    if action == 'create':
        show = one(c, '''SELECT * FROM SUATCHIEU WHERE MaSuat=%s FOR UPDATE''', (data['show'],))
        now = one(c, 'SELECT NOW() AS t')['t']
        require(show['TrangThai']=='Đã lập lịch' and show['ThoiGianBatDau']>now,
                'Chỉ được lập đơn cho suất sắp chiếu.')
        customer(c, data['customer'], now)
        code = 'Z'+uuid4().hex[:12].upper()
        c.execute("""INSERT INTO DONDATVE
                     (MaDon,MaSuat,MaKhachHang,KenhDatVe,ThoiDiemDat,TongTien,TrangThai)
                     VALUES (%s,%s,%s,'Trực tuyến',%s,0,'Nháp')""",
                  (code, show['MaSuat'], data['customer'], now))
        event(c, code, None, 'Nháp', now)
        return code
    code = data['code']
    d = one(c, 'SELECT * FROM DONDATVE WHERE MaDon=%s FOR UPDATE', (code,))
    old = d['TrangThai']
    require(re.fullmatch('Z[A-F0-9]{12}', code) and old in ('Nháp','Đang giữ ghế','Chờ thanh toán'),
            'Chỉ sửa đơn chưa thanh toán do ứng dụng tạo. Giữ nguyên lịch sử đơn khác.')
    s = one(c, 'SELECT * FROM SUATCHIEU WHERE MaSuat=%s FOR UPDATE', (d['MaSuat'],))
    now = one(c, 'SELECT NOW() AS t')['t']
    require(not rows(c, """SELECT 1 FROM LANTHANHTOAN WHERE MaDon=%s
                           AND KetQua IN ('Thành công','Đang xử lý') FOR UPDATE""", (code,)),
            'Đơn đã thu tiền hoặc còn thanh toán đang xử lý.')
    if action == 'cancel':
        expired = d['HanGiuGhe'] and now>=d['HanGiuGhe']
        new = 'Hết hạn' if expired else 'Đã hủy'
        c.execute("UPDATE VEXEMPHIM SET TrangThai=%s WHERE MaDon=%s AND TrangThai='Đang giữ'", (new, code))
        c.execute('UPDATE DONDATVE SET TrangThai=%s,HanGiuGhe=NULL WHERE MaDon=%s', (new,code))
        event(c,code,old,new,now,'Giải phóng ghế')
        return code
    require(s['TrangThai']=='Đã lập lịch' and s['ThoiGianBatDau']>now, 'Suất không còn mở.')
    if action=='update' and old=='Nháp':
        customer(c, data['customer'], d['ThoiDiemDat'])
        c.execute('UPDATE DONDATVE SET MaKhachHang=%s WHERE MaDon=%s',(data['customer'],code))
    elif action=='hold' and old=='Nháp':
        seat = one(c, """SELECT g.MaGhe,b.MaBangGia,b.DonGia FROM GHE g
                  JOIN BANGGIAVE b ON b.MaLoaiGhe=g.MaLoaiGhe
                  WHERE g.MaGhe=%s AND g.MaPhong=%s AND DATE(%s)>=b.NgayBatDau
                  AND (b.NgayKetThuc IS NULL OR DATE(%s)<=b.NgayKetThuc) FOR UPDATE""",
                  (data['seat'],s['MaPhong'],d['ThoiDiemDat'],d['ThoiDiemDat']))
        require(not rows(c, """SELECT 1 FROM VEXEMPHIM WHERE MaSuat=%s AND MaGhe=%s
                              AND TrangThai IN ('Đang giữ','Chưa sử dụng','Đã sử dụng') FOR UPDATE""",
                         (s['MaSuat'],seat['MaGhe'])), 'Ghế đã có người giữ hoặc mua.')
        end = min(now+timedelta(minutes=10),s['ThoiGianBatDau'])
        c.execute("""INSERT INTO VEXEMPHIM (MaVe,MaDon,MaSuat,MaGhe,MaBangGia,DonGiaChot,TrangThai)
                     VALUES (%s,%s,%s,%s,%s,%s,'Đang giữ')""",
                  ('V'+code,code,s['MaSuat'],seat['MaGhe'],seat['MaBangGia'],seat['DonGia']))
        c.execute("""UPDATE DONDATVE SET TongTien=%s,HanGiuGhe=%s,TrangThai='Đang giữ ghế'
                     WHERE MaDon=%s""",(seat['DonGia'],end,code))
        event(c,code,old,'Đang giữ ghế',now)
    elif action=='pay' and old=='Đang giữ ghế':
        require(now<d['HanGiuGhe'],'Đã quá hạn. Bấm Hủy / giải phóng ghế.')
        ticket = one(c, """SELECT * FROM VEXEMPHIM WHERE MaDon=%s AND TrangThai='Đang giữ'
                           FOR UPDATE""", (code,))
        require(ticket['DonGiaChot']==d['TongTien']>0, 'Tổng tiền không khớp.')
        c.execute("UPDATE DONDATVE SET TrangThai='Chờ thanh toán' WHERE MaDon=%s",(code,))
        event(c,code,old,'Chờ thanh toán',now)
        c.execute("""INSERT INTO LANTHANHTOAN
                     (MaLanThanhToan,MaDon,PhuongThuc,SoTien,ThoiDiemBatDau,ThoiDiemKetThuc,KetQua)
                     VALUES (%s,%s,'Chuyển khoản',%s,%s,%s,'Thành công')""",
                  ('T'+code,code,d['TongTien'],now,now))
        c.execute("""UPDATE VEXEMPHIM SET TrangThai='Chưa sử dụng',MaQR=%s WHERE MaVe=%s""",
                  (uuid4().hex,ticket['MaVe']))
        c.execute("UPDATE DONDATVE SET TrangThai='Đã thanh toán',HanGiuGhe=NULL WHERE MaDon=%s",(code,))
        event(c,code,'Chờ thanh toán','Đã thanh toán',now)
    else:
        raise ValueError('Thao tác không phù hợp trạng thái đơn.')
    return code


def client(c, data):
    """Chỉ xóa tài khoản chưa từng có đơn. Không sửa ngày đăng ký cũ."""
    require(db.WRITABLE, 'Kết nối hiện tại chỉ đọc.')
    code = data['code'].strip().upper()
    require(re.fullmatch(r'[A-Z0-9_-]{1,10}', code), 'Mã gồm 1–10 ký tự chữ hoặc số.')
    if data['action'] != 'create':
        one(c,'SELECT MaKhachHang FROM KHACHHANG WHERE MaKhachHang=%s FOR UPDATE',(code,))
    if data['action']=='delete':
        require(not rows(c,'SELECT 1 FROM DONDATVE WHERE MaKhachHang=%s LIMIT 1',(code,)),
                'Khách đã có đơn. Hãy chuyển trạng thái sang Ngừng hoạt động.')
        c.execute('DELETE FROM KHACHHANG WHERE MaKhachHang=%s',(code,))
        return 'Đã xóa '+code
    name,phone,email = (data[k].strip() for k in ('name','phone','email'))
    require(0<len(name)<=100 and re.fullmatch(r'[0-9]{8,15}',phone),
            'Hãy nhập họ tên và số điện thoại gồm 8–15 chữ số.')
    require(not email or (len(email)<=255 and re.fullmatch(r'[^@\s]+@[^@\s]+\.[^@\s]+',email)),
            'Email chưa hợp lệ. Bạn cũng có thể để trống.')
    params=(name,phone,email or None,data['status'],code)
    if data['action']=='create':
        c.execute('''INSERT INTO KHACHHANG (HoTen,DienThoai,Email,TrangThai,MaKhachHang,NgayDangKy)
                     VALUES (%s,%s,%s,%s,%s,NOW())''',params)
    else:
        require(data['action']=='update','Thao tác không hợp lệ.')
        c.execute('''UPDATE KHACHHANG SET HoTen=%s,DienThoai=%s,Email=%s,TrangThai=%s
                     WHERE MaKhachHang=%s''',params)
    return 'Đã lưu '+code
