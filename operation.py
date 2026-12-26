"""Tab 1 — Báo cáo SV5, bộ lọc, KPI, biểu đồ và bảng đối chiếu."""
from widgets import (tk,ttk,lab,bar,clear,frame,secondary,chart,table,export_csv,
                     fmt,ALL,WHITE,BG,NAV,MUTED,TEAL)
from db import session,rows,checks
from kiem_tra import result,query_set,FILTER_FIELDS,OVERVIEW

TOPICS = [
    'Thời gian từ tạo đơn đến thanh toán đầy đủ theo kênh',
    'Đơn thử thanh toán từ hai lần trở lên và thành công',
    'Lý do từ chối soát vé theo phòng thực tế và nhân viên',
    'Vé trùng ghế trong suất hoặc sai phòng',
    'Vé áp dụng sai loại ghế hoặc bảng giá hết hiệu lực',
    'Suất chiếu chưa hủy bị chồng lấn trong cùng phòng',
    'Nghiệp vụ của nhân viên sai vai trò hoặc trước ngày vào làm',
    'Tỷ lệ dòng đồ ăn chưa giao đủ khi kết thúc suất',
    'Đơn trước ngày đăng ký và khách hàng chưa có đơn',
    'Phim thiếu thể loại, thiếu suất chiếu hoặc suất ngoài kỳ công chiếu',
]
DETAIL = [
    'Tính từ sự kiện tạo đơn đến sự kiện thanh toán đầy đủ đầu tiên. Phân nhóm dưới 2 phút, từ 2 đến 5 phút, trên 5 phút.',
    'Đếm theo số lần thử thanh toán từ 2 trở lên. Đơn thành công phải được trả đủ tiền.',
    'Đếm số lượt quét bị từ chối tại phòng thực tế. Hạng 1 là lý do phổ biến nhất theo phòng và nhân viên.',
    'Đối chiếu ghế bị nhiều vé hợp lệ chiếm trong cùng suất và vé có ghế thuộc phòng khác.',
    'So sánh loại ghế với bảng giá và hiệu lực giá tại ngày đặt. Một vé có thể vi phạm cả hai quy tắc.',
    'Kiểm tra các cặp suất chưa hủy. Hai suất nối tiếp nhau không được xem là chồng lấn.',
    'Đối chiếu lập lịch, lập đơn, thu ngân và soát vé. Lập lịch dùng giờ bắt đầu suất làm mốc thay thế.',
    'Đếm dòng mặt hàng của đơn đã thanh toán. Giao muộn hoặc chưa giao sau giờ kết thúc suất được tính là thiếu cuối suất.',
    'Tách riêng lỗi đơn tạo trước khi đăng ký và nhóm khách chưa giao dịch trong toàn bộ dữ liệu.',
    'Kiểm kê phim và suất chiếu, đối chiếu theo thể loại. Một phim có thể có nhiều thể loại.',
]
SCOPE={
    6:'Năm theo ngày bắt đầu khoảng trùng; kênh đặt vé không áp dụng cho lịch chiếu.',
    7:'Năm theo thời điểm nghiệp vụ; chọn kênh sẽ loại các nhiệm vụ lập lịch (không có kênh).',
    9:'Bộ lọc năm, phòng, kênh áp dụng cho đơn trước đăng ký. Khách chưa có đơn vẫn kiểm kê toàn kỳ.',
    10:'Năm khởi chiếu cho phim, năm bắt đầu suất cho lỗi suất. Phòng chỉ lọc lỗi suất; kênh không áp dụng.',
}
EXCEPTIONS={4,5,6,7,10}
VIEWS=['Tự động','Cột','Thanh ngang']

