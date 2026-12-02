import fs from 'node:fs/promises';
import path from 'node:path';
import { mysql, config, root } from './mysql.mjs';
import { statements, provision } from './import-demo.mjs';
import { selectUpdateStatements } from './routine-update.mjs';
if (process.argv[2] !== 'update')
  throw new Error('Dùng db:import-demo, db:update hoặc db:check.');
const cfg = config(true);
if (cfg.database !== 'Highland_coffee') throw new Error('Chưa chuyển sang Highland_coffee.');
const source = await fs.readFile(path.join(root, 'database/demo.sql'), 'utf8');
const selected = selectUpdateStatements(statements(source));
const db = await mysql.createConnection(cfg);
try {
  const [[{ n }]] = await db.query("SELECT COUNT(*) n FROM information_schema.tables WHERE table_schema=DATABASE() AND TABLE_TYPE='BASE TABLE'");
  if (n !== 18) throw new Error('Database chưa đủ 18 bảng. Kiểm tra database trước khi cập nhật.');
  for (const sql of selected) {
    await db.query(sql);
    console.log('OK ' + sql.split(/\r?\n/)[0].split('(')[0]);
  }
  await provision(db);
  console.log('OK: cập nhật 6 đối tượng từ demo.sql và cấp quyền. Không nạp lại dữ liệu mẫu.');
} finally {
  await db.end();
}
