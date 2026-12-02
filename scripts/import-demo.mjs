import fs from "node:fs/promises";
import path from "node:path";
import { mysql, config, root } from "./mysql.mjs";
import { statements } from "./sql-statements.mjs";
export { statements };
export async function apply(db, file) {
  let i = 0;
  for (const sql of statements(await fs.readFile(file, "utf8"))) {
    try {
      await db.query(sql);
    } catch (e) {
      throw new Error(`${path.basename(file)} câu ${++i}: ${e.message}`);
    }
    i++;
  }
  console.log(`OK ${path.basename(file)} (${i} câu)`);
}
export async function provision(db) {
  const account = mysql.escape(process.env.DB_USER) + "@'%'";
  await db.query(`CREATE USER IF NOT EXISTS ${account} IDENTIFIED BY ?`, [
    process.env.DB_PASSWORD,
  ]);
  await db.query(`ALTER USER ${account} IDENTIFIED BY ?`, [
    process.env.DB_PASSWORD,
  ]);
  await db.query(`GRANT SELECT ON Highland_coffee.* TO ${account}`);
  await db.query(`GRANT INSERT (Ma_KH, Ma_CN) ON Highland_coffee.HOA_DON TO ${account}`);
  await db.query(`GRANT UPDATE (Ma_VCCN, Ma_PT) ON Highland_coffee.HOA_DON TO ${account}`);
  await db.query(`GRANT INSERT (Ma_HD, Ma_chi_tiet, Ma_topping, So_luong, Don_gia) ON Highland_coffee.CHON_TOPPING TO ${account}`);
  for (const name of [
    "SP_ThemMon",
    "SP_SuaMon",
    "SP_XoaMon",
    "SP_XemChiTietGioHang",
    "SP_ThongKeMonDaMua",
    "SP_DoiVoucher",
    "SP_XemVoucherCoTheDung",
    "SP_BaoCaoCa",
    "SP_AppChuyenTrangThai",
  ])
    await db.query(
      `GRANT EXECUTE ON PROCEDURE Highland_coffee.${name} TO ${account}`,
    );
  for (const name of ["FN_DemVoucherKhaDung", "FN_TongChiTieuKhachHang"])
    await db.query(
      `GRANT EXECUTE ON FUNCTION Highland_coffee.${name} TO ${account}`,
    );
}
async function main() {
  const cfg = config(true);
  delete cfg.database;
  const db = await mysql.createConnection(cfg);
  try {
    const [[exists]] = await db.query(
      "SELECT COUNT(*) n FROM information_schema.tables WHERE table_schema='Highland_coffee'",
    );
    if (exists.n)
      throw new Error(
        "Highland_coffee đã có bảng. Không ghi đè; hãy kiểm tra database hiện có.",
      );
    const stamp = new Date().toISOString().replace(/[:.]/g, "-");
    const backup = path.join(root, "docs/archive/private-backups", stamp);
    await fs.mkdir(backup, { recursive: true });
    for (const file of [".env", "highlands-server/.env"]) {
      try {
        await fs.copyFile(
          path.join(root, file),
          path.join(backup, file.replace("/", "_")),
        );
      } catch (e) {
        if (e.code !== "ENOENT") throw e;
      }
    }
    const old = process.env.DB_NAME;
    const [tables] = await db.query(
      "SELECT TABLE_NAME name FROM information_schema.tables WHERE table_schema=? AND TABLE_TYPE='BASE TABLE'",
      [old],
    );
    const snapshot = {
      database: old,
      tables: {},
      schema: {},
      routines: [],
      triggers: [],
    };
    for (const { name } of tables) {
      snapshot.tables[name] = (
        await db.query(
          `SELECT * FROM ${mysql.escapeId(old)}.${mysql.escapeId(name)}`,
        )
      )[0];
      snapshot.schema[name] = (
        await db.query(
          `SHOW CREATE TABLE ${mysql.escapeId(old)}.${mysql.escapeId(name)}`,
        )
      )[0];
    }
    for (const kind of ["PROCEDURE", "FUNCTION"]) {
      const [rows] = await db.query(
        "SELECT ROUTINE_NAME name FROM information_schema.routines WHERE ROUTINE_SCHEMA=? AND ROUTINE_TYPE=?",
        [old, kind],
      );
      for (const { name } of rows)
        snapshot.routines.push(
          (
            await db.query(
              `SHOW CREATE ${kind} ${mysql.escapeId(old)}.${mysql.escapeId(name)}`,
            )
          )[0],
        );
    }
    const [triggers] = await db.query(
      "SELECT TRIGGER_NAME name FROM information_schema.triggers WHERE TRIGGER_SCHEMA=?",
      [old],
    );
    for (const { name } of triggers)
      snapshot.triggers.push(
        (
          await db.query(
            `SHOW CREATE TRIGGER ${mysql.escapeId(old)}.${mysql.escapeId(name)}`,
          )
        )[0],
      );
    await fs.writeFile(
      path.join(backup, "snapshot.json"),
      JSON.stringify(snapshot, null, 2),
    );
    await apply(db, path.join(root, "database/demo.sql"));
    await provision(db);
    const [counts] = await db.query(
      "SELECT TABLE_NAME name FROM information_schema.tables WHERE table_schema='Highland_coffee'",
    );
    if (counts.length !== 18) throw new Error("Không đủ 18 bảng.");
    for (const { name } of counts) {
      const [[r]] = await db.query(
        `SELECT COUNT(*) n FROM Highland_coffee.${mysql.escapeId(name)}`,
      );
      if (r.n < 5) throw new Error(`${name} chưa đủ 5 dòng`);
      console.log(name, r.n);
    }
    const env = (await fs.readFile(path.join(root, ".env"), "utf8")).replace(
      /^DB_NAME=.*$/m,
      "DB_NAME=Highland_coffee",
    );
    await fs.writeFile(path.join(root, ".env"), env);
    await fs.writeFile(path.join(root, "highlands-server/.env"), env);
    console.log(
      "Đã chuyển sang Highland_coffee. DB cũ giữ nguyên. Backup:",
      backup,
    );
  } finally {
    await db.end();
  }
}
if (process.argv[1]?.endsWith("import-demo.mjs"))
  main().catch((e) => {
    console.error(e.message);
    process.exitCode = 1;
  });