HEADINGS = {
    'KenhDatVe':'Kênh đặt vé','SoDon':'Số đơn','PhutTB':'TB (phút)','Duoi2':'Dưới 2 phút',
    'Tu2Den5':'2–5 phút','Tren5':'Trên 5 phút','SoLanThu':'Số lần thử','ThanhCong':'Đã trả đủ',
    'ChuaThanhCong':'Chưa trả đủ','TyLePct':'Tỷ lệ (%)','TongDonThuLai':'Tổng đơn thử lại',
    'TongThanhCong':'Tổng thành công','MaPhong':'Mã phòng','TenPhong':'Tên phòng',
    'MaNhanVien':'Mã nhân viên','HoTen':'Họ tên','LyDoTuChoi':'Lý do từ chối','SoLuot':'Số lượt',
    'XepHang':'Xếp hạng','LoaiLoi':'Loại lỗi','SoLoi':'Số lỗi','MaSuat':'Mã suất','MaGhe':'Mã ghế',
    'MaVe':'Mã vé','PhongSuat':'Phòng theo suất','PhongGhe':'Phòng của ghế','SoVe':'Số vé',
    'MaDon':'Mã đơn','MaBangGia':'Mã bảng giá','LoaiThuc':'Loại ghế thực','LoaiGia':'Loại ghế theo giá',
    'NgayDat':'Ngày đặt','NgayBatDau':'Hiệu lực từ','NgayKetThuc':'Ngày kết thúc',
    'SuatA':'Suất A','SuatB':'Suất B','TrungTu':'Trùng từ','TrungDen':'Trùng đến','GiayTrung':'Giây trùng',
    'NghiepVu':'Nghiệp vụ','MaDoiTuong':'Mã đối tượng','ThoiDiem':'Thời điểm','NgayVaoLam':'Ngày vào làm',
    'VaiTro':'Vai trò thực','VaiTroCan':'Vai trò cần','SaiVaiTro':'Sai vai trò','TruocNgayLam':'Trước ngày vào làm',
    'LoaiMatHang':'Nhóm mặt hàng','TongDong':'Tổng dòng','ConThieu':'Chưa giao','GiaoMuon':'Giao muộn',
    'ThieuCuoiSuat':'Thiếu cuối suất','ConThieuPct':'Còn thiếu (%)','Nhom':'Nhóm',
    'SoLuong':'Số lượng','MaKhachHang':'Mã khách','NgayDangKy':'Ngày đăng ký','ThoiDiemDat':'Thời điểm đặt',
    'TongNhom':'Tổng theo nhóm','TheLoai':'Thể loại','SoTheoLoai':'Số theo thể loại','MaPhim':'Mã phim',
    'TenPhim':'Tên phim','BatDau':'Bắt đầu suất','NgayKhoiChieu':'Ngày khởi chiếu',
    'Thang':'Tháng','TienVe':'Tiền vé (đ)','TienAn':'Bắp nước (đ)','DoanhThu':'Doanh thu (đ)',
    'ChenhLech':'Chênh lệch (đ)','Bang':'Bảng','SoDong':'Số bản ghi','KiemTra':'Kiểm tra','SoSuat':'Số suất'
}


def total(records,key):
    return sum(r.get(key) or 0 for r in records)


def rate(a,b):
    return fmt(100*a/b)+'%' if b else '—'


def counts_of(records,group,key):
    return {r[group]:r[key] for r in records}


