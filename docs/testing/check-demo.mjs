import fs from "node:fs/promises";
import path from "node:path";
import assert from "node:assert/strict";
import { mysql, config, root } from "../../scripts/mysql.mjs";
import { statements } from "../../scripts/import-demo.mjs";
export async function fixture() {
  const cfg = config(true);
  delete cfg.database;
  const db = await mysql.createConnection(cfg);
  const name = `Highland_demo_test_${Date.now()}`;
  try {
    for (const file of ["demo.sql", "app-support.sql"]) {
      const sql = (
        await fs.readFile(path.join(root, "database", file), "utf8")
      ).replaceAll("Highland_coffee", name);
      for (const statement of statements(sql)) await db.query(statement);
    }
    return { db, name, cfg };
  } catch (e) {
    await db.query(`DROP DATABASE IF EXISTS \`${name}\``);
    await db.end();
    throw e;
  }
}
export async function audit(db) {
  const [customers] = await db.query("SELECT Ma_KH FROM KHACH_HANG");
  for (const { Ma_KH } of customers) {
    const [[r]] = await db.query(
      "SELECT FN_DemVoucherKhaDung(?) actual,(SELECT COUNT(*) FROM VOUCHER_CA_NHAN WHERE Ma_KH=? AND Trang_thai='CHUA_SU_DUNG' AND HSD>=NOW()) expected",
      [Ma_KH, Ma_KH],
    );
    assert.equal(r.actual, r.expected, `Voucher customer ${Ma_KH}`);
  }
  const [tables] = await db.query(
    "SELECT TABLE_NAME name FROM information_schema.tables WHERE table_schema=DATABASE() AND TABLE_TYPE='BASE TABLE'",
  );
  assert.equal(tables.length, 18);
  for (const { name } of tables) {
    const [[r]] = await db.query(`SELECT COUNT(*) n FROM \`${name}\``);
    assert.ok(r.n >= 5, `${name}: ${r.n}`);
  }
  const [[totals]] = await db.query(
    "SELECT COUNT(*) n FROM HOA_DON h WHERE h.Tong_tien <> (SELECT COALESCE(SUM(c.Thanh_tien),0) FROM CHI_TIET_HOA_DON c WHERE c.Ma_HD=h.Ma_HD)",
  );
  assert.equal(totals.n, 0);
  const [[wallet]] = await db.query(
    "SELECT COUNT(*) n FROM KHACH_HANG k WHERE k.Diem_tich_luy <> (SELECT COALESCE(SUM(l.Diem_thay_doi),0) FROM LICH_SU_DIEM l WHERE l.Ma_KH=k.Ma_KH)",
  );
  assert.equal(wallet.n, 0);
  const [[func]] = await db.query(
    "SELECT FN_TongChiTieuKhachHang(1) actual,(SELECT COALESCE(SUM(Tong_tien-So_tien_giam),0) FROM HOA_DON WHERE Ma_KH=1 AND Trang_thai='HOAN_TAT') expected",
  );
  assert.equal(func.actual, func.expected);
  console.log(
    "PASS: 18 bảng, >=5 dòng/bảng, tổng hóa đơn, sổ điểm, hàm chi tiêu.",
  );
}
if (process.argv[1]?.endsWith("check-demo.mjs")) {
  let db, name;
  try {
    if (process.argv.includes("--fresh")) {
      ({ db, name } = await fixture());
    } else db = await mysql.createConnection(config(true));
    await audit(db);
    if (name) {
      await db.beginTransaction();
      const [[cart]] = await db.query(
        "SELECT * FROM HOA_DON WHERE Trang_thai='GIO_HANG' ORDER BY Ma_HD LIMIT 1",
      );
      const [added] = await db.query("CALL SP_ThemMon(?,?,12,NULL,NULL,2,?)", [
        cart.Ma_HD,
        cart.Ma_KH,
        "test",
      ]);
      const item = added[0][0].MA_CHI_TIET;
      await db.query("CALL SP_SuaMon(?,?,?,?,?)", [
        cart.Ma_HD,
        cart.Ma_KH,
        item,
        3,
        "changed",
      ]);
      const [[r]] = await db.query(
        "SELECT * FROM CHI_TIET_HOA_DON WHERE Ma_HD=? AND Ma_chi_tiet=?",
        [cart.Ma_HD, item],
      );
      assert.equal(r.Thanh_tien, 135000);
      await assert.rejects(
        db.query("CALL SP_SuaMon(?,?,?,?,?)", [cart.Ma_HD, 999, item, 2, null]),
        (e) => e.errno === 1644,
      );
      await assert.rejects(
        db.query("CALL SP_ThemMon(1,1,12,NULL,NULL,1,NULL)"),
        (e) => e.errno === 1644,
      );
      await assert.rejects(
        db.query("CALL SP_ThemMon(?,?,12,NULL,NULL,0,NULL)", [
          cart.Ma_HD,
          cart.Ma_KH,
        ]),
        (e) => e.errno === 1644,
      );
      await db.query("CALL SP_XoaMon(?,?,?)", [cart.Ma_HD, cart.Ma_KH, item]);
      const [[after]] = await db.query(
        "SELECT Tong_tien FROM HOA_DON WHERE Ma_HD=?",
        [cart.Ma_HD],
      );
      assert.equal(after.Tong_tien, cart.Tong_tien);
      await db.rollback();
      console.log(
        "PASS: CRUD món, tính tiền, sai chủ sở hữu, đơn khóa, số lượng sai, xóa khôi phục tổng.",
      );
    }
  } finally {
    if (name) await db.query(`DROP DATABASE \`${name}\``);
    if (db) await db.end();
  }
}
