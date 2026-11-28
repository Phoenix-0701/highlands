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
import { DatabaseService } from './database.service';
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
    ];
    const names = [
      'categories',
      'sizes',
      'branches',
      'customers',
      'vouchers',
      'payments',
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
  @Get('orders') orders() {
    return this.db.query(
      "SELECT h.*,h.Tong_tien-h.So_tien_giam Thanh_tien,CONCAT(k.Ho,' ',k.Ten) Ten_KH,c.Ten_CN FROM HOA_DON h JOIN KHACH_HANG k ON k.Ma_KH=h.Ma_KH JOIN CHI_NHANH c ON c.Ma_CN=h.Ma_CN ORDER BY h.Ngay_tao DESC,h.Ma_HD DESC LIMIT 200",
    );
  }
  @Get('orders/:order/items') items(
    @Param('order') order: string,
    @Query() q: Record<string, unknown>,
  ) {
    return this.db.call('SP_XemChiTietGioHang', [id(q.customer), id(order)]);
  }
  @Post('orders/:order/items') async add(
    @Param('order') order: string,
    @Body() b: Record<string, unknown>,
  ) {
    const rows = await this.db.call('SP_ThemMon', [
      id(order),
      id(b.customer),
      id(b.product),
      opt(b.size),
      b.form ? v.choice(b.form, 'Dạng món', ['Đá', 'Nóng']) : null,
      id(b.quantity),
      v.text(b.note, 'Ghi chú', 255),
    ]);
    return { message: 'Đã thêm món. Trigger đã tính lại tiền.', ...rows[0] };
  }
  @Put('orders/:order/items/:item') async edit(
    @Param('order') order: string,
    @Param('item') item: string,
    @Body() b: Record<string, unknown>,
  ) {
    await this.db.call('SP_SuaMon', [
      id(order),
      id(b.customer),
      id(item),
      id(b.quantity),
      v.text(b.note, 'Ghi chú', 255),
    ]);
    return { message: 'Đã cập nhật món.' };
  }
  @Delete('orders/:order/items/:item') async remove(
    @Param('order') order: string,
    @Param('item') item: string,
    @Query() q: Record<string, unknown>,
  ) {
    await this.db.call('SP_XoaMon', [id(order), id(q.customer), id(item)]);
    return { message: 'Đã xóa món khỏi giỏ hàng.' };
  }
  @Patch('orders/:order/status') async status(
    @Param('order') order: string,
    @Body() b: Record<string, unknown>,
  ) {
    await this.db.call('SP_AppChuyenTrangThai', [
      id(order),
      v.choice(b.status, 'Trạng thái', [
        'CHO_POS_XAC_NHAN',
        'DANG_CHUAN_BI',
        'HOAN_TAT',
        'DA_HUY',
      ]),
      opt(b.payment),
    ]);
    return { message: 'Đã cập nhật trạng thái hóa đơn.' };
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