def metrics(i, r):
    """KPI lấy từ đúng phạm vi và đơn vị của truy vấn đang hiển thị."""
    if i==0:
        return [('Tổng doanh thu',fmt(total(r,'DoanhThu'))+' đ'),
                ('Doanh thu vé',fmt(total(r,'TienVe'))+' đ'),
                ('Doanh thu bắp nước',fmt(total(r,'TienAn'))+' đ')]
    if i==1:
        n=total(r,'SoDon')
        return [('Đơn có đủ mốc sự kiện',fmt(n)),
                ('Dưới 2 phút',fmt(total(r,'Duoi2'))),
                ('Trên 5 phút',fmt(total(r,'Tren5')))]
    if i==2:
        n=total(r,'SoDon'); ok=total(r,'ThanhCong')
        return [('Đơn thử từ 2 lần',fmt(n)),('Đã thanh toán đủ',fmt(ok)),('Tỷ lệ thành công',rate(ok,n))]
    if i==3:
        return [('Lượt bị từ chối',fmt(total(r,'SoLuot'))),
                ('Phòng có lượt từ chối',fmt(len({x['MaPhong'] for x in r}))),
                ('Nhân viên có lượt từ chối',fmt(len({x['MaNhanVien'] for x in r})))]
    if i in (4,5):
        d=counts_of(r,'LoaiLoi','SoLoi')
        return [(x,fmt(y)) for x,y in d.items()]+[('Tổng lượt vi phạm',fmt(sum(d.values())))]
    if i==6:
        return [('Cặp suất chồng lấn',fmt(len(r))),('Phòng có chồng lấn',fmt(len({x['MaPhong'] for x in r}))),
                ('Thời gian trùng tối đa',fmt(max([0]+[x['GiayTrung']/60 for x in r]))+' phút')]
    if i==7:
        return [('Giao dịch có lỗi',fmt(len(r))),('Sai vai trò',fmt(total(r,'SaiVaiTro'))),
                ('Trước ngày vào làm',fmt(total(r,'TruocNgayLam')))]
    if i==8:
        n=total(r,'TongDong'); failed=total(r,'ThieuCuoiSuat')
        return [('Dòng đồ ăn đã thanh toán',fmt(n)),('Thiếu tại cuối suất',fmt(failed)),('Tỷ lệ thiếu cuối suất',rate(failed,n))]
    if i==9:
        return [(k,fmt(v)) for k,v in counts_of(r,'Nhom','SoLuong').items()]
    if i==10:
        return [(k,fmt(v)) for k,v in counts_of(r,'Nhom','TongNhom').items()]
    return []


def cards(parent, values):
    row=bar(parent)
    for j,(label,value) in enumerate(values):
        box=frame(row,NAV if j==0 else WHITE,padx=14,pady=9,highlightthickness=1,
                  highlightbackground='#D6E0E5')
        row.columnconfigure(j,weight=1,uniform='kpi')
        box.grid(row=0,column=j,sticky='nsew',padx=(0,8 if j<len(values)-1 else 0))
        lab(box,label,9,WHITE if j==0 else MUTED,True).pack(anchor='w')
        lab(box,value,17,WHITE if j==0 else TEAL,True).pack(anchor='w',pady=(3,0))


def draw_overview(panel, records, mode_index,orientation):
    modes=['Tháng / Vé và bắp nước','Phòng / Doanh thu','Kênh / Doanh thu','Tháng / Kênh đặt']
    mode=ttk.Combobox(panel,state='readonly',width=32,values=modes)
    mode.current(mode_index.get());mode.pack(anchor='w',pady=(0,4))
    graph=frame(panel);graph.pack(fill='both',expand=True)
    def plot(_=None):
        clear(graph)
        j=mode.current();mode_index.set(j)
        column=['Thang','MaPhong','KenhDatVe','Thang'][j]
        labels=[['Vé (triệu đồng)','Bắp nước (triệu đồng)'],['Doanh thu (triệu đồng)'],
                ['Doanh thu (triệu đồng)'],['Tại quầy (triệu đồng)','Trực tuyến (triệu đồng)']][j]
        groups=[]
        for key in sorted({r[column] for r in records}):
            part=[r for r in records if r[column]==key]
            data=[total(part,k) for k in (['TienVe','TienAn'] if j==0 else ['DoanhThu'])]
            if j==3:data=[total([r for r in part if r['KenhDatVe']==k],'DoanhThu') for k in ['Tại quầy','Trực tuyến']]
            groups.append((key,[v/1000000 for v in data]))
        chart(graph,groups,labels,height=440,orientation=orientation)
    mode.bind('<<ComboboxSelected>>',plot);plot()


