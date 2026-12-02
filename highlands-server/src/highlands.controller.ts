import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Put,
  Query,
} from '@nestjs/common';
import { DatabaseService, SqlSession } from './database.service';
import * as v from './validation';
export function id(x: unknown): number {
  if (
    !['string', 'number'].includes(typeof x) ||
    !/^\d+$/.test(String(x)) ||
    Number(x) < 1 ||
    Number(x) > 2147483647
  )
    throw new BadRequestException('Mã và số lượng phải là số nguyên dương.');
  return Number(x);
}
const opt = (x: unknown) => (x == null || x === '' ? null : id(x));
@Controller()
export class HighlandsController {
  constructor(private readonly db: DatabaseService) {}
  @Get('health') async health() {
    const [row] = await this.db.query(
      "SELECT DATABASE() databaseName,VERSION() version,(SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE()) tableCount,(SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema=DATABASE() AND routine_name='SP_ThemMon') ready",
    );
    if (!row.ready)
      throw new BadRequestException(
        'Chưa nhập demo.sql. Chạy npm run db:import-demo.',
      );
    return { connected: true, engine: 'MySQL', ...row };
  }
  @Get('lookups') async lookups() {
    const tables = [
      'DANH_MUC',
      'KICH_THUOC',
      'CHI_NHANH',
      'KHACH_HANG',
      'VOUCHER',
      'PTTT',
      'TOPPING',
    ];
    const names = [
      'categories',
      'sizes',
      'branches',
      'customers',
      'vouchers',
      'payments',
      'toppings',
    ];
    const rows = await Promise.all(
      tables.map((t) => this.db.query(`SELECT * FROM ${t}`)),
    );
    return Object.fromEntries(
      names.map((name, i) => [
        name,
        rows[i].map((row) =>
          Object.fromEntries(
            Object.entries(row).map(([k, val]) => [
              k,
              k.startsWith('Ma_') ? String(val) : val,
            ]),
          ),
        ),
      ]),
    );
  }
  @Get('products') async products(@Query() q: Record<string, unknown>) {
    const search = v.text(q.search, 'Từ khóa', 100) ?? '',
      category = opt(q.category),
      type = q.type ? v.choice(q.type, 'Loại', v.TYPES) : null,
      status = q.status ? v.choice(q.status, 'Trạng thái', v.STATUSES) : null;
    const low = v.number(q.minPrice, 'Giá từ'),
      high = v.number(q.maxPrice, 'Giá đến');
    if (low !== null && high !== null && low > high)
      throw new BadRequestException('Khoảng giá không hợp lệ.');
    const [items, cats, prices] = await Promise.all([
      this.db.query(
        `SELECT s.*,b.Don_gia,COALESCE(b.Don_gia,(SELECT MIN(Gia_ban) FROM GIA_SIZE g WHERE g.Ma_SP=s.Ma_SP)) Gia_tu,COALESCE(b.Don_gia,(SELECT MAX(Gia_ban) FROM GIA_SIZE g WHERE g.Ma_SP=s.Ma_SP)) Gia_den FROM SAN_PHAM s LEFT JOIN BANH_NGOT b ON b.Ma_SP=s.Ma_SP WHERE (s.Ten_SP LIKE ? OR CAST(s.Ma_SP AS CHAR)=?) AND (? IS NULL OR s.Loai_SP=?) AND (? IS NULL OR s.Trang_thai=?) AND (? IS NULL OR EXISTS(SELECT 1 FROM SAN_PHAM_THUOC_DANH_MUC c WHERE c.Ma_SP=s.Ma_SP AND c.Ma_danh_muc=?))`,
        [
          '%' + search + '%',
          search,
          type,
          type,
          status,
          status,
          category,
          category,
        ],
      ),
      this.db.query(
        'SELECT c.Ma_SP,d.* FROM SAN_PHAM_THUOC_DANH_MUC c JOIN DANH_MUC d ON d.Ma_danh_muc=c.Ma_danh_muc',
      ),
      this.db.query(
        'SELECT g.*,k.Ten_size FROM GIA_SIZE g JOIN KICH_THUOC k ON k.Ma_size=g.Ma_size ORDER BY g.Ma_size',
      ),
    ]);
    const rows = items.map((p) => ({
      ...p,
      Ten_SP: String(p.Ten_SP),
      Don_gia: p.Don_gia,
      Gia_tu: p.Gia_tu,
      Gia_den: p.Gia_den,
      Ma_SP: String(p.Ma_SP),
      Danh_muc: cats
        .filter((c) => c.Ma_SP === p.Ma_SP)
        .map((c) => ({ ...c, Ma_danh_muc: String(c.Ma_danh_muc) })),
      Bang_gia: prices
        .filter((g) => g.Ma_SP === p.Ma_SP)
        .map((g) => ({
          ...g,
          Gia_ban: Number(g.Gia_ban),
          Ma_size: String(g.Ma_size),
        })),
      So_hoa_don: 0,
    }));
    const filtered = rows.filter((p) =>
      (p.Bang_gia.length
        ? p.Bang_gia.map((g) => Number(g.Gia_ban))
        : [Number(p.Don_gia)]
      ).some(
        (price) =>
          (low === null || price >= low) && (high === null || price <= high),
      ),
    );
    const sort = v.choice(
      q.sort,
      'Sắp xếp',
      ['TEN_ASC', 'GIA_ASC', 'GIA_DESC'],
      'TEN_ASC',
    );
    return filtered.sort((a, b) =>
      sort === 'TEN_ASC'
        ? String(a.Ten_SP).localeCompare(String(b.Ten_SP), 'vi')
        : (Number(a.Gia_tu) - Number(b.Gia_tu)) *
          (sort === 'GIA_DESC' ? -1 : 1),
    );
  }
  private readonly branch = 1;
  private async owned(sql: SqlSession, customer: number, order: number, cartOnly = false) {
    const [row] = await sql.query('SELECT * FROM HOA_DON WHERE Ma_HD=? AND Ma_KH=? FOR UPDATE', [order, customer]);
    if (!row) throw new BadRequestException('Hóa đơn không tồn tại hoặc không thuộc khách hàng này.');
    if (cartOnly && row.Trang_thai !== 'GIO_HANG') throw new BadRequestException('Đơn đã gửi, không thể chỉnh sửa giỏ hàng.');
    return row;
  }
  @Get('orders') orders(@Query() q: Record<string, unknown>) {
    return this.db.query(
      `SELECT h.*,h.Tong_tien-h.So_tien_giam Thanh_tien,CONCAT(k.Ho,' ',k.Ten) Ten_KH,c.Ten_CN,
       p.Ten_PT,v.Ten_Voucher,(SELECT COALESCE(SUM(ct.So_luong),0) FROM CHI_TIET_HOA_DON ct WHERE ct.Ma_HD=h.Ma_HD) So_mon
       FROM HOA_DON h JOIN KHACH_HANG k ON k.Ma_KH=h.Ma_KH JOIN CHI_NHANH c ON c.Ma_CN=h.Ma_CN
       LEFT JOIN PTTT p ON p.Ma_PT=h.Ma_PT LEFT JOIN VOUCHER_CA_NHAN vc ON vc.Ma_VCCN=h.Ma_VCCN
       LEFT JOIN VOUCHER v ON v.Ma_Voucher=vc.Ma_Voucher WHERE h.Ma_KH=? ORDER BY h.Ngay_tao DESC,h.Ma_HD DESC`, [id(q.customer)],
    );
  }
  @Get('orders/:order/items') items(@Param('order') order: string, @Query() q: Record<string, unknown>) {
    return this.db.call('SP_XemChiTietGioHang', [id(q.customer), id(order)]);
  }
  @Post('cart/items') async add(@Body() b: Record<string, unknown>) {
    const customer = id(b.customer), product = id(b.product), size = opt(b.size), quantity = id(b.quantity);
    const form = b.form ? v.choice(b.form, 'Dạng món', ['Đá', 'Nóng']) : null;
    const note = v.text(b.note, 'Ghi chú', 255);
    if (b.toppings != null && !Array.isArray(b.toppings)) throw new BadRequestException('Danh sách topping không hợp lệ.');
    const toppings = (b.toppings ?? []) as unknown[];
    const selected = toppings.map(t => {
      if (!t || typeof t !== 'object') throw new BadRequestException('Topping không hợp lệ.');
      const item = t as Record<string, unknown>;
      return { id: id(item.id), quantity: id(item.quantity) };
    });
    if (new Set(selected.map(t => t.id)).size !== selected.length) throw new BadRequestException('Topping bị trùng.');
    return this.db.transaction(customer, async sql => {
      if (!(await sql.query('SELECT Ma_KH FROM KHACH_HANG WHERE Ma_KH=?', [customer])).length) throw new BadRequestException('Khách hàng không tồn tại.');
      const [p] = await sql.query('SELECT Loai_SP,Trang_thai FROM SAN_PHAM WHERE Ma_SP=?', [product]);
      if (!p || p.Trang_thai !== 'Đang bán') throw new BadRequestException('Sản phẩm không còn bán.');
      if (p.Loai_SP === 'BANH_NGOT' && (size || form || selected.length)) throw new BadRequestException('Bánh không có size, dạng món hoặc topping.');
      if (p.Loai_SP === 'MON_NUOC' && (!size || !form)) throw new BadRequestException('Vui lòng chọn size và dạng món.');
      const carts = await sql.query("SELECT Ma_HD FROM HOA_DON WHERE Ma_KH=? AND Ma_CN=? AND Trang_thai='GIO_HANG' ORDER BY Ma_HD DESC FOR UPDATE", [customer, this.branch]);
      // If legacy data has several carts, reuse the newest at this branch; all remain visible in history.
      const order = carts.length ? Number(carts[0].Ma_HD) : (await sql.write('INSERT INTO HOA_DON (Ma_KH,Ma_CN) VALUES (?,?)', [customer,this.branch])).insertId;
      const [result] = await sql.call('SP_ThemMon', [order,customer,product,size,form,quantity,note]);
      const item = id(result?.MA_CHI_TIET);
      for (const t of selected) await sql.write('INSERT INTO CHON_TOPPING (Ma_HD,Ma_chi_tiet,Ma_topping,So_luong,Don_gia) VALUES (?,?,?,?,0)', [order,item,t.id,t.quantity]);
      return { message: 'Đã thêm món vào giỏ hàng.', Ma_HD: order, Ma_chi_tiet: item };
    });
  }
  @Put('orders/:order/items/:item') async edit(@Param('order') order: string, @Param('item') item: string, @Body() b: Record<string, unknown>) {
    const c = id(b.customer), o = id(order), i = id(item), quantity = id(b.quantity), note = v.text(b.note, 'Ghi chú', 255);
    return this.db.transaction(c, async sql => {
      await this.owned(sql,c,o,true);
      await sql.call('SP_SuaMon', [o,c,i,quantity,note]);
      return { message: 'Đã cập nhật món.' };
    });
  }
  @Delete('orders/:order/items/:item') async remove(@Param('order') order: string, @Param('item') item: string, @Query() q: Record<string, unknown>) {
    const c = id(q.customer), o = id(order), i = id(item);
    return this.db.transaction(c, async sql => {
      await this.owned(sql,c,o,true);
      await sql.call('SP_XoaMon', [o,c,i]);
      return { message: 'Đã xóa món khỏi giỏ hàng.' };
    });
  }
  @Get('orders/:order/vouchers') async vouchers(@Param('order') order: string, @Query() q: Record<string, unknown>) {
    const c = id(q.customer), o = id(order);
    return this.db.transaction(c, async sql => {
      const row = await this.owned(sql,c,o,true);
      const [summary, vouchers] = await sql.callSets('SP_XemVoucherCoTheDung',[c,o]);
      if (!summary?.length || !vouchers) throw new BadRequestException('Hãy chạy npm run db:update để cập nhật procedure voucher.');
      const [available] = await sql.query('SELECT FN_DemVoucherKhaDung(?) AS n',[c]);
      return { ...summary[0], available: available.n, vouchers, selected: row.Ma_VCCN };
    });
  }
  @Patch('orders/:order/voucher') async voucher(@Param('order') order: string, @Body() b: Record<string, unknown>) {
    const c = id(b.customer), o = id(order), voucher = opt(b.voucher);
    return this.db.transaction(c, async sql => {
      await this.owned(sql,c,o,true);
      if (voucher !== null) {
        const [, list] = await sql.callSets('SP_XemVoucherCoTheDung',[c,o]);
        if (!list?.some(row => Number(row.Ma_VCCN) === voucher)) throw new BadRequestException('Voucher không đủ điều kiện cho hóa đơn này.');
      }
      await sql.write('UPDATE HOA_DON SET Ma_VCCN=? WHERE Ma_HD=? AND Ma_KH=?',[voucher,o,c]);
      return { message: voucher === null ? 'Đã bỏ voucher.' : 'Đã áp dụng voucher.' };
    });
  }
  @Patch('orders/:order/payment') async payment(@Param('order') order: string, @Body() b: Record<string, unknown>) {
    const c = id(b.customer), o = id(order), payment = id(b.payment);
    return this.db.transaction(c, async sql => {
      await this.owned(sql,c,o,true);
      await sql.write('UPDATE HOA_DON SET Ma_PT=? WHERE Ma_HD=? AND Ma_KH=?',[payment,o,c]);
      return { message: 'Đã lưu phương thức thanh toán.' };
    });
  }
  @Patch('orders/:order/status') async status(@Param('order') order: string, @Body() b: Record<string, unknown>) {
    const c = id(b.customer), o = id(order), status = v.choice(b.status,'Trạng thái',['CHO_POS_XAC_NHAN','DANG_CHUAN_BI','HOAN_TAT','DA_HUY']), payment = opt(b.payment);
    return this.db.transaction(c, async sql => {
      const row = await this.owned(sql,c,o);
      if (['HOAN_TAT','DA_HUY'].includes(String(row.Trang_thai))) throw new BadRequestException('Hóa đơn đã kết thúc.');
      if (row.Trang_thai !== 'GIO_HANG' && payment !== null && Number(row.Ma_PT) !== payment) throw new BadRequestException('Không đổi phương thức thanh toán sau khi gửi đơn.');
      await sql.call('SP_AppChuyenTrangThai',[o,status,status === 'DA_HUY' ? null : payment]);
      return { message: 'Đã cập nhật trạng thái hóa đơn.' };
    });
  }
  @Get('reports/purchases') purchases(@Query() q: Record<string, unknown>) {
    const [from, to] = v.range(q.from, q.to);
    return this.db.call('SP_ThongKeMonDaMua', [
      id(q.customer),
      from.toISOString().slice(0, 10),
      to.toISOString().slice(0, 10),
      opt(q.minQuantity),
    ]);
  }
  @Get('reports/customer') async customer(@Query() q: Record<string, unknown>) {
    const c = id(q.customer);
    return (
      await this.db.query(
        'SELECT FN_DemVoucherKhaDung(?) vouchers,FN_TongChiTieuKhachHang(?) spending',
        [c, c],
      )
    )[0];
  }
  @Get('loyalty/:id') async loyalty(@Param('id') value: string) {
    const c = id(value);
    const [vouchers, history] = await Promise.all([
      this.db.query(
        'SELECT c.*,v.Ten_Voucher FROM VOUCHER_CA_NHAN c JOIN VOUCHER v ON v.Ma_Voucher=c.Ma_Voucher WHERE c.Ma_KH=? ORDER BY c.Ngay_doi DESC',
        [c],
      ),
      this.db.query(
        'SELECT * FROM LICH_SU_DIEM WHERE Ma_KH=? ORDER BY Thoi_gian DESC,Ma_LS DESC',
        [c],
      ),
    ]);
    return { vouchers, history };
  }
  @Post('loyalty/redeem') async redeem(@Body() b: Record<string, unknown>) {
    const rows = await this.db.call('SP_DoiVoucher', [
      id(b.customer),
      id(b.voucher),
    ]);
    return {
      message: 'Đổi voucher thành công.',
      Ma_VCCN: rows[0]?.Ma_VCCN_moi,
    };
  }
}
