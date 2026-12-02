// Read-only check of the local database, using the same credentials as the app.
import { mysql, config } from '../../scripts/mysql.mjs';
if (process.argv.includes('--fresh')) throw new Error('Bản này không tự tạo/xóa DB kiểm thử. Xem README để kiểm thử trên DB hiện tại.');
const db = await mysql.createConnection(config());
try {
  const [tables] = await db.query("SELECT TABLE_NAME name FROM information_schema.tables WHERE table_schema=DATABASE() AND TABLE_TYPE='BASE TABLE' ORDER BY TABLE_NAME");
  if (tables.length !== 18) throw new Error(`Cần 18 bảng, hiện có ${tables.length}`);
  const counts = [];
  for (const {name} of tables) {
    const [[{n}]] = await db.query(`SELECT COUNT(*) n FROM ${mysql.escapeId(name)}`);
    counts.push({name,n});
  }
  console.table(counts);
  if (counts.some(x=>x.n<5)) throw new Error('Có bảng dưới 5 dòng.');
  const [params] = await db.query("SELECT PARAMETER_NAME name FROM information_schema.parameters WHERE SPECIFIC_SCHEMA=DATABASE() AND SPECIFIC_NAME='SP_XemVoucherCoTheDung' ORDER BY ORDINAL_POSITION");
  if (params.map(p=>p.name).join(',') !== 'p_ma_kh,p_ma_hd') throw new Error('Procedure voucher chưa cập nhật: chạy npm run db:update.');
  const [rows] = await db.query(`SELECT k.Ma_KH,FN_TongChiTieuKhachHang(k.Ma_KH) spending,
    (SELECT COALESCE(SUM(h.Tong_tien-h.So_tien_giam),0) FROM HOA_DON h WHERE h.Ma_KH=k.Ma_KH AND h.Trang_thai='HOAN_TAT') expected_spending,
    FN_DemVoucherKhaDung(k.Ma_KH) vouchers,
    (SELECT COUNT(*) FROM VOUCHER_CA_NHAN v WHERE v.Ma_KH=k.Ma_KH AND v.Trang_thai='CHUA_SU_DUNG' AND v.HSD>=NOW()) expected_vouchers
    FROM KHACH_HANG k`);
  if (rows.some(r=>Number(r.spending)!==Number(r.expected_spending)||Number(r.vouchers)!==Number(r.expected_vouchers))) throw new Error('Kết quả function chưa khớp truy vấn đối chiếu.');
  const [carts] = await db.query("SELECT Ma_HD,Ma_KH,Ma_CN,Tong_tien FROM HOA_DON WHERE Trang_thai='GIO_HANG' ORDER BY Ma_HD");
  console.table(carts);
  for (const c of carts) {
    const [sets] = await db.query('CALL SP_XemVoucherCoTheDung(?,?)',[c.Ma_KH,c.Ma_HD]);
    if (!Array.isArray(sets[0])||!Array.isArray(sets[1])) throw new Error('Procedure voucher thiếu tập kết quả.');
    console.log(`Giỏ #${c.Ma_HD}: ${sets[0][0]?.So_voucher_du_dieu_kien??0} voucher đủ điều kiện`);
  }
  console.log('OK: 18 bảng, dữ liệu mẫu, hai function và procedure voucher. Không thay đổi dữ liệu.');
} finally { await db.end(); }