def plot_question(i, panel, r, rooms, orientation):
    def draw(groups,legend,**kw):
        chart(panel,groups,legend,orientation=orientation,**kw)
    if i in EXCEPTIONS:
        no_errors=(not r) if i in (6,7) else not any((x.get('SoLoi') or x.get('TongNhom') or 0)>0 for x in r)
        if no_errors:
            success=frame(panel,'#E8F3EE',padx=10,pady=7)
            success.pack(fill='x',pady=(0,6))
            lab(success,'Không ghi nhận ngoại lệ trong phạm vi đang xem',11,'#176048',True).pack(anchor='w')
    if i==1:
        if r:lab(panel,'Thời gian trung bình  •  '+'    /    '.join(x['KenhDatVe']+'  '+fmt(x['PhutTB'])+' phút' for x in r),11,TEAL,True).pack(anchor='w',pady=(0,4))
        draw([(x['KenhDatVe'],[x['Duoi2'],x['Tu2Den5'],x['Tren5']]) for x in r],
             ['Dưới 2 phút','Từ 2 đến 5 phút','Trên 5 phút'],height=340)
    elif i==2:
        draw([(str(x['SoLanThu'])+' lần',[x['SoDon'],x['ThanhCong']]) for x in r],
             ['Tổng đơn thử lại','Đã trả đủ'],grouped=True,height=340)
    elif i==3:
        reasons=list(dict.fromkeys(x['LyDoTuChoi'] for x in r))
        data_map={}
        for x in r:
            vals=data_map.setdefault(x['MaPhong']+' • '+x['MaNhanVien'],[0]*len(reasons))
            vals[reasons.index(x['LyDoTuChoi'])]+=x['SoLuot']
        draw(list(data_map.items()),reasons,height=400)
    elif i in (4,5):
        labels=['Sai phòng','Trùng ghế'] if i==4 else ['Sai loại ghế','Ngoài hiệu lực']
        types=counts_of(r,'LoaiLoi','SoLoi')
        draw([(name,[types.get(name,0)]) for name in labels],['Số lỗi'],height=340)
    elif i==6:
        totals={room:0 for room in rooms}
        for row in r:totals[row['MaPhong']]=totals.get(row['MaPhong'],0)+1
        draw([(room,[value]) for room,value in totals.items()],['Cặp suất chồng lấn'],height=340)
    elif i==7:
        groups=[]
        for op in ('Lập lịch','Lập đơn','Thu ngân','Soát vé'):
            part=[x for x in r if x['NghiepVu']==op]
            groups.append((op,[total(part,'SaiVaiTro'),total(part,'TruocNgayLam')]))
        draw(groups,['Sai vai trò','Trước ngày vào làm'],grouped=True,height=340)
    elif i==8:
        draw([(x['LoaiMatHang'],[x['TyLePct']]) for x in r],['Chưa giao đủ cuối suất'],unit='%',height=340)
    elif i==9:
        d=counts_of(r,'Nhom','SoLuong')
        # Hai nhóm khác nhau về đơn vị và ý nghĩa nghiệp vụ.
        draw([('Đơn trước đăng ký',[d.get('Đơn trước đăng ký',0)]),
              ('Khách chưa có đơn',[d.get('Khách chưa có đơn',0)])],['Số đối tượng theo nhóm'],height=340)
    elif i==10:
        d=counts_of(r,'Nhom','TongNhom')
        draw([(name,[d.get(name,0)]) for name in ('Phim thiếu thể loại','Phim không có suất','Suất ngoài kỳ chiếu')],
             ['Số đối tượng theo nhóm'],height=340)
    if not r and i not in EXCEPTIONS:
        lab(panel,'Không có dữ liệu phù hợp với bộ lọc.',11,MUTED).pack(anchor='w',pady=10)

