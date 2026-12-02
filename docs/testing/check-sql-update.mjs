import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import { statements } from '../../scripts/sql-statements.mjs';
import { selectUpdateStatements } from '../../scripts/routine-update.mjs';
const source = await fs.readFile(new URL('../../database/demo.sql', import.meta.url), 'utf8');
const all = statements(source);
for (const [kind, expected] of [['TABLE',18],['PROCEDURE',9],['FUNCTION',2],['TRIGGER',15]]) {
  assert.equal(all.filter(s=>new RegExp(`^CREATE ${kind}\\b`,'i').test(s)).length,expected,kind);
}
const updates=selectUpdateStatements(all);
assert.equal(updates.length,12);
assert.ok(updates.every(s=>/^(DROP|CREATE) (PROCEDURE|FUNCTION|TRIGGER)\b/i.test(s)));
assert.throws(()=>selectUpdateStatements(all.filter(s=>!/^CREATE PROCEDURE SP_AppChuyenTrangThai\b/i.test(s))),/Thiếu/);
assert.throws(()=>selectUpdateStatements([...all, updates[1]]),/Trùng/);
console.log(`PASS: ${all.length} SQL statements, 18 tables, 9 procedures, 2 functions, 15 triggers; 12 DDL statements for update only.`);