def analytics(parent):
    """Khởi tạo một trang báo cáo duy nhất và trả lại hàm cập nhật."""
    toolbar=frame(parent,BG)
    toolbar.pack(fill='x',pady=(1,8))
    toolbar.columnconfigure(3,weight=1)
    selectors=[]
    with session() as c:
        years=[str(r['y']) for r in rows(c,'SELECT DISTINCT YEAR(ThoiGianBatDau) y FROM SUATCHIEU ORDER BY y')]
        rooms=[r['MaPhong'] for r in rows(c,'SELECT MaPhong FROM PHONGCHIEU ORDER BY MaPhong')]
    for j,(title,values,width) in enumerate([('Năm',years,8),('Phòng chiếu',rooms,9),
                                               ('Kênh đặt vé',['Tại quầy','Trực tuyến'],13)]):
        lab(toolbar,title,9,MUTED,True).grid(row=0,column=j,sticky='w',padx=(0,9))
        combo=ttk.Combobox(toolbar,values=[ALL]+values,width=width,state='readonly')
        combo.current(0);combo.grid(row=1,column=j,sticky='ew',padx=(0,9),ipady=3)
        combo.bind('<<ComboboxSelected>>',lambda _:refresh())
        selectors.append(combo)
    lab(toolbar,'Chủ đề',9,MUTED,True).grid(row=0,column=3,sticky='w',padx=(0,9))
    ttk.Label(toolbar,text='SV5 – Vận hành & kiểm soát',anchor='w',style='Subject.TLabel').grid(row=1,column=3,sticky='ew',padx=(0,9),ipady=3)
    lab(toolbar,'Kiểu biểu đồ',9,MUTED,True).grid(row=0,column=4,sticky='w',padx=(0,9))
    kind=ttk.Combobox(toolbar,values=VIEWS,state='readonly',width=15)
    kind.current(0);kind.grid(row=1,column=4,sticky='ew',padx=(0,9),ipady=3)
    kind.bind('<<ComboboxSelected>>',lambda _:refresh())
    ttk.Button(toolbar,text='Tổng hợp dữ liệu',style='Primary.TButton',command=lambda:refresh()).grid(row=1,column=5,sticky='ew')
    lab(parent,'Báo cáo',9,MUTED,True).pack(anchor='w')
    report_names=['Tổng quan doanh thu']+[f'5.{i} — {t}' for i,t in enumerate(TOPICS,1)]+['Kiểm định tính nhất quán (17 bảng)']
    pick=ttk.Combobox(parent,values=report_names,state='readonly')
    pick.current(1);pick.pack(fill='x',ipady=4,pady=(2,4))
    pick.bind('<<ComboboxSelected>>',lambda _:refresh())
    detail=tk.StringVar()
    desc=lab(parent,'',10,MUTED,textvariable=detail)
    desc.pack(fill='x',pady=(0,2))
    parent.bind('<Configure>',lambda e:desc.configure(wraplength=max(260,e.width-35)))
    target=frame(parent,BG);target.pack(fill='both',expand=True)
    current_view=tk.IntVar(value=0)
    last_report=[None]
    overview_index=tk.IntVar(value=0)
    tabs_ref=[None]
    def refresh():
        i=pick.current()
        if i<0:i=1
        changed=last_report[0]!=i
        if changed:current_view.set(0)
        else:
            try:
                n=tabs_ref[0]
                if n and n.winfo_exists():current_view.set(n.index(n.select()))
            except tk.TclError:pass
        last_report[0]=i
        # Đồng bộ danh sách năm/phòng sau khi CRUD bổ sung suất mới.
        with session() as c:
            available_years=[str(r['y']) for r in rows(c,'SELECT DISTINCT YEAR(ThoiGianBatDau) y FROM SUATCHIEU ORDER BY y')]
            available_rooms=[r['MaPhong'] for r in rows(c,'SELECT MaPhong FROM PHONGCHIEU ORDER BY MaPhong')]
        for w,values in zip(selectors[:2],[available_years,available_rooms]):
            old=w.get(); options=[ALL]+values
            w.configure(values=options);w.current(options.index(old) if old in options else 0)
        for w,enabled in zip(selectors,FILTER_FIELDS[i]):
            if not enabled:w.current(0)
            w.configure(state='readonly' if enabled else 'disabled')
        kind.configure(state='disabled' if i==11 else 'readonly')
        orientation={0:'auto',1:'vertical',2:'horizontal'}.get(kind.current(),'auto')
        year,room,channel=[w.get() if w.current() else None for w in selectors]
        if i==11:
            detail.set('Đối chiếu số bản ghi, số tháng có suất và 16 phép kiểm định kỹ thuật trên toàn bộ cơ sở dữ liệu.')
            clear(target);audit(target);tabs_ref[0]=None;return
        text='Doanh thu vé và bắp nước theo tháng, phòng và kênh đặt.' if i==0 else DETAIL[i-1]
        if i in SCOPE and (year or room or channel or i in (6,10)):text+='  •  '+SCOPE[i]
        detail.set(text)
        with session() as c:
            if i==0:
                data=result(c,OVERVIEW[0])
                data['rows']=[r for r in data['rows'] if
                    (not year or r['Thang'].startswith(year)) and (not room or r['MaPhong']==room)
                    and (not channel or r['KenhDatVe']==channel)]
            else:data=query_set(c,int(year) if year else None,room,channel,[i])[str(i)]
        records=data['rows']
        clear(target)
        cards(target,metrics(i,records))
        tabs=ttk.Notebook(target);tabs.pack(fill='both',expand=True,pady=(8,0));tabs_ref[0]=tabs
        panel=frame(tabs,padx=14,pady=10)
        grid=frame(tabs,padx=12,pady=8)
        tabs.add(panel,text='  Biểu đồ trực quan  ')
        tabs.add(grid,text='  Bảng đối chiếu số liệu  ')
        if current_view.get()==1:tabs.select(grid)
        if i==0:draw_overview(panel,records,overview_index,orientation)
        else:plot_question(i,panel,records,[room] if room else available_rooms,orientation)
        line=bar(grid)
        if i in EXCEPTIONS:
            n=(len(records) if i in (6,7) else sum(counts_of(records,'LoaiLoi' if i in (4,5) else 'Nhom','SoLoi' if i in (4,5) else 'TongNhom').values()))
            title='Bảng đối chiếu · '+fmt(n)+' ngoại lệ' if n else 'Không ghi nhận ngoại lệ'
        else:title='Bảng đối chiếu' if records else 'Không có dữ liệu phù hợp'
        lab(line,title,11,bold=True).pack(side='left')
        secondary(line,'Xuất CSV',lambda:export_csv(data['cols'],records,f'5_{i}.csv' if i else 'tong_quan.csv')).pack(side='right')
        table(grid,data['cols'],records,height=4,labels=[HEADINGS.get(k,k) for k in data['cols']])
    refresh()
    # Các thuộc tính này cũng được dùng trong kiểm thử giao diện.
    parent.report_selector=pick
    parent.filter_selectors=selectors
    parent.chart_selector=kind
    return refresh


def audit(parent):
    with session() as c:counts,months,tests=checks(c)
    n=sum(1 for t in tests if t['SoLoi']==0)
    cards(parent,[('Số bảng dữ liệu',fmt(len(counts))),('Tháng có suất chiếu',fmt(len(months))),
                  ('Phép kiểm định đạt',f'{n}/{len(tests)}')])
    tabs=ttk.Notebook(parent);tabs.pack(fill='both',expand=True,pady=6)
    for name,data in [('Kết quả kiểm định',tests),('Số bản ghi',counts),('Suất theo tháng',months)]:
        f=frame(tabs,padx=10,pady=8);tabs.add(f,text='   '+name+'   ')
        table(f,list(data[0]) if data else [],data)
